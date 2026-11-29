#!/usr/bin/env python3
"""Text für Bots unleserlich machen (Klasse scbb-verdeckt, entschlüsselt von theme/scbb/assets/js/verdeckt.js).

Aufruf: python3 tools/verdecken.py "Zeile 1" "Zeile 2" …
Gibt den Wert für data-v aus: Zeilen mit Zeilenumbruch verbunden, Text umgedreht, UTF-8, Base64.
Im HTML steht so weder der Name noch die Anschrift im Klartext; Besucher sehen den Text erst, wenn JavaScript läuft.
Schutz gegen einfache Adress-Sammler, nicht gegen Bots, die Seiten wie ein Browser ausführen.
"""
import base64
import sys

text = '\n'.join(sys.argv[1:])
print(base64.b64encode(text[::-1].encode('utf-8')).decode('ascii'))
