#!/usr/bin/env bash
# Einmalige Migration: News „Javokhir Sindarov ist neuer Schachweltmeister!“ (10.12.2026, Kategorie „Allgemein“) mit Verweis
# auf die Seite /schach-wm-2026/. Ersetzt die Startseiten-Kachel, die am 2026-12-16 dem Jahresgruß des Vorstands Platz gemacht hat.
# Foto aus dem Theme (assets/fotos/aktuelles/wm-2026-partie-5.jpg) ist Beitragsbild und steht mit Bildnachweis im Inhalt.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/025-news-schach-wm-2026.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

BILD="$WP_PATH/wp-content/themes/scbb/assets/fotos/aktuelles/wm-2026-partie-5.jpg"
SLUG=sindarov-ist-neuer-schachweltmeister

if wp option get scbb_migration_025 >/dev/null 2>&1; then
  echo "Migration 025 wurde bereits am $(wp option get scbb_migration_025) ausgeführt – nichts zu tun."
  exit 0
fi
if [ -n "$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)" ]; then
  echo "Beitrag $SLUG existiert schon – nichts zu tun."
  exit 0
fi

KAT_ID=$(wp option get default_category)
TEXT='Remis in Partie 13: Javokhir Sindarov (Usbekistan) gewinnt die Schach-WM 2026 gegen Titelverteidiger Gukesh D. (Indien) mit 7,5–5,5. Er ist der 19. Weltmeister der Geschichte.'
ALT='Javokhir Sindarov und Gukesh D. geben sich vor der Partie die Hand'

POST_ID=$(wp post create --post_type=post --post_status=publish \
  --post_date="2026-12-10 22:00:00" \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="Javokhir Sindarov ist neuer Schachweltmeister!" --porcelain)

FOTO=$(wp media import "$BILD" --post_id="$POST_ID" --featured_image \
  --title="Schach-WM 2026" --alt="$ALT" --caption="Foto: Michal Walusza / FIDE" --porcelain)
URL=$(wp post get "$FOTO" --field=guid)

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>$TEXT</p>
<!-- /wp:paragraph -->

<!-- wp:image {"id":$FOTO,"sizeSlug":"full","linkDestination":"none","className":"scbb-foto"} -->
<figure class="wp-block-image size-full scbb-foto"><img src="$URL" alt="$ALT" class="wp-image-$FOTO"/><figcaption class="wp-element-caption">Foto: Michal Walusza / FIDE</figcaption></figure>
<!-- /wp:image -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/schach-wm-2026/">Alle Partien, Analysen und der Endstand der WM 2026</a></p>
<!-- /wp:paragraph -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/schach-wm-2026/weltmeister/">Alle Schachweltmeister seit 1886</a></p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_content="$(printf '%s' "$INHALT")" --post_excerpt="$TEXT"

wp option add scbb_migration_025 "$(date +%Y-%m-%d)"
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID), Bild $FOTO."
