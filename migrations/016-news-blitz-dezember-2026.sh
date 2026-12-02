#!/usr/bin/env bash
# Einmalige Migration: News „Blitzturnier Dezember: Alexander Gaul gewinnt“ (01.12.2026, Kategorie „Turniere“)
# mit zwei Fotos vom Turnierabend aus content/news/2026-12-01-blitz-dezember/ (von deploy.sh nach ~/scbb-content
# übertragen); das Foto mit den vielen Spielern ist Beitragsbild (Teaser).
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/016-news-blitz-dezember-2026.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }
DIR="$HOME/scbb-content/news/2026-12-01-blitz-dezember"
SLUG=blitzturnier-dezember-2026-alexander-gaul-gewinnt

if wp option get scbb_migration_016 >/dev/null 2>&1; then
  echo "Migration 016 wurde bereits am $(wp option get scbb_migration_016) ausgeführt – nichts zu tun."
  exit 0
fi
if [ -n "$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)" ]; then
  echo "Beitrag $SLUG existiert schon – nichts zu tun."
  exit 0
fi

KAT_ID=$(wp term list category --slug=turniere --field=term_id)
[ -n "$KAT_ID" ] || { echo "Kategorie „Turniere“ fehlt (Migration 007)."; exit 1; }

TEXT='26 Teilnehmende, 11 Runden Schweizer System. Es gewann <strong>Alexander Gaul</strong> mit 8,5 Punkten vor Oliver Albrecht (8) und Joram Seewi (7).'

POST_ID=$(wp post create --post_type=post --post_status=publish \
  --post_date="2026-12-01 23:00:00" \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="Blitzturnier Dezember: Alexander Gaul gewinnt" --porcelain)

SAAL=$(wp media import "$DIR/blitz-dezember-turniersaal.jpg" --post_id="$POST_ID" --featured_image \
  --title="Blitzturnier Dezember 2026" --alt="Lange Tischreihe mit Blitzpartien und Schachuhren beim Blitzturnier im Dezember" --porcelain)
PARTIE=$(wp media import "$DIR/blitz-dezember-partie.jpg" --post_id="$POST_ID" \
  --title="Blitzturnier Dezember 2026, Partie" --alt="Zwei Spieler in blauen Vereins-Hoodies des Schachclub Bonn Beuel bei einer Blitzpartie" --porcelain)
U_SAAL=$(wp eval "echo wp_get_attachment_image_url($SAAL, 'large');")
U_PARTIE=$(wp eval "echo wp_get_attachment_image_url($PARTIE, 'large');")

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>$TEXT</p>
<!-- /wp:paragraph -->

<!-- wp:image {"id":$SAAL,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_SAAL" alt="Lange Tischreihe mit Blitzpartien und Schachuhren beim Blitzturnier im Dezember" class="wp-image-$SAAL"/></figure>
<!-- /wp:image -->

<!-- wp:image {"id":$PARTIE,"sizeSlug":"large","linkDestination":"none","className":"scbb-foto--hoch"} -->
<figure class="wp-block-image size-large scbb-foto--hoch"><img src="$U_PARTIE" alt="Zwei Spieler in blauen Vereins-Hoodies des Schachclub Bonn Beuel bei einer Blitzpartie" class="wp-image-$PARTIE"/></figure>
<!-- /wp:image -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/turniere/blitzturniere/blitzturnier-2026-12/">Kreuztabelle des Blitzturniers Dezember 2026</a></p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_content="$(printf '%s' "$INHALT")" \
  --post_excerpt="$(echo "$TEXT" | sed 's/<[^>]*>//g')"

wp option add scbb_migration_016 "$(date +%Y-%m-%d)"
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID), Bilder $SAAL/$PARTIE."
