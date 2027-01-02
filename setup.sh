#!/usr/bin/env bash
# Konfiguration der Vereinsseite Schachclub Bonn Beuel (IONOS Managed WordPress).
# Idempotent: jeder Lauf führt zum selben Ergebnis. Fasst keine Inhalte an.
# Ausführen: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < setup.sh
# Runbook: https://littlecapa.atlassian.net/wiki/spaces/HS/pages/871661569
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

echo "== 0. Datenbank-Backup"
mkdir -p "$HOME/backups"
wp db export "$HOME/backups/db-$(date +%Y%m%d-%H%M%S)-setup.sql" --quiet
ls -1t "$HOME/backups"/db-*.sql | tail -n +11 | xargs -r rm --   # nur die letzten 10 behalten

echo "== 1. Grundeinstellungen"
wp option update blogname "Schachclub Bonn Beuel"
wp option update blogdescription "Traditionsverein mit aktiver Jugendabteilung"
wp language core is-installed de_DE || wp language core install de_DE
wp site switch-language de_DE
wp option update timezone_string "Europe/Berlin"
wp option update date_format "j. F Y"
wp option update time_format "H:i"
wp option update start_of_week 1
wp rewrite structure '/%postname%/' --hard
# Für Suchmaschinen freigegeben (seit 2026-12-22); damit erzeugt WordPress auch die Sitemap /wp-sitemap.xml.
wp option update blog_public 1
# Kommentare und Pingbacks aus (Spam, Moderationsaufwand).
wp option update default_comment_status closed
wp option update default_ping_status closed
wp option update default_pingback_flag 0

echo "== 2. Theme"
# Eltern-Theme: offizielles Standardtheme, langfristig gepflegt, keine Bindung an Drittanbieter (Entscheidung 2026-11-26).
# Child-Theme 'scbb' (Logo, Farben, Kopfbereich) liegt im Repo unter theme/scbb und wird von deploy.sh hochgeladen.
PARENT_THEME="twentytwentyfive"
THEME="scbb"
wp theme is-installed "$PARENT_THEME" || wp theme install "$PARENT_THEME"
if ! wp theme is-installed "$THEME"; then
  echo "FEHLER: Theme '$THEME' fehlt. Bitte über deploy.sh ausführen (lädt theme/scbb hoch)." >&2
  exit 1
fi
wp theme activate "$THEME"
# Andere Themes entfernen (außer aktivem Theme und Eltern-Theme).
for t in $(wp theme list --status=inactive --field=name); do
  [ "$t" = "$PARENT_THEME" ] && continue
  wp theme delete "$t"
done
# Design-Änderungen aus dem Website-Editor verwerfen: Quelle der Wahrheit sind die Dateien im Repo.
for type in wp_template wp_template_part wp_global_styles; do
  for id in $(wp post list --post_type="$type" --post_status=any --format=ids); do
    echo "-- verwerfe Editor-Anpassung $type #$id"
    wp post delete "$id" --force
  done
done
# Vereinslogo als Browser-Icon (Favicon) und Site-Logo; ersetzt den Springer aus dem Onboarding.
LOGO_ID=$(wp post list --post_type=attachment --meta_key=_scbb_asset --meta_value=logo --format=ids)
if [ -z "$LOGO_ID" ]; then
  LOGO_ID=$(wp media import "$WP_PATH/wp-content/themes/$THEME/assets/logo.png" --title="Logo Schachclub Bonn/Beuel" --alt="Logo Schachclub Bonn/Beuel" --porcelain)
  wp post meta update "$LOGO_ID" _scbb_asset logo
fi
wp option update site_icon "$LOGO_ID"
wp option update site_logo "$LOGO_ID"
# Startseite und News-Seite: siehe Abschnitt 4 (Seiten).

