#!/usr/bin/env python3
"""Baut aus den JSON-Dateien von en-passant-text.swift das SQL für die Suchtabelle <präfix>scbb_ep_seiten.
Aufruf: en-passant-index.py <json-ordner> <tabellen-präfix> > index.sql   (das SQL gehört nicht ins Repo: Namen)
Silbentrennung wird aufgelöst; Telefonnummern, E-Mail-Adressen und Kontonummern werden nicht übernommen,
bei Straßen fehlt die Hausnummer."""
import glob, json, os, re, sys

MASKE = [
    (re.compile(r'[\w.+-]+\s?(?:@|\(at\))\s?[\w-]+(?:\.[\w-]+)+', re.I), '[E-Mail]'),
    (re.compile(r'\b[A-Z]{2}\d{2}(?:\s?\d{4}){4}\s?\d{2}\b'), '[Konto]'),
    (re.compile(r'\b(Konto|Kto\.?|BLZ|Bankleitzahl)([-\s.:]*(?:Nr\.?|Nummer)?[\s.:]*)\d[\d\s]{4,}\d', re.I), r'\1 [Konto]'),
    (re.compile(r'\b(Tel(?:efon)?|Fon|Fax|Mobil|Handy|Ruf)\b([\s.:\-]*(?:Nr\.?)?[\s.:]*)\(?\d[\d\s/()\-–]{3,}\d', re.I), r'\1 [Telefon]'),
    (re.compile(r'(?<![\d.,:/])\(?0\d{2,5}\)?\s?[/\-–\s]\s?\d[\d\s\-]{2,}\d'), '[Telefon]'),
    (re.compile(r'(\[Telefon\])(?:\s?[/,p.]+\s?\d{4,8}\b)+'), r'\1'),
    (re.compile(r'((?:\w|-)*(?:str\.|stra(?:ß|ss)e|weg|allee|gasse|platz))\s?\d{1,3}\s?[a-z]?\b', re.I), r'\1'),
]

def sauber(t):
    t = t.replace('­', '').replace('\0', '')
    t = re.sub(r'(\w)[-¬]\s*\n\s*([a-zäöüß])', r'\1\2', t)
    for muster, ersatz in MASKE:
        t = muster.sub(ersatz, t)
    return re.sub(r'\s+', ' ', t).strip()

def sql(s):
    return "'" + s.replace('\\', '\\\\').replace("'", "''") + "'"

ordner, praefix = sys.argv[1:3]
assert re.fullmatch(r'\w+', praefix)
tab = praefix + 'scbb_ep_seiten'
print('SET NAMES utf8mb4;')
print(f'DROP TABLE IF EXISTS {tab}_neu;')
print(f'CREATE TABLE {tab}_neu (heft VARCHAR(12) NOT NULL, seite SMALLINT UNSIGNED NOT NULL, inhalt MEDIUMTEXT NOT NULL, '
      'PRIMARY KEY (heft, seite)) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;')
n = 0
for f in sorted(glob.glob(os.path.join(ordner, 'ep-*.json'))):
    heft = os.path.basename(f)[:-5]
    assert re.fullmatch(r'ep-\d{4}(-\d{1,2})?', heft), heft
    werte = []
    for s in json.load(open(f, encoding='utf8')):
        t = sauber(s['text'])
        if len(t) > 2:
            werte.append(f"({sql(heft)},{int(s['seite'])},{sql(t)})")
    n += len(werte)
    for i in range(0, len(werte), 20):
        print(f'INSERT INTO {tab}_neu (heft, seite, inhalt) VALUES\n' + ',\n'.join(werte[i:i + 20]) + ';')
# erst austauschen, wenn alles geladen ist
print(f'CREATE TABLE IF NOT EXISTS {tab} LIKE {tab}_neu;')
print(f'DROP TABLE IF EXISTS {tab}_alt;')
print(f'RENAME TABLE {tab} TO {tab}_alt, {tab}_neu TO {tab};')
print(f'DROP TABLE {tab}_alt;')
print(f'{n} Seiten', file=sys.stderr)
