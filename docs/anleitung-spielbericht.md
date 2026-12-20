# Anleitung: Spielbericht einer Mannschaft veröffentlichen

Übergabe für einen anderen Rechner oder eine neue Claude-Sitzung. Vorlage ist der Bericht
„1. Mannschaft erkämpft sich ein 4:4 bei SF Lieme“ vom 20.12.2026 (Commits `eefca05` und `140d9f1`,
Migrationen 026 und 027). **Keine Zugangsdaten in dieses Repo:** es ist öffentlich.

## Was Roger liefert

- Berichtstext (nur Texte übernehmen, die Roger liefert oder freigibt; Anrede auf der Website: „ihr“)
- Einzelergebnisse, meist aus dem Ergebnisdienst kopiert (`ergebnisdienst.schachbund.de/bedm.php?liga=…`)
- optional ein Foto (oft `.webp` oder `.jpg` vom Handy)

## Einmalig auf einem neuen Rechner

1. Repo klonen: `git clone git@github.com:littlecapa/homepage_scbb.git ~/schachclub-wordpress`
2. Eigenen SSH-Schlüssel für diesen Rechner anlegen (`ssh-keygen -t ed25519`) und den öffentlichen Teil
   auf dem Server in `~/.ssh/authorized_keys` eintragen (einmal von einem Rechner aus, der schon Zugang hat,
   oder über das IONOS-Panel). Ein Schlüssel je Rechner, damit er einzeln entfernbar bleibt.
3. `.deploy.env` im Repo anlegen (steht in `.gitignore`):
   `SCBB_SSH=<ssh-benutzer>@<ssh-host>` – Werte von der Confluence-Seite „Zugangsdaten (vertraulich)“.
4. Prüfen: `source .deploy.env && ssh "$SCBB_SSH" 'wp --path=public option get siteurl'`
5. Werkzeuge: macOS (`sips` für die Bildumwandlung), `python3`, `rsync`, `git`. PHP gibt es lokal nicht.
6. Für Claude: Zugriff auf Confluence `littlecapa.atlassian.net` (Runbook, Space HS, Seite 871661569).

## Ablauf

### 1. Aktuellen Stand holen – immer zuerst

```bash
cd ~/schachclub-wordpress && git pull --ff-only && git status -sb
```

Nie von einem veralteten Stand ausrollen: `deploy.sh` spiegelt Theme und `content/` mit `--delete` und
überschreibt die festen Seiten. Am 20.12.2026 lag der lokale Stand 37 Commits zurück; die Website war
einige Minuten auf altem Stand.

### 2. Foto vorbereiten

```bash
D=content/news/JJJJ-MM-TT-<mannschaft>-<gegner>          # z. B. 2026-12-20-1m-lieme
mkdir -p $D
sips -s format jpeg -s formatOptions 82 -Z 1600 <foto.webp> --out $D/<name>.jpg
cp $D/<name>.jpg theme/scbb/assets/fotos/                # nur wenn das Foto auch auf die Mannschaftsseite soll
```

Fotos mit Kfz-Kennzeichen oder Unbeteiligten vorher unkenntlich machen (`tools/verdecken.py`).
Alt-Text beschreibt, was zu sehen ist; Personen nur benennen, wenn sie sicher bekannt sind.

### 3. News als Migration

Nächste freie Nummer: `ls migrations | tail -1` (und auf dem Server
`wp option list --search="scbb_migration_*"`). Vorlage kopieren:

```bash
cp migrations/026-news-1m-lieme.sh migrations/NNN-news-<kurz>.sh
```

Anpassen: Kopfkommentar, `DIR`, `SLUG`, Marker `scbb_migration_NNN` (3 Stellen), `--post_date`,
Titel, Alt-Text, Bildunterschrift, Text, Tabelle, Link auf die Mannschaftsseite, Auszug (`--post_excerpt`).

- **`--post_date` muss in der Vergangenheit liegen**, sonst ist der Beitrag nur „geplant“ (siehe Migration 023).
- **Einzelergebnisse: Heimmannschaft immer links**, Ergebnis aus Sicht der Heimmannschaft.
  Spalten: Brett | Heim | Ergebnis | Gast; Fußzeile „Gesamt“ mit Endstand.
