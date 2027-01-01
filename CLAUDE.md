# homepage_scbb – Hinweise für Claude

Vereinsseite Schachclub Bonn Beuel (WordPress bei IONOS, Child-Theme `theme/scbb/`, feste Seiten in `content/`).
Ausführliche Doku, Entscheidungen und Ist-Stand: Confluence-Runbook „Runbook: WordPress-Neuaufbau bei IONOS“
(https://littlecapa.atlassian.net/wiki/spaces/HS/pages/871661569).

## Arbeitsregeln
- **Commit und Push getrennt:** erst committen und den Diff zeigen, pushen und ausrollen nur nach ausdrücklichem Okay von Roger.
- **Runbook bei jedem Commit aktualisieren:** neue Zeile in der Tabelle „Entscheidungen“ (Datum, Änderung mit Commit-Hash,
  Grund/Quelle, z. B. „Wunsch Roger“) und bei Bedarf „Ist-Stand der Umgebung“ (Datum, Commit).
- **Repo ist öffentlich:** keine Passwörter, Schlüssel, SSH-Host oder -Benutzer ins Repo, auch nicht ins Runbook.
  Zugangsdaten stehen nur auf der eingeschränkten Confluence-Seite „Zugangsdaten (vertraulich)“ und im Passwort-Manager.
  `.deploy.env` steht in `.gitignore` und bleibt lokal.
- Änderungen an Konfiguration, Design und festen Seiten nur über das Repo, nicht im Dashboard oder Website-Editor:
  `setup.sh` verwirft Editor-Anpassungen und überschreibt geänderte Seiten aus `content/`.
- Nur Texte übernehmen, die Roger liefert oder freigibt; keine fremden Texte oder Bilder (Ausnahmen nur per Entscheidung im Runbook).
- Anrede auf der Website: „ihr“. Platz sparsam nutzen.

## Deploy
```bash
git pull
./deploy.sh          # rsync theme/scbb + content/, danach setup.sh auf dem Server (legt vorher ein DB-Backup an)
ssh "$SCBB_SSH" 'bash -s' < migrations/NNN-….sh   # Migrationen einzeln, je genau einmal
```
- Zugang per SSH-Schlüssel, ein eigener Schlüssel je Rechner (in `~/.ssh/authorized_keys` auf dem Server; einzeln entfernbar).
  Ohne Schlüssel fragt der Server nach dem Passwort – das gibt nur Roger selbst ein.
- `.deploy.env` enthält eine Zeile `SCBB_SSH=<ssh-benutzer>@<ssh-host>` (Werte: „Zugangsdaten (vertraulich)“).
- Ein Push allein ändert die Website nicht; es gibt keinen CI-Deploy.
- Nach CSS-Änderungen `Version` in `theme/scbb/style.css` erhöhen. Der Server cacht Seiten bis zu einer Stunde.
- Nach dem Deploy die geänderten Seiten live prüfen.

## Spielberichte der Mannschaften
- Ablauf Schritt für Schritt (Foto, News-Migration, Mannschaftsseite, Termine, Deploy, Runbook): `docs/anleitung-spielbericht.md`.
- Einzelergebnisse: Heimmannschaft immer links, Ergebnis aus Heimsicht.

## Vereinszeitung „En passant“ (/ueber/en-passant/)
- Neues Heft: PDF als `ep-JJJJ-N.pdf` nach `public/wp-content/uploads/en-passant/` laden, Zeile in `content/en-passant.html`
  ergänzen (daraus entsteht die Auswahl Jahr/Ausgabe), `./deploy.sh`, dann `tools/en-passant-index.sh` (Textsuche, nur auf dem Mac).
- Hefte 1981–1987 sind fortlaufend gezählt (Nr. 1–22): Dateiname `ep-JJJJ-NN.pdf`, zweistellig; `18` = Doppelnummer 18/19, Nr. 2 fehlt.
  Ihr Suchtext stammt aus Abschriften (bessere Qualität als die Textebene der PDFs) und liegt nur in `~/Library/Caches/scbb-en-passant/text/`: nicht löschen.
  In `ep-1985-17.pdf` ist die Adressliste der Mitglieder abgedeckt: nicht durch das Original ersetzen.
- `ep-1999-2.pdf` und `ep-2001-1.pdf` stammen aus dem MagentaCloud-Archiv (A4-Fassung bzw. 12 statt 10 Seiten). In 1/2001 ist eine
  Abschrift als Textebene eingebettet (doppelte Zeilen, Vorbemerkung). Der Suchtext ist deshalb per Texterkennung erzeugt: die
  Datei `ep-2001-1.json` nicht löschen. Sonst nimmt `ep-text` die Textebene.
- Hefte 1989–1998: Archivfassung und unsere Fassung haben dieselben Scans. Unsere ist richtig gedreht, nicht ersetzen.
- Die ausgelesenen Texte enthalten Namen von Mitgliedern: nur in der Datenbank (`scbb_ep_seiten`), nie ins Repo.

## Presse-Archiv von Hans-Bernd von der Lippe (Geschichtsseite)

- `presse-1965-1984.pdf` (Presseausschnitte 1965–1984, 48 Seiten, mit Inhaltsverzeichnis und klickbarem Namensindex) liegt nur auf
  dem Server unter `public/wp-content/uploads/archiv/` (Upload per scp, nicht im Repo). Lokale Kopie: `~/Library/Caches/scbb-archiv/`.
- Es ist die Bildschirmfassung (PDFKit, Bilder als JPEG optimiert: 32 statt 110 MB, alle 690 Links erhalten).
- Das Inhaltsverzeichnis in `content/geschichte.html` verlinkt mit `#page=N+2` (Seite N des Archivs = PDF-Seite N+2), Namensindex ab PDF-Seite 45.

## Turniere in der Region (/turniere/turniere-in-der-region/)
- Liste in `theme/scbb/inc/turniere-region.php` (`scbb_turniere_region_daten()`): Beginn, Ende, Name, Ort, Veranstalter-Link, News-Slug.
  Vergangene Turniere blendet die Seite selbst aus. Gibt es eine News zum Turnier, deren Slug bei `news` eintragen.

## Regelkunde (/turniere/regelkunde/)
- Die Seite listet alle News mit dem Schlagwort „Regelkunde“. Neue Regelkunde-News damit anlegen: `wp post create … --tags_input=Regelkunde`.

## Kacheln „Aktuelles“ (Startseite)
- Lokal gibt es kein PHP: geänderte PHP-Dateien vor dem Deploy per scp in eine Temp-Datei auf dem Server kopieren und dort `php -l` prüfen
  (2026-12-16 legte ein Syntaxfehler in `aktuelles.php` die Website ca. 10 Minuten lahm).
- Ausfallende Vereinsabende (Ferien, Feiertage) in `$scbb_ausfall` in `theme/scbb/patterns/vereinsabend.php` eintragen.
- Kacheln in `theme/scbb/patterns/aktuelles.php` (`$scbb_aktuelles`: Bild, Alt-Text, Bildnachweis, Titel, Text, Ziel, Linktext),
  Bilder unter `theme/scbb/assets/fotos/aktuelles/`.
- Seit 2026-12-16: links Jahresgruß des Vorstands (Ziel /termine/, nach Neujahr ersetzen), rechts Vereinsgeschichte.
  Die WM-Kachel ist weg; die Seite /schach-wm-2026/ ist über die News „Javokhir Sindarov ist neuer Schachweltmeister!“ (Migration 025) erreichbar.
- Schach-WM 2026 (abgeschlossen): Detailseite `content/schach-wm-2026.html` war früher immer gemeinsam mit der Kachel zu ändern
  (Überschrift und Absatz der neuesten Partie, Kasten „Aktueller Spielstand“, Analyse-Link oben in die Liste,
  Kopfkommentar mit der Link-Zuordnung).
- ChessBase-Analysen: Partie 1 = `…-analyse` (ohne Nummer), ab Partie 8 um eins verschoben (Partie N = `…-analyse-(N+1)`).
  Vor dem Eintragen den Seitentitel des Links prüfen.
- Spielstand in der Kachel mit Wortverbinder (U+2060) nach dem Halbgeviertstrich, damit „5–6“ nicht umbricht.
