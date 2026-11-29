#!/usr/bin/env bash
# Einmalige Migration: Bericht 1. Mannschaft gegen SV Letmathe (NRW-Liga, 3. Spieltag, 29.11.2026) als News
# in der Kategorie „Mannschaften“. Fotos (Florian Meinecke) in content/news/2026-11-29-1m-letmathe/
# (von deploy.sh nach ~/scbb-content übertragen); Martin Haag als Beitragsbild.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/014-news-1m-letmathe.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }
DIR="$HOME/scbb-content/news/2026-11-29-1m-letmathe"
SLUG=1-mannschaft-unterliegt-sv-letmathe

if wp option get scbb_migration_014 >/dev/null 2>&1; then
  echo "Migration 014 wurde bereits am $(wp option get scbb_migration_014) ausgeführt – nichts zu tun."
  exit 0
fi
if [ -n "$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)" ]; then
  echo "Beitrag $SLUG existiert schon – nichts zu tun."
  exit 0
fi

KAT_ID=$(wp term list category --slug=mannschaften --field=term_id)
POST_ID=$(wp post create --post_type=post --post_status=publish \
  --post_date="2026-11-29 17:00:00" \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="1. Mannschaft unterliegt SV Letmathe nach hartem Kampf mit 3:5" --porcelain)

MARTIN=$(wp media import "$DIR/1m-letmathe-martin-haag.jpg" --post_id="$POST_ID" --featured_image \
  --title="Martin Haag" --alt="Martin Haag am ersten Brett, über die Stellung gebeugt" --porcelain)
NILS=$(wp media import "$DIR/1m-letmathe-nils-weeger.jpg" --post_id="$POST_ID" \
  --title="Nils Weeger" --alt="Nils Weeger an Brett 6, den Kopf in die Hände gestützt" --porcelain)
CARSTEN=$(wp media import "$DIR/1m-letmathe-carsten-schirrmacher.jpg" --post_id="$POST_ID" \
  --title="Carsten Schirrmacher" --alt="Carsten Schirrmacher an Brett 7" --porcelain)
U_MARTIN=$(wp eval "echo wp_get_attachment_image_url($MARTIN, 'large');")
U_NILS=$(wp eval "echo wp_get_attachment_image_url($NILS, 'large');")
U_CARSTEN=$(wp eval "echo wp_get_attachment_image_url($CARSTEN, 'large');")

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>Im heutigen Meisterschaftsspiel konnten wir gegen Letmathe fast in Bestbesetzung antreten. Dennoch gab es nach langem und hartem Kampf eine 3:5-Niederlage. An den ersten Brettern konnte nur Martin ein Remis gegen IM Jeroen Bosch herausholen, die Siege von Nils und Carsten haben leider nicht gereicht.</p>
<!-- /wp:paragraph -->

<!-- wp:gallery {"linkTo":"none","columns":3,"imageCrop":false,"className":"scbb-galerie"} -->
<figure class="wp-block-gallery has-nested-images columns-3 scbb-galerie"><!-- wp:image {"id":$MARTIN,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_MARTIN" alt="Martin Haag am ersten Brett, über die Stellung gebeugt" class="wp-image-$MARTIN"/><figcaption class="wp-element-caption">Martin</figcaption></figure>
<!-- /wp:image -->

<!-- wp:image {"id":$NILS,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_NILS" alt="Nils Weeger an Brett 6, den Kopf in die Hände gestützt" class="wp-image-$NILS"/><figcaption class="wp-element-caption">Nils</figcaption></figure>
<!-- /wp:image -->

<!-- wp:image {"id":$CARSTEN,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_CARSTEN" alt="Carsten Schirrmacher an Brett 7" class="wp-image-$CARSTEN"/><figcaption class="wp-element-caption">Carsten</figcaption></figure>
<!-- /wp:image --><figcaption class="blocks-gallery-caption wp-element-caption">Fotos: Florian Meinecke – danke!</figcaption></figure>
<!-- /wp:gallery -->

<!-- wp:heading {"level":3} -->
<h3 class="wp-block-heading">Einzelergebnisse</h3>
<!-- /wp:heading -->

<!-- wp:table {"hasFixedLayout":false,"className":"scbb-tabelle"} -->
<figure class="wp-block-table scbb-tabelle"><table><thead><tr><th>Brett</th><th>SC Bonn Beuel 1</th><th>Ergebnis</th><th>SV Letmathe 1</th></tr></thead><tbody><tr><td>1</td><td>FM Martin Haag</td><td>½:½</td><td>IM Jeroen Bosch</td></tr><tr><td>2</td><td>Oliver Albrecht</td><td>0:1</td><td>GM Thorsten Michael Haub</td></tr><tr><td>3</td><td>Marko Perestjuk</td><td>0:1</td><td>FM Jiri Soukup</td></tr><tr><td>4</td><td>FM Peter Rechmann</td><td>0:1</td><td>CM Thomas Mollema</td></tr><tr><td>5</td><td>Thilo Hoppe</td><td>0:1</td><td>Martin Grürmann</td></tr><tr><td>6</td><td>Nils Weeger</td><td>1:0</td><td>Sascha Pfleger</td></tr><tr><td>7</td><td>Carsten Schirrmacher</td><td>1:0</td><td>Darius Tomiczny</td></tr><tr><td>8</td><td>Roger Lorenz</td><td>½:½</td><td>Guido Heeke</td></tr></tbody><tfoot><tr><td></td><td>Gesamt</td><td>3:5</td><td></td></tr></tfoot></table></figure>
<!-- /wp:table -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/mannschaften/1-mannschaft/">Aufstellung, Ergebnisse und Termine der 1. Mannschaft</a></p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_content="$(printf '%s' "$INHALT")" \
  --post_excerpt="Fast in Bestbesetzung, aber nach langem und hartem Kampf unterlag die 1. Mannschaft dem SV Letmathe mit 3:5. Martin holte ein Remis gegen IM Jeroen Bosch, Nils und Carsten gewannen."

wp option add scbb_migration_014 "$(date +%Y-%m-%d)"
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID), Bilder $MARTIN/$NILS/$CARSTEN."
