#!/usr/bin/env python3
"""Beiträge der alten Website scbb.de (WordPress-REST-API) nach content/news/archiv/ übertragen.

Aufruf:  python3 tools/alt-news-export.py 2026-07-30 [bis-datum]
Ergebnis je Beitrag: content/news/archiv/<datum>-<slug>/
    meta.json   Titel, Datum, Slug, Kategorie, Beitragsbild
    inhalt.html Block-HTML; Bilder als Platzhalter {{bild:<datei>}} (ersetzt Migration 007 beim Import)
    *.jpg       Fotos (längste Seite max. 1600 px)
Import auf dem Server: migrations/007-news-archiv-scbb.sh (überspringt vorhandene Slugs).
"""
import html
import io
import json
import os
import re
import sys
import subprocess
from pathlib import Path

from bs4 import BeautifulSoup, Comment, NavigableString
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pgn_block import rpb_block  # noqa: E402

API = 'https://scbb.de/wp-json/wp/v2'
ZIEL = Path(os.environ.get('SCBB_ARCHIV') or Path(__file__).resolve().parent.parent / 'content' / 'news' / 'archiv')

# Alte Kategorien -> neue (Mannschaften / Turniere / Allgemein). „Top-News“ entfällt.
KATEGORIEN = {6: 'mannschaften', 7: 'turniere', 12: 'turniere', 22: 'turniere', 10: 'turniere',
              15: 'turniere', 8: 'turniere', 11: 'turniere', 9: 'turniere', 1: 'allgemein', 13: 'allgemein', 23: 'allgemein'}
# Beitragsbilder, die NICHT übernommen werden: altes Logo, Vereinslogo, fremdes Bild (Lizenz unklar),
# 777 (Platzhalter, über die API nicht abrufbar)
BILD_AUSLASSEN = {12, 5787, 100, 777}
# Bilder im Text, die NICHT übernommen werden (Dateiname). Die Scans in den Beiträgen „Ehemalige Mitglieder in der
# Schachliteratur“ (sonst_*, oehlenschlaeger_*) werden auf Wunsch von Roger übernommen (Quellenangaben im Beitrag).
DATEI_AUSLASSEN = set()
# Alte interne Links -> neue Seiten
LINKS = {
    'https://scbb.de/turniere/blitzturnierserie/': '/turniere/blitzturniere/',
    'https://scbb.de/turniere/schnellturnierserie/': '/turniere/schnellschachturniere/',
    'https://scbb.de/turniere/vereinsschnellschachmeisterschaft/': '/turniere/vereinsschnellschachmeisterschaft/',
    'https://scbb.de/termine/': '/termine/',
    'https://scbb.de/turniere/termine/': '/termine/',
    'https://scbb.de/turniere/vereinsmeisterschaft/': '/turniere/vereinsmeisterschaft/',
    'https://scbb.de/turniere/vereinspokalturnier/': '/turniere/vereinspokalturnier/',
    'https://scbb.de/turniere/bayernpokal/': '/turniere/bayernpokal/',
    'https://scbb.de/jugendschach/': '/jugend/',
    'https://scbb.de/termin/': '/termine/',
    # Seiten der alten Website ohne Gegenstück -> Turnierübersicht
    'https://scbb.de/turniere/sommerturnier/': '/turniere/',
    'https://scbb.de/turniere/bonner-schnellschachturniere/': '/turniere/',
    'https://scbb.de/schach-online/1-online-schachturnierserie/': '/turniere/',
    'https://scbb.de/ausschreibungen/': '/turniere/',
    'https://scbb.de/ausschreibung/': '/turniere/',
    'https://scbb.de/bkv/': '/turniere/',
}
_SLUGS = None


def beitrags_slugs():
    """Slugs aller Beiträge auf scbb.de (Links darauf bleiben als relative Links gültig)."""
    global _SLUGS
    if _SLUGS is None:
        _SLUGS, seite = set(), 1
        while True:
            teil = json.loads(hole(f'{API}/posts?per_page=100&page={seite}&_fields=slug'))
            _SLUGS |= {x['slug'] for x in teil}
            if len(teil) < 100:
                break
            seite += 1
    return _SLUGS


