#!/usr/bin/env bash
# Einmalige Migration: News „Neu bei uns: Turniere in der Region“ (Kategorie „Turniere“) mit Verweis auf
# /turniere/turniere-in-der-region/. Löst die News zum Schachfestival Monheim als neueste News ab (Startseite zeigt die drei
# neuesten); die Monheim-News bleibt bestehen, die Turnierliste verlinkt sie.
# Foto (von Roger) in content/news/2026-12-23-turniere-region/ (von deploy.sh nach ~/scbb-content übertragen),
# zugleich Beitragsbild.
# Ohne --post_date: Es gilt der Zeitpunkt der Ausführung.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/028-news-turniere-region.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

BILD="$HOME/scbb-content/news/2026-12-23-turniere-region/turniersaal.jpg"
SLUG=neu-turniere-in-der-region

if wp option get scbb_migration_028 >/dev/null 2>&1; then
  echo "Migration 028 wurde bereits am $(wp option get scbb_migration_028) ausgeführt – nichts zu tun."
  exit 0
fi
if [ -n "$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)" ]; then
  echo "Beitrag $SLUG existiert schon – nichts zu tun."
  exit 0
fi

KAT_ID=$(wp term list category --slug=turniere --field=term_id)
[ -n "$KAT_ID" ] || { echo "Kategorie „Turniere“ fehlt."; exit 1; }
[ -f "$BILD" ] || { echo "Foto fehlt: $BILD"; exit 1; }
ALT='Blick von oben in einen vollbesetzten Turniersaal: lange Tischreihen mit Schachbrettern, an denen viele Spieler sitzen'

POST_ID=$(wp post create --post_type=post --post_status=draft \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="Neu bei uns: Turniere in der Region" --porcelain)

FOTO=$(wp media import "$BILD" --post_id="$POST_ID" --featured_image \
  --title="Turniersaal" --alt="$ALT" --porcelain)
URL=$(wp eval "echo wp_get_attachment_image_url($FOTO, 'large');")

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>Ihr sucht ein Schachturnier in der Nähe? Auf unserer Website findet ihr jetzt eine Übersicht kommender Turniere anderer Veranstalter in unserer Gegend, mit Datum, Ort und Link zum Veranstalter.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/turniere/turniere-in-der-region/">Zur Übersicht: Turniere in der Region</a></p>
<!-- /wp:paragraph -->

<!-- wp:image {"id":$FOTO,"sizeSlug":"large","linkDestination":"none","className":"scbb-foto"} -->
<figure class="wp-block-image size-large scbb-foto"><img src="$URL" alt="$ALT" class="wp-image-$FOTO"/></figure>
<!-- /wp:image -->

<!-- wp:paragraph -->
<p>Mit dabei sind zurzeit der Weihnachtsferien-Cup für Jugendliche in Wermelskirchen, das Lohmarer Schach-Open, zwei Turniere in Brühl und das Schachfestival in Monheim. Euch fehlt ein Turnier? Schreibt uns an <a href="mailto:scbonnbeuel@gmail.com">scbonnbeuel@gmail.com</a>.</p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_status=publish --post_content="$(printf '%s' "$INHALT")" \
  --post_excerpt="Ihr sucht ein Schachturnier in der Nähe? Unsere neue Übersicht zeigt kommende Turniere in der Region mit Datum, Ort und Link zum Veranstalter."

wp option add scbb_migration_028 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID), Bild $FOTO."