echo "== 3. Plugins"
# Erlaubte Plugins: alles, was hier nicht steht, wird entfernt.
# IONOS-System-Plugins (ionos-*) und Must-Use-Plugins (Installatron-Automatik) werden nicht angefasst.
PLUGINS_KEEP=(
  # Neues Plugin nur mit Begründung als Kommentar (Grundsatz seit 2026-11-26: so wenige wie möglich).
  rpb-chessboard  # 2026-11-27: Partien nachspielbar (PGN-Viewer); Editor-Block „Schachpartie“ für News. Gepflegt, ohne externe Dienste.
)
# Besucherstatistik Statify: seit 2026-12-02 TESTWEISE an (Wunsch Roger), damit der Vorstand echte Zahlen sieht;
# Beschluss steht aus (Grundsatz: keine Analyse-Plugins ohne Beschluss). Bei Ablehnung STATISTIK=0 setzen und den
# Absatz „Besucherstatistik“ aus content/datenschutz.html entfernen – setup.sh löscht das Plugin dann samt Daten.
# Statify zählt Seitenaufrufe ohne Cookies und ohne IP-Adressen (je Aufruf nur Datum, Herkunftsseite, Zielseite).
STATISTIK=1
if [ "$STATISTIK" = 1 ]; then PLUGINS_KEEP+=(statify); fi
for p in $(wp plugin list --status=active --field=name; wp plugin list --status=inactive --field=name); do
  case "$p" in ionos-*) continue ;; esac
  if [[ " ${PLUGINS_KEEP[*]-} " == *" $p "* ]]; then continue; fi
  echo "-- entferne $p"
  wp plugin deactivate "$p" --quiet || true
  wp plugin delete "$p"
done
for p in "${PLUGINS_KEEP[@]-}"; do
  [ -z "$p" ] && continue
  wp plugin is-installed "$p" || wp plugin install "$p"
  wp plugin activate "$p"
done
# RPB Chessboard: Brett links fest neben der scrollbaren Notation (Standard „frame“ zeigt das Brett nur als Popup),
# Felder 40 px (Brett 320 px), ohne Zuggeräusch. Figuren in der Notation deutsch (K, D, T, L, S).
wp option update rpbchessboard_navigationBoard scrollLeft
wp option update rpbchessboard_nboSquareSize 40
wp option update rpbchessboard_playSound 0
if [ "$STATISTIK" = 1 ]; then
  # Zählen per JavaScript (snippet 2 = ohne Nonce-Prüfung): IONOS liefert Seiten bis zu 1 Std. aus dem Cache, ohne
  # JavaScript würden diese Aufrufe nicht gezählt, und eine Nonce wäre im Cache veraltet.
  # Daten 365 Tage aufbewahren, im Dashboard 30 Tage und die 10 meistbesuchten Seiten zeigen; eingeloggte Benutzer zählen nicht.
  wp option update statify --format=json \
    '{"days":365,"days_show":30,"limit":10,"today":0,"snippet":2,"blacklist":0,"show_totals":1,"skip":{"logged_in":1}}'
fi

echo "== 4. Pflichtseiten"
ensure_page() {  # ensure_page <slug> <titel> [eltern-id] [status beim Anlegen, Standard: draft]
  local id parent="${3:-0}" status="${4:-draft}"
  id=$(wp post list --post_type=page --name="$1" --post_status=any --format=ids)
  if [ -z "$id" ]; then
    wp post create --post_type=page --post_name="$1" --post_title="$2" --post_parent="$parent" --post_status="$status" --porcelain
  else
    if [ "$parent" != "0" ] && [ "$(wp post get "$id" --field=post_parent)" != "$parent" ]; then
      wp post update "$id" --post_parent="$parent" >&2
    fi
    echo "$id"
  fi
}
IMPRESSUM_ID=$(ensure_page impressum "Impressum")
PRIVACY_ID=$(ensure_page datenschutz "Datenschutzerklärung")
wp option update wp_page_for_privacy_policy "$PRIVACY_ID"

# Rechtstexte kommen aus dem Repo (content/*.html, von deploy.sh nach ~/scbb-content kopiert),
# damit jede Änderung nachvollziehbar ist. Veröffentlicht wird von Hand, wenn der Vorstand den Text bestätigt hat.
sync_content() {  # sync_content <post-id> <datei>
  local file="$HOME/scbb-content/$2" tmp
  [ -f "$file" ] || { echo "-- $2 nicht vorhanden, übersprungen"; return; }
  tmp=$(mktemp)
  grep -v -E '^<!-- (Quelle|Grundlage|Titel):' "$file" > "$tmp"
  if [ "$(wp post get "$1" --field=post_content)" != "$(cat "$tmp")" ]; then
    wp post update "$1" "$tmp"
  fi
  rm -f "$tmp"
}
sync_content "$IMPRESSUM_ID" impressum.html
sync_content "$PRIVACY_ID" datenschutz.html  # von scbb.de übernommen (2026-11-27), veröffentlicht von Hand