def hole(url):
    # curl statt urllib: nutzt die Zertifikate des Systems (python.org-Python bringt keine mit)
    return subprocess.run(['curl', '-sSfL', '--max-time', '60', url], check=True, capture_output=True).stdout


def foto(url, ordner):
    """Originalgröße laden (ohne -WxH-Suffix), auf max. 1600 px verkleinern, als JPG speichern."""
    url = re.sub(r'-\d+x\d+(\.\w+)$', r'\1', url)
    name = re.sub(r'\.\w+$', '.jpg', url.rsplit('/', 1)[1])
    im = Image.open(io.BytesIO(hole(url))).convert('RGB')
    im.thumbnail((1600, 1600))
    im.save(ordner / name, quality=82, optimize=True)
    return name


def absatz(inner):
    return f'<!-- wp:paragraph -->\n<p>{inner}</p>\n<!-- /wp:paragraph -->\n\n'


def bildblock(name, alt, caption):
    cap = f'<figcaption class="wp-element-caption">{caption}</figcaption>' if caption else ''
    return (f'<!-- wp:image {{"sizeSlug":"large","linkDestination":"none","className":"scbb-foto"}} -->\n'
            f'<figure class="wp-block-image size-large scbb-foto"><img src="{{{{bild:{name}}}}}" alt="{html.escape(alt)}"/>{cap}</figure>\n'
            f'<!-- /wp:image -->\n\n')


def link(href):
    """Alte interne Links umbiegen, Links auf andere Beiträge relativ machen."""
    norm = re.sub(r'^https?://(?:www\.)?scbb\.de', 'https://scbb.de', href).rstrip('/').lower() + '/'
    if norm in LINKS:
        return LINKS[norm], False
    m = re.match(r'https://scbb\.de/([^/?#]+)/$', norm)
    if m and m.group(1) in beitrags_slugs():
        return f'/{m.group(1)}/', False  # Beitrag (gleicher Slug wie auf scbb.de)
    if norm.startswith('https://scbb.de/') and not href.startswith('{{'):
        print(f'  Link auf alte Seite ohne Ziel: {href}')
    return href, href.startswith('http')


INLINE = {'a', 'strong', 'b', 'em', 'i', 'u', 'br', 'sub', 'sup'}
BLOCK = {'p', 'div', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'table', 'ul', 'ol', 'figure', 'blockquote', 'pre', 'section'}


def inline(el):
    """Inhalt eines Absatzes bereinigen: nur einfache Auszeichnung, keine Stile, Links umbiegen."""
    for t in el.find_all(True):
        if t.name not in INLINE:
            t.unwrap()
            continue
        if t.name == 'a':
            href, extern = link(t.get('href', ''))
            t.attrs = {'href': href}
            if extern:
                t.attrs.update({'target': '_blank', 'rel': 'noopener'})
        else:
            t.attrs = {}
    for t in el.find_all(['strong', 'b', 'em', 'i', 'u']):
        if not t.get_text(strip=True) and not t.find('br'):
            t.unwrap()
    text = el.decode_contents().replace('<br/>', '<br>').replace('\xa0', ' ')
    text = re.sub(r'\s*\n\s*', ' ', text)
    text = re.sub(r'(<br>\s*)+$', '', re.sub(r'^(\s*<br>)+', '', text.strip()))
    return text.strip()


