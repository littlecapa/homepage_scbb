#!/usr/bin/env python3
"""Archivseite einer abgeschlossenen Blitz- bzw. Schnellschachserie aus der Word-Tabelle der Turnierleitung erzeugen.

Aufruf: python3 tools/serie_archiv.py blitz|schnellschach JJJJ-JJ      z. B. blitz 2025-26

Liest theme/scbb/assets/dokumente/serien/<serie>-JJJJ-JJ.docx (dieselbe Datei steht auf der Seite zum Herunterladen)
und schreibt content/<ordner>/<serie>-JJJJ-JJ.html. setup.sh legt die Seite beim Deploy an (archiv_seiten).
Danach tools/saisonwertung.py laufen lassen: es verlinkt alle Archivseiten auf der Seite der Serie.

Korrektur: Word-Datei ändern (bzw. die korrigierte Fassung unter demselben Namen ablegen) und neu aufrufen,
nicht die HTML-Datei bearbeiten. Die Werte werden unverändert übernommen, auch „Ges“ wird nicht neu berechnet;
Summen, die nicht zu den 8 besten Resultaten passen, meldet das Skript nur.

Vor dem Lesen entfernt das Skript Autor, letzten Bearbeiter, Firma und Manager aus den Eigenschaften der Word-Datei
(Repo und Download sind öffentlich). Findet es weitere Stellen mit möglichen Personendaten (Kommentare, Änderungsverfolgung,
eigene Eigenschaften, Pfad einer Dokumentvorlage), bricht es ab: dann in Word bereinigen und neu ablegen.

Zusätze von scbb.de (Statistik, Monatstabellen) stehen in der HTML-Datei zwischen „<!-- Zusatz oben: Anfang … -->“ bzw.
„<!-- Zusatz unten: Anfang … -->“ und „<!-- Zusatz …: Ende -->“. Das Skript lässt sie unverändert stehen; sie werden direkt in der
HTML-Datei gepflegt.

Aufbau der Tabelle: # | Spieler | Verein | Monate („Aug|25“ …) | Ges. Auszeichnung in den Monaten: fett, durchgestrichen.
"""
import html
import os
import re
import sys
import xml.etree.ElementTree as ET
import zipfile

W = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
SERIEN = {
    'blitz': ('blitzturniere', 'blitzturnierserie', 'Blitzturnierserie', 'Zurück zu den Blitzturnieren'),
    'schnellschach': ('schnellschachturniere', 'schnellschachturnierserie', 'Schnellschachturnierserie', 'Zurück zu den Schnellschachturnieren'),
}
BESTE = 8


def bereinigen(datei):
    """Personenbezogene Eigenschaften leeren; alle übrigen Teile der Datei bleiben Byte für Byte gleich."""
    with zipfile.ZipFile(datei) as z:
        teile = [(i, z.read(i)) for i in z.infolist()]
    funde, neu = [], []
    for info, daten in teile:
        n = info.filename
        if n in ('docProps/core.xml', 'docProps/app.xml'):
            daten = re.sub(rb'(<(dc:creator|cp:lastModifiedBy|Company|Manager)(?:\s[^>]*)?(?<!/)>).*?(</\2>)', rb'\1\3', daten, flags=re.S)
        elif n == 'docProps/custom.xml' or re.match(r'word/(comments|people)', n):
            funde.append(n)
        elif n.endswith('.rels'):
            for rel in re.findall(rb'<Relationship [^>]*/attachedTemplate"[^>]*>', daten):
                if not re.search(rb'Target="Normal(\.dotm)?"', rel):
                    funde.append(f'{n}: Dokumentvorlage mit Pfad')
        elif n.endswith('.xml') and re.search(rb'\sw:author="[^"]+"', daten):
            funde.append(f'{n}: Änderungsverfolgung oder Kommentare mit Autor')
        neu.append((info, daten))
    if funde:
        sys.exit(f'{datei}: mögliche Personendaten, bitte in Word bereinigen: ' + '; '.join(funde))
    if [d for _, d in neu] != [d for _, d in teile]:
        with zipfile.ZipFile(datei + '.neu', 'w') as z:
            for info, daten in neu:
                z.writestr(info, daten)
        os.replace(datei + '.neu', datei)
        print(f'{datei}: Personendaten aus den Dateieigenschaften entfernt')


def zelle(tc):
    """(Text, fett, durchgestrichen); Zeilenumbruch -> Leerzeichen"""
    text, fett, strich = '', False, False
    for run in tc.iter(W + 'r'):
        t = ''.join((x.text or '') if x.tag == W + 't' else ' ' if x.tag in (W + 'br', W + 'tab') else '' for x in run)
        if not t.strip():
            text += t
            continue
        pr = run.find(W + 'rPr')

        def an(name):
            e = pr.find(W + name) if pr is not None else None
            return e is not None and e.get(W + 'val') not in ('0', 'false')
        fett |= an('b')
        strich |= an('strike') or an('dstrike')
        text += t
    return ' '.join(text.split()), fett, strich