# Vereinsseiten aus dem Repo (Inhalte mit Namen, die sich nur bei Wahlen ändern).
UEBER_ID=$(ensure_page ueber "Über uns")
VORSTAND_ID=$(ensure_page vorstand "Vorstand" "$UEBER_ID")
SATZUNG_ID=$(ensure_page satzung "Satzung" "$UEBER_ID" publish)
DSO_ID=$(ensure_page datenschutzordnung "Datenschutzordnung" "$UEBER_ID" publish)
SCHUTZ_ID=$(ensure_page schutzkonzept "Schutzkonzept" "$UEBER_ID" publish)  # Kinder-/Jugendschutz, Version 1.0 vom 09.07.2026
EP_ID=$(ensure_page en-passant "En passant" "$UEBER_ID" publish)      # Vereinszeitung, PDFs per Migration 015
sync_content "$UEBER_ID" ueber.html          # Inhalt von scbb.de/verein (2026-11-27)
sync_content "$VORSTAND_ID" vorstand.html
sync_content "$SATZUNG_ID" satzung.html
sync_content "$DSO_ID" datenschutzordnung.html
sync_content "$SCHUTZ_ID" schutzkonzept.html
sync_content "$EP_ID" en-passant.html
# Über uns + Vorstand wurden als Entwurf angelegt; seit 2026-11-27 mit Inhalt -> veröffentlichen.
[ "$(wp post get "$UEBER_ID" --field=post_title)" = "Über uns" ] || wp post update "$UEBER_ID" --post_title="Über uns"  # hieß früher „Über“
for id in "$UEBER_ID" "$VORSTAND_ID"; do
  [ "$(wp post get "$id" --field=post_status)" = publish ] || wp post update "$id" --post_status=publish
done

# Vereinsgeschichte (/geschichte/) mit Unterseiten Schlegel (/geschichte/schlegel/) und Bundesliga-Fundstücke
# (/geschichte/bundesliga-fundstuecke/), verlinkt von „Über uns“, nicht im Menü
GESCHICHTE_ID=$(ensure_page geschichte "Von Dollendorf nach Beuel: unser Verein seit 1946" 0 publish)
SCHLEGEL_ID=$(ensure_page schlegel "August Wilhelm von Schlegel und das Schach in Bonn" "$GESCHICHTE_ID" publish)
sync_content "$GESCHICHTE_ID" geschichte.html
sync_content "$SCHLEGEL_ID" geschichte-schlegel.html
FUNDSTUECKE_ID=$(ensure_page bundesliga-fundstuecke "Fundstücke aus der Bundesligazeit" "$GESCHICHTE_ID" publish)
sync_content "$FUNDSTUECKE_ID" geschichte-bundesliga-fundstuecke.html

# Kontakt (Inhalt von scbb.de/kontakt, 2026-11-29). Die IONOS-Onboarding-Seite „kontakt“ (Entwurf) wird überschrieben und veröffentlicht.
KONTAKT_ID=$(ensure_page kontakt "Kontakt" 0 publish)
sync_content "$KONTAKT_ID" kontakt.html
[ "$(wp post get "$KONTAKT_ID" --field=post_status)" = publish ] || wp post update "$KONTAKT_ID" --post_status=publish

# Online (Lichess-Team), Menüpunkt „Online“
ONLINE_ID=$(ensure_page online "Online" 0 publish)
sync_content "$ONLINE_ID" online.html

# Detailseiten der Kacheln „Aktuelles“ auf der Startseite (patterns/aktuelles.php). Seiten statt Beiträge,
# damit sie weder in den News noch im Fotoband erscheinen. Nicht im Menü.
NEU_ID=$(ensure_page neue-website "Unsere neue Website" 0 publish)
sync_content "$NEU_ID" neue-website.html
WM_ID=$(ensure_page schach-wm-2026 "Schach-WM 2026: Gukesh – Sindarov" 0 publish)
sync_content "$WM_ID" schach-wm-2026.html
WELTMEISTER_ID=$(ensure_page weltmeister "Die Schachweltmeister" "$WM_ID" publish)
sync_content "$WELTMEISTER_ID" schach-weltmeister.html

# Jugendseiten (Inhalt von littlecapa.com/jugendschach übernommen, 2026-11-26). Beim Anlegen direkt veröffentlicht.
JUGEND_ID=$(ensure_page jugend "Schachjugend" 0 publish)
TRAINING_ID=$(ensure_page training "Jugendschachtraining" "$JUGEND_ID" publish)
sync_content "$JUGEND_ID" jugend.html
sync_content "$TRAINING_ID" jugend-training.html