def tabelle(tab):
    """Alte Tabelle (Ergebnisse, Ranglisten) -> Tabellen-Block, ohne Farben und Stile."""
    zeilen = []
    for tr in tab.find_all('tr'):
        for b in tr.find_all(['strong', 'b']):  # alte Tabellen sind durchgehend fett
            b.unwrap()
        zellen = [(z.name, inline(z), int(z.get('colspan', 1))) for z in tr.find_all(['td', 'th'])]
        if zellen:
            zeilen.append(zellen)
    titel = ''
    if zeilen and len(zeilen[0]) == 1 and zeilen[0][0][2] > 1:  # Titelzeile über die ganze Breite
        titel = zeilen.pop(0)[0][1]
    kopf = zeilen.pop(0) if zeilen and all(n == 'th' for n, *_ in zeilen[0]) else None
    def zeile(z, tag):
        return '<tr>' + ''.join(f'<{tag}{f" colspan={chr(34)}{c}{chr(34)}" if c > 1 else ""}>{t}</{tag}>' for _, t, c in z) + '</tr>'
    thead = f'<thead>{zeile(kopf, "th")}</thead>' if kopf else ''
    tbody = ''.join(zeile(z, 'td') for z in zeilen)
    cap = f'<figcaption class="wp-element-caption">{titel}</figcaption>' if titel else ''
    return ('<!-- wp:table {"hasFixedLayout":false,"className":"scbb-tabelle"} -->\n'
            f'<figure class="wp-block-table scbb-tabelle"><table>{thead}<tbody>{tbody}</tbody></table>{cap}</figure>\n'
            '<!-- /wp:table -->\n\n')


def bild_aus(img, ordner, caption=''):
    src = img.get('src', '')
    if not src or int(img.get('width') or 999) < 60:  # Symbole (z. B. 25 px) weglassen
        return ''
    if re.sub(r'(-\d+x\d+)?\.\w+$', '.jpg', src.rsplit('/', 1)[1]) in DATEI_AUSLASSEN:
        return ''
    name = foto(src, ordner)
    alt = html.unescape(img.get('alt') or re.sub('<[^>]+>', '', caption) or 'Foto')
    return bildblock(name, alt, caption)


def bloecke(el, ordner):
    out = ''
    for k in list(el.children):
        if isinstance(k, NavigableString):
            if isinstance(k, Comment):
                continue
            t = str(k).strip()
            if t:
                out += absatz(html.escape(t, quote=False))
            continue
        cls = ' '.join(k.get('class', []))
        if k.name == 'div' and 'chessboard-wrapper' in cls:
            ta = k.find('textarea')
            if ta:
                out += rpb_block(ta.get_text()) + '\n\n'
            continue
        if (k.name == 'div' and (k.get('id') or '').startswith('attachment_')) or k.name == 'figure' and k.find('img'):
            cap = k.find(class_=re.compile('caption-text')) or k.find('figcaption')
            out += bild_aus(k.find('img'), ordner, inline(cap) if cap else '')
            continue
        if k.name == 'table':
            out += tabelle(k)
            continue
        if k.name in ('ul', 'ol'):
            punkte = ''.join(f'<!-- wp:list-item -->\n<li>{inline(li)}</li>\n<!-- /wp:list-item -->\n' for li in k.find_all('li'))
            attr = ' {"ordered":true}' if k.name == 'ol' else ''
            out += f'<!-- wp:list{attr} -->\n<{k.name} class="wp-block-list">\n{punkte}</{k.name}>\n<!-- /wp:list -->\n\n'
            continue
        if k.name in ('h1', 'h2', 'h3', 'h4', 'h5', 'h6'):
            t = inline(k)
            if t:
                lvl = 2 if k.name in ('h1', 'h2') else 3
                attr = '' if lvl == 2 else ' {"level":3}'
                out += f'<!-- wp:heading{attr} -->\n<h{lvl} class="wp-block-heading">{t}</h{lvl}>\n<!-- /wp:heading -->\n\n'
            continue
        if k.name in BLOCK and k.find(list(BLOCK)):  # Container -> Inhalt einzeln
            out += bloecke(k, ordner)
            continue
        if k.name in BLOCK or k.name in INLINE or k.name in ('span', 'img', 'font'):
            imgs = k.find_all('img') if k.name != 'img' else [k]
            for img in imgs:
                out += bild_aus(img, ordner)
                img.decompose()
            if k.name != 'img':
                t = inline(k) if k.name in BLOCK else inline(BeautifulSoup(f'<p>{k}</p>', 'html.parser').p)
                if BeautifulSoup(t, 'html.parser').get_text(strip=True):  # leere Absätze (nur <br>, Links ohne Text) weglassen
                    out += absatz(t)
    return out


