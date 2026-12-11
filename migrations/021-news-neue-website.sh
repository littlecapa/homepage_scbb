#!/usr/bin/env bash
# Einmalige Migration: News „Willkommen auf unserer neuen Website“ (30.11.2026, Kategorie „Allgemein“) mit Verweis auf
# die Seite /neue-website/. Ersetzt die Startseiten-Kachel, die am 2026-12-11 der Vereinsgeschichte Platz gemacht hat.
# Foto aus content/news/2026-11-30-neue-website/ (von deploy.sh nach ~/scbb-content übertragen) ist Beitragsbild.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/021-news-neue-website.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

DIR="$HOME/scbb-content/news/2026-11-30-neue-website"
SLUG=willkommen-auf-unserer-neuen-website

if wp option get scbb_migration_021 >/dev/null 2>&1; then
  echo "Migration 021 wurde bereits am $(wp option get scbb_migration_021) ausgeführt – nichts zu tun."
  exit 0
fi
if [ -n "$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)" ]; then
  echo "Beitrag $SLUG existiert schon – nichts zu tun."
  exit 0
fi

KAT_ID=$(wp option get default_category)
TEXT='Alle News seit 2015, Partien zum Nachspielen, Termine, Turnierergebnisse und unsere Vereinszeitung – jetzt übersichtlich und auch auf dem Handy.'
ALT='Die neue Startseite des Schachclubs im Browserfenster'

POST_ID=$(wp post create --post_type=post --post_status=publish \
  --post_date="2026-11-30 12:00:00" \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="Willkommen auf unserer neuen Website" --porcelain)

FOTO=$(wp media import "$DIR/neue-website.jpg" --post_id="$POST_ID" --featured_image \
  --title="Neue Website 2026" --alt="$ALT" --porcelain)

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>$TEXT</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/neue-website/">Warum wir die Website neu aufgesetzt haben</a></p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_content="$(printf '%s' "$INHALT")" --post_excerpt="$TEXT"

wp option add scbb_migration_021 "$(date +%Y-%m-%d)"
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID), Bild $FOTO."