# Startseite (Inhalt kommt aus templates/front-page.html) und News (Übersicht der Beiträge)
START_ID=$(ensure_page start "Startseite" 0 publish)
NEWS_ID=$(ensure_page news "News" 0 publish)
wp option update show_on_front page
wp option update page_on_front "$START_ID"
wp option update page_for_posts "$NEWS_ID"

# Detailseiten der Bereiche auf der Startseite
TURNIERE_ID=$(ensure_page turniere "Turniere" 0 publish)
MANNSCHAFTEN_ID=$(ensure_page mannschaften "Mannschaften" 0 publish)
sync_content "$TURNIERE_ID" turniere.html
# Unterseiten Turniere: /turniere/vereinsmeisterschaft/, /turniere/blitzturniere/, /turniere/schnellschachturniere/
VM_ID=$(ensure_page vereinsmeisterschaft "Vereinsmeisterschaft" "$TURNIERE_ID" publish)
BLITZ_ID=$(ensure_page blitzturniere "Blitzturniere" "$TURNIERE_ID" publish)
SCHNELL_ID=$(ensure_page schnellschachturniere "Schnellschachturniere" "$TURNIERE_ID" publish)
sync_content "$VM_ID" turniere-vereinsmeisterschaft.html
sync_content "$BLITZ_ID" turniere-blitz.html
sync_content "$SCHNELL_ID" turniere-schnellschach.html
# Vereinsschnellschachmeisterschaft (/turniere/vereinsschnellschachmeisterschaft/, von scbb.de übernommen) mit Archiv
VSSM_ID=$(ensure_page vereinsschnellschachmeisterschaft "Vereinsschnellschachmeisterschaft" "$TURNIERE_ID" publish)
sync_content "$VSSM_ID" turniere-vereinsschnellschachmeisterschaft.html
# Vereinspokal, Bayernpokal (Slugs wie auf scbb.de), Schänzchen-Turnier: Headlines per Schlagwort (Migration 013)
VPOKAL_ID=$(ensure_page vereinspokalturnier "Vereinspokal" "$TURNIERE_ID" publish)
BPOKAL_ID=$(ensure_page bayernpokal "Bayernpokal" "$TURNIERE_ID" publish)
SCHAENZCHEN_ID=$(ensure_page schaenzchen-turnier "Schänzchen-Turnier" "$TURNIERE_ID" publish)
sync_content "$VPOKAL_ID" turniere-vereinspokal.html
sync_content "$BPOKAL_ID" turniere-bayernpokal.html
sync_content "$SCHAENZCHEN_ID" turniere-schaenzchen.html
# Sommerturnier (/turniere/sommerturnier/): vergangenes Turnier, nur Archiv 2015 bis 2018 von scbb.de
SOMMER_ID=$(ensure_page sommerturnier "Sommerturnier" "$TURNIERE_ID" publish)
sync_content "$SOMMER_ID" turniere-sommerturnier.html
# Ehrentafel (/turniere/ehrentafel/): Sieger aller Vereinsturniere je Jahr, verlinkt von Turniere und Über uns
EHRENTAFEL_ID=$(ensure_page ehrentafel "Ehrentafel" "$TURNIERE_ID" publish)
sync_content "$EHRENTAFEL_ID" ehrentafel.html
# Bezirks- & Verbandsturniere (/turniere/bezirks-und-verbandsturniere/), je Turnier eine Unterseite aus content/bezirksturniere/
BEZIRK_ID=$(ensure_page bezirks-und-verbandsturniere "Bezirks- & Verbandsturniere" "$TURNIERE_ID" publish)
sync_content "$BEZIRK_ID" turniere-bezirk.html
# Turniere in der Region (/turniere/turniere-in-der-region/): Liste aus theme/scbb/inc/turniere-region.php
REGION_ID=$(ensure_page turniere-in-der-region "Turniere in der Region" "$TURNIERE_ID" publish)
sync_content "$REGION_ID" turniere-region.html
REGION_ARCHIV_ID=$(ensure_page archiv-turniere-region "Archiv: Turniere in der Region" "$REGION_ID" publish)  # vergangene Turniere
sync_content "$REGION_ARCHIV_ID" turniere-region-archiv.html
# Regelkunde (/turniere/regelkunde/): alle News mit dem Schlagwort „Regelkunde“ (Migration 034)
REGEL_ID=$(ensure_page regelkunde "Regelkunde" "$TURNIERE_ID" publish)
sync_content "$REGEL_ID" turniere-regelkunde.html
# Archive (Vereinsmeisterschaft, Vereinsschnellschachmeisterschaft, Vereinspokal, Bayernpokal): je Saison/Jahr content/<ordner>/<slug>.html,
# Seitentitel aus der Kopfzeile „<!-- Titel: … -->“, Elternseite = Hauptseite des Turniers
archiv_seiten() {  # archiv_seiten <ordner> <eltern-id>
  local f slug titel a_id
  for f in "$HOME/scbb-content/$1/"*.html; do
    [ -f "$f" ] || continue
    slug=$(basename "$f" .html)
    titel=$(sed -n 's/^<!-- Titel: \(.*\) -->$/\1/p' "$f")
    a_id=$(ensure_page "$slug" "$titel" "$2" publish)
    sync_content "$a_id" "$1/$slug.html"
  done
}
archiv_seiten vereinsmeisterschaft "$VM_ID"
archiv_seiten vereinsschnellschachmeisterschaft "$VSSM_ID"
archiv_seiten vereinspokal "$VPOKAL_ID"
archiv_seiten bayernpokal "$BPOKAL_ID"
# Monatsturniere: je Monat content/blitzturniere/blitzturnier-JJJJ-MM.html usw. (erzeugt mit tools/swiss_kreuz.py)
archiv_seiten blitzturniere "$BLITZ_ID"
archiv_seiten schnellschachturniere "$SCHNELL_ID"
archiv_seiten bezirksturniere "$BEZIRK_ID"
archiv_seiten sommerturnier "$SOMMER_ID"
archiv_seiten schaenzchen "$SCHAENZCHEN_ID"
archiv_seiten online "$ONLINE_ID"
sync_content "$MANNSCHAFTEN_ID" mannschaften.html
# Unterseiten Mannschaften: /mannschaften/1-mannschaft/ … /5-mannschaft/ (Slugs wie auf scbb.de), /u16/, /u20/
for n in 1 2 3 4 5; do
  M_ID=$(ensure_page "$n-mannschaft" "$n. Mannschaft" "$MANNSCHAFTEN_ID" publish)
  sync_content "$M_ID" "mannschaften-$n.html"
  # Archiv der Saisons: content/mannschaften/<n>/<slug>.html (Slugs wie auf scbb.de)
  archiv_seiten "mannschaften/$n" "$M_ID"