def lesen(datei):
    tabellen = list(ET.fromstring(zipfile.ZipFile(datei).read('word/document.xml')).iter(W + 'tbl'))
    if len(tabellen) != 1:
        sys.exit(f'{datei}: genau eine Tabelle erwartet, gefunden: {len(tabellen)}')
    zeilen = [[zelle(tc) for tc in tr.findall(W + 'tc')] for tr in tabellen[0].findall(W + 'tr')]
    kopf = [z[0] for z in zeilen[0]]
    if kopf[:3] != ['#', 'Spieler', 'Verein'] or kopf[-1] != 'Ges':
        sys.exit(f'{datei}: unerwartete Spalten {kopf}')
    for z in zeilen:
        if len(z) != len(kopf):
            sys.exit(f'{datei}: Zeile mit {len(z)} statt {len(kopf)} Spalten: {z}')
    return kopf, zeilen[1:]


def auszeichnen(z):
    text, fett, strich = z
    text = html.escape(text)
    if fett and text:
        text = f'<strong>{text}</strong>'
    return f'<s>{text}</s>' if strich and text else text


def zusatz(seite, ort):
    """Vorhandenen Zusatz („oben“ oder „unten“) samt Marken aus der bisherigen Seite übernehmen, sonst leer"""
    if not os.path.exists(seite):
        return ''
    text = open(seite, encoding='utf-8').read()
    fund = re.search(rf'<!-- Zusatz {ort}: Anfang.*?<!-- Zusatz {ort}: Ende -->\n\n', text, re.S)
    if not fund and f'Zusatz {ort}:' in text:
        sys.exit(f'{seite}: Marken von „Zusatz {ort}“ unvollständig')
    return fund.group(0) if fund else ''


def schreiben(serie, saison):
    ordner, praefix, name, zurueck = SERIEN[serie]
    slug = f'{praefix}-{saison}'
    word = f'assets/dokumente/serien/{slug}.docx'
    bereinigen(f'theme/scbb/{word}')
    kopf, zeilen = lesen(f'theme/scbb/{word}')
    monate = range(3, len(kopf) - 1)
    # #, Spieler, Gesamt, Monate. Der Verein steht unter dem Namen in derselben, feststehenden Zelle (Klasse
    # scbb-saison--archiv), damit beim seitlichen Wischen beides sichtbar bleibt (Wunsch Roger, 2026-12-27).
    thead = ''.join(f'<th>{k}</th>' for k in ['#', 'Spieler<br><small>Verein</small>', 'Gesamt'] + [kopf[i].replace(' ', '<br>') for i in monate])
    tbody = []
    for z in zeilen:
        name_html = re.sub(r',(?=\S)', ',<wbr>', html.escape(z[1][0]))  # auf dem Handy nach dem Komma umbrechen
        zellen = [html.escape(z[0][0]), f'{name_html}<br><small>{html.escape(z[2][0])}</small>', html.escape(z[-1][0])]
        zellen += [auszeichnen(z[i]) for i in monate]
        tbody.append('<tr>' + ''.join(f'<td>{c}</td>' for c in zellen) + '</tr>')
        soll = sum(sorted((int(z[i][0]) for i in monate if z[i][0]), reverse=True)[:BESTE])
        if soll != int(z[-1][0]):
            print(f'  prüfen: {z[0][0]} {z[1][0]}: Ges {z[-1][0]}, beste {BESTE} ergeben {soll}')
    jahre = saison.replace('-', '/')
    gestrichen = any(z[i][2] for z in zeilen for i in monate)
    legende = 'Fett: 40 Punkte.' + (' Durchgestrichen: Streichergebnis.' if gestrichen else '')
    seite = f'content/{ordner}/{slug}.html'
    oben, unten = zusatz(seite, 'oben'), zusatz(seite, 'unten')  # vor dem Öffnen zum Schreiben lesen
    open(seite, 'w', encoding='utf-8').write(f'''<!-- Quelle: github.com/littlecapa/homepage_scbb/{seite} – Änderungen bitte dort, deploy.sh überträgt sie. -->
<!-- Titel: {name} {jahre} -->
<!-- Grundlage: theme/scbb/{word}, erzeugt mit tools/serie_archiv.py (Korrekturen dort, nicht hier; Ausnahme: Zusätze). -->

{oben}<!-- wp:heading {{"anchor":"Stand"}} -->
<h2 class="wp-block-heading" id="Stand">Saisonwertung {jahre}</h2>
<!-- /wp:heading -->

<!-- wp:table {{"hasFixedLayout":false,"className":"scbb-tabelle scbb-kreuz scbb-saison scbb-saison--archiv"}} -->
<figure class="wp-block-table scbb-tabelle scbb-kreuz scbb-saison scbb-saison--archiv"><table><thead><tr>{thead}</tr></thead><tbody>{"".join(tbody)}</tbody></table><figcaption class="wp-element-caption">{legende}</figcaption></figure>
<!-- /wp:table -->

<!-- wp:paragraph -->
<p><a href="/wp-content/themes/scbb/{word}" download>Tabelle als Word-Datei herunterladen</a></p>
<!-- /wp:paragraph -->

{unten}<!-- wp:paragraph {{"className":"scbb-zurueck"}} -->
<p class="scbb-zurueck"><a href="/turniere/{ordner}/">{zurueck}</a></p>
<!-- /wp:paragraph -->
''')
    print(f'{seite}: {len(zeilen)} Spieler, {len(monate)} Monate')


if __name__ == '__main__':
    schreiben(sys.argv[1], sys.argv[2])