- Bezirksliga: Mannschaftspunkte (Sieg 3, Remis 2, Niederlage 1) zusätzlich erklären (Vorlage Migration 018).
- Spielernamen vollständig (Vorname Nachname), Titel wie FM/IM/GM voranstellen.
- Kategorie ist immer `mannschaften`.

### 4. Mannschaftsseite `content/mannschaften-<n>.html`

- Tabelle „Aufstellung und Einzelergebnisse“: in der Spalte der Runde (R1…R9) für jeden Spieler
  `1`, `0,5` oder `0` eintragen (2. Mannschaft/Bezirksliga: `3`/`2`/`1`, `+` kampflos), dann
  Spalten **Pkt.** und **Spl.** je Spieler und die Fußzeile **Gesamt** (Rundensumme, Punkte, Partien;
  ggf. `%`) neu rechnen. Ersatzspieler (Rang 1001 ff.) nicht vergessen.
- Tabelle „Termine und Ergebnisse“: Ergebnis in der Form `4 – 4` eintragen (Halbgeviertstrich mit Leerzeichen).
- Optional Foto als Bild-Block `scbb-foto` über „Aufstellung und Einzelergebnisse“ (Vorlage: `mannschaften-1.html`, Lieme).

### 5. Termine `content/termine.html`

Die Zeile des gespielten Termins (und andere vergangene Termine) entfernen.

### 6. Ausrollen – nur nach Rogers Okay

```bash
git pull --ff-only                                      # noch einmal, falls inzwischen jemand gepusht hat
./deploy.sh
source .deploy.env && ssh "$SCBB_SSH" 'bash -s' < migrations/NNN-news-<kurz>.sh
```

Geänderte PHP-Dateien vorher auf dem Server mit `php -l` prüfen (siehe CLAUDE.md).

### 7. Live prüfen

Der Server cacht bis zu einer Stunde; zum Prüfen `?nc=<zufall>` anhängen.

- Beitrag: `https://schachclub-bonn-beuel-iwkfls8goq.live-website.com/<slug>/` (Text, Foto, Tabelle)
- Mannschaftsseite: `/mannschaften/<n>-mannschaft/` (Foto, Runde, Summen, Spielplan)
- `/news/` und Startseite: Beitrag erscheint, Kacheln unverändert

### 8. Korrekturen nach dem Ausrollen

Eine ausgeführte Migration läuft nicht noch einmal. Für Änderungen am Live-Beitrag eine neue Migration
schreiben (Vorlagen: 019 für Titel/Slug, 027 für Textersetzung per `str_replace`) **und** die ursprüngliche
Migration ebenfalls anpassen, damit ein Neuaufbau gleich das richtige Ergebnis liefert.

### 9. Commit, Runbook, Push

1. `git add` (nur die betroffenen Dateien), `git commit` mit Nachricht wie
   „1. Mannschaft: 4:4 bei SF Lieme (News per Migration 026, Foto, Einzelergebnisse R4, Spielplan); Termin 20.12. entfernt“
   und der Zeile `Co-Authored-By: …`, wenn Claude beteiligt war.
2. **Runbook** (Confluence, Seite 871661569): neue Zeile am Ende der Tabelle „Entscheidungen“
   (Datum | Änderung mit Commit-Hash, Migration, Beitrags-ID | „Wunsch Roger“) und die Überschrift
   „Ist-Stand der Umgebung (Datum, Commit …)“ aktualisieren. Für Claude: Seite ist ~170.000 Zeichen;
   statt die ganze Seite zu ersetzen, gezielt per `updateConfluenceContent` mit `edits`
   (`insertNodeAfter` auf die `data-local-id` der letzten Tabellenzeile, `replaceNode` für die Überschrift),
   vorher mit `dryRun` prüfen.
3. `git push` **getrennt** vom Commit und erst nach Rogers Okay.

## Kurzauftrag für Claude

> Neue News für unsere Homepage (Repo `~/schachclub-wordpress`, Anleitung `docs/anleitung-spielbericht.md`):
> <Berichtstext>, Einzelergebnisse: <aus dem Ergebnisdienst kopiert>, Foto angehängt.
> Bitte auch die Mannschaftsseite aktualisieren.