done
U16_ID=$(ensure_page u16 "U16" "$MANNSCHAFTEN_ID" publish)
U20_ID=$(ensure_page u20 "U20" "$MANNSCHAFTEN_ID" publish)
sync_content "$U16_ID" mannschaften-u16.html
sync_content "$U20_ID" mannschaften-u20.html

# Uhreneinstellungen (/uhreneinstellungen/, DGT 2010), verlinkt von Turniere und Mannschaften, nicht im Menü
UHREN_ID=$(ensure_page uhreneinstellungen "Uhreneinstellungen" 0 publish)
sync_content "$UHREN_ID" uhreneinstellungen.html

# Termine (/termine/): Tabelle „Nächste Termine“, monatlich weiterrollen (content/termine.html)
TERMINE_ID=$(ensure_page termine "Nächste Termine" 0 publish)
wp post update "$TERMINE_ID" --post_title="Nächste Termine" >/dev/null  # Titel auch bei bestehender Seite
sync_content "$TERMINE_ID" termine.html

# Seiten-Templates: nur das Standard-Template des Themes (Reste des Extendify-Themes zurücksetzen).
for id in $(wp post list --post_type=page --post_status=any --format=ids); do
  tpl=$(wp post meta get "$id" _wp_page_template 2>/dev/null || true)
  if [ -n "$tpl" ] && [ "$tpl" != "default" ]; then
    echo "-- Seite #$id: Template '$tpl' -> default"
    wp post meta update "$id" _wp_page_template default
  fi
done

echo "== 5. Menüstruktur"
# Menüpunkte stehen im Kopfbereich: theme/scbb/patterns/header.php

echo "== 6. Benutzerrollen"
# TODO: persönliche Konten statt Sammel-Admin, Rollen für Webmaster, Turnierleiter, Jugendwart.

wp cache flush --quiet || true
echo "Fertig."