def umwandeln(c, ordner):
    c = c.replace('<!--more-->', '')
    soup = BeautifulSoup(c, 'html.parser')
    # verlinkte Dokumente (PDF) der alten Seite mitnehmen; Migration 007 ersetzt {{datei:…}} durch die neue Adresse
    for a in soup.find_all('a'):
        h = a.get('href', '')
        if re.match(r'https?://(?:www\.)?scbb\.de/.*wp-content/uploads/.*\.(pdf|docx?|xlsx?)$', h, re.I):
            name = h.rsplit('/', 1)[1]
            (ordner / name).write_bytes(hole(h))
            a['href'] = '{{datei:' + name + '}}'
    # verlinkte Bilder: Link auf das Bild selbst entfernen
    for a in soup.find_all('a'):
        if a.find('img') and re.search(r'\.(jpe?g|png|gif)$', a.get('href', ''), re.I):
            a.unwrap()
    return bloecke(soup, ordner).rstrip() + '\n'


# Alternativtexte für Beitragsbilder (Dateiname -> Text)
ALT = {
    'Aufstiegsfeier2026.jpg': 'Aufstiegsfeier 2026 im Biergarten Schänzchen',
    '1M-2627-01.jpg': 'Mannschaftsfoto der 2. Mannschaft, Saison 2026/27',
    '4M4-5M-01.jpg': 'Interner Mannschaftskampf: 4. gegen 5. Mannschaft',
    'VSM2026-03.jpg': 'Vereinsschnellschachmeisterschaft 2026',
}


def meta_alt(p, name=''):
    return ALT.get(name) or 'Foto zum Beitrag: ' + html.unescape(p['title']['rendered'])


def main():
    von = sys.argv[1]
    bis = sys.argv[2] if len(sys.argv) > 2 else '2100-01-01'
    posts, seite = [], 1
    while True:
        teil = json.loads(hole(f'{API}/posts?after={von}T00:00:00&before={bis}T23:59:59&per_page=100&page={seite}'
                               '&_fields=id,date,slug,title,content,categories,featured_media'))
        posts += teil
        if len(teil) < 100:
            break
        seite += 1
    for p in posts:
        ordner = ZIEL / f'{p["date"][:10]}-{p["slug"]}'
        ordner.mkdir(parents=True, exist_ok=True)
        inhalt = umwandeln(p['content']['rendered'], ordner)
        beitragsbild = None
        if p['featured_media'] and p['featured_media'] not in BILD_AUSLASSEN:
            try:
                m = json.loads(hole(f'{API}/media/{p["featured_media"]}?_fields=source_url'))
                beitragsbild = foto(m['source_url'], ordner)
            except subprocess.CalledProcessError:
                print(f'  Beitragsbild {p["featured_media"]} nicht abrufbar, ausgelassen')
        if not beitragsbild and '{{bild:' in inhalt:
            beitragsbild = re.search(r'\{\{bild:([^}]+)\}\}', inhalt).group(1)
        if beitragsbild and f'{{{{bild:{beitragsbild}}}}}' not in inhalt:
            # Einzelansicht zeigt das Beitragsbild nicht -> nach dem ersten Absatz in den Text setzen
            erster = inhalt.find('<!-- /wp:paragraph -->\n\n')
            pos = erster + len('<!-- /wp:paragraph -->\n\n') if erster >= 0 else 0
            inhalt = inhalt[:pos] + bildblock(beitragsbild, meta_alt(p, beitragsbild), '') + inhalt[pos:]
        kat = next((KATEGORIEN[k] for k in p['categories'] if k in KATEGORIEN), 'allgemein')
        meta = {'titel': html.unescape(p['title']['rendered']), 'datum': p['date'].replace('T', ' '),
                'slug': p['slug'], 'kategorie': kat, 'beitragsbild': beitragsbild,
                'quelle': f'https://scbb.de/{p["slug"]}/'}
        (ordner / 'meta.json').write_text(json.dumps(meta, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        (ordner / 'inhalt.html').write_text(inhalt, encoding='utf-8')
        print(meta['datum'][:10], kat.ljust(12), beitragsbild or '-', '|', meta['titel'])


if __name__ == '__main__':
    main()
