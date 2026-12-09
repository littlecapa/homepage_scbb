#!/usr/bin/env bash
# Einmalige Migration: News „Schnellschachturnier Dezember: Ulas Annak gewinnt“ (08.12.2026, Kategorie „Turniere“)
# mit Foto der beiden Erstplatzierten an Brett 1 aus content/news/2026-12-08-schnellschach-dezember/
# (von deploy.sh nach ~/scbb-content übertragen); das Foto ist Beitragsbild (Teaser).
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/020-news-schnellschach-dezember-2026.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

DIR="$HOME/scbb-content/news/2026-12-08-schnellschach-dezember"
SLUG=schnellschachturnier-dezember-2026-ulas-annak-gewinnt

if wp option get scbb_migration_020 >/dev/null 2>&1; then
  echo "Migration 020 wurde bereits am $(wp option get scbb_migration_020) ausgeführt – nichts zu tun."
  exit 0
fi
if [ -n "$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)" ]; then
  echo "Beitrag $SLUG existiert schon – nichts zu tun."
  exit 0
fi

KAT_ID=$(wp term list category --slug=turniere --field=term_id)
[ -n "$KAT_ID" ] || { echo "Kategorie „Turniere“ fehlt (Migration 007)."; exit 1; }

TEXT='28 Teilnehmende, 5 Runden Schweizer System. Es gewann <strong>Ulas Annak</strong> mit 4,5 Punkten vor Klaus Rybarczyk (4,5) und Steffen Lorenz (4).'
ALT='Ulas Annak und Klaus Rybarczyk, die beiden Erstplatzierten, an Brett 1 beim Schnellschachturnier im Dezember'

POST_ID=$(wp post create --post_type=post --post_status=publish \
  --post_date="2026-12-08 23:00:00" \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="Schnellschachturnier Dezember: Ulas Annak gewinnt" --porcelain)

FOTO=$(wp media import "$DIR/schnellschach-dezember-brett1.jpg" --post_id="$POST_ID" --featured_image \
  --title="Schnellschachturnier Dezember 2026" --alt="$ALT" --porcelain)
U_FOTO=$(wp eval "echo wp_get_attachment_image_url($FOTO, 'large');")

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>$TEXT</p>
<!-- /wp:paragraph -->

<!-- wp:image {"id":$FOTO,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_FOTO" alt="$ALT" class="wp-image-$FOTO"/></figure>
<!-- /wp:image -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/turniere/schnellschachturniere/schnellschachturnier-2026-12/">Kreuztabelle des Schnellschachturniers Dezember 2026</a></p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_content="$(printf '%s' "$INHALT")" \
  --post_excerpt="$(echo "$TEXT" | sed 's/<[^>]*>//g')"

wp option add scbb_migration_020 "$(date +%Y-%m-%d)"
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID), Bild $FOTO."
