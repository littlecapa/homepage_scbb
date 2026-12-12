#!/usr/bin/env bash
# Einmalige Migration: Bericht U16 gegen SK Troisdorf 2 (U16 2. Klasse Süd, Runde 2, 12.12.2026) als News in der
# Kategorie „Mannschaften“. Fotos der vier Spieler (mit den Eltern abgestimmt, Angabe Roger) und Collage als
# Beitragsbild in content/news/2026-12-12-u16-troisdorf/ (von deploy.sh nach ~/scbb-content übertragen).
# Namen der Gegner (Minderjährige) bewusst nicht im Beitrag.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/022-news-u16-troisdorf.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }
DIR="$HOME/scbb-content/news/2026-12-12-u16-troisdorf"
SLUG=u16-gewinnt-12-4-gegen-sk-troisdorf-2

if wp option get scbb_migration_022 >/dev/null 2>&1; then
  echo "Migration 022 wurde bereits am $(wp option get scbb_migration_022) ausgeführt – nichts zu tun."
  exit 0
fi
if [ -n "$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)" ]; then
  echo "Beitrag $SLUG existiert schon – nichts zu tun."
  exit 0
fi

KAT_ID=$(wp term list category --slug=mannschaften --field=term_id)
[ -n "$KAT_ID" ] || { echo "Kategorie „Mannschaften“ fehlt (Migration 006)."; exit 1; }
POST_ID=$(wp post create --post_type=post --post_status=publish \
  --post_date="2026-12-12 18:30:00" \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="Erster Sieg: U16 gewinnt 12:4 gegen SK Troisdorf 2" --porcelain)

bild() { wp media import "$DIR/$1" --post_id="$POST_ID" --title="$2" --alt="$3" --porcelain; }
TEAM=$(wp media import "$DIR/u16-2026-12-12-team.jpg" --post_id="$POST_ID" --featured_image \
  --title="U16 am 12.12.2026" --alt="Noah, Daio, Rune und Julian nebeneinander, jeweils am Schachbrett" --porcelain)
NOAH=$(bild u16-2026-12-12-noah.jpg "Noah" "Noah an Brett 1, den Kopf auf die Hand gestützt")
DAIO=$(bild u16-2026-12-12-daio.jpg "Daio" "Daio im blauen Vereinspullover am Brett")
RUNE=$(bild u16-2026-12-12-rune.jpg "Rune" "Rune mit grünem Stirnband denkt über den nächsten Zug nach")
JULIAN=$(bild u16-2026-12-12-julian.jpg "Julian" "Julian im blauen Vereinsshirt, die Hände vor dem Brett gefaltet")
url() { wp eval "echo wp_get_attachment_image_url($1, 'large');"; }
U_NOAH=$(url $NOAH); U_DAIO=$(url $DAIO); U_RUNE=$(url $RUNE); U_JULIAN=$(url $JULIAN)

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>Geschafft: Am 2. Spieltag der U16 2. Klasse Süd hat unsere U16 ihren ersten Mannschaftskampf gewonnen – und das gleich gegen den Tabellenführer. SK Troisdorf 2 wurde zu Hause mit 12:4 besiegt. Noah und Julian gewannen ihre Partien, Rune spielte remis, und Daio gewann kampflos. Herzlichen Glückwunsch!</p>
<!-- /wp:paragraph -->

<!-- wp:gallery {"linkTo":"none","columns":2,"imageCrop":false,"className":"scbb-galerie"} -->
<figure class="wp-block-gallery has-nested-images columns-2 scbb-galerie"><!-- wp:image {"id":$NOAH,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_NOAH" alt="Noah an Brett 1, den Kopf auf die Hand gestützt" class="wp-image-$NOAH"/><figcaption class="wp-element-caption">Noah (Brett 1)</figcaption></figure>
<!-- /wp:image -->

<!-- wp:image {"id":$DAIO,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_DAIO" alt="Daio im blauen Vereinspullover am Brett" class="wp-image-$DAIO"/><figcaption class="wp-element-caption">Daio (Brett 2)</figcaption></figure>
<!-- /wp:image -->

<!-- wp:image {"id":$RUNE,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_RUNE" alt="Rune mit grünem Stirnband denkt über den nächsten Zug nach" class="wp-image-$RUNE"/><figcaption class="wp-element-caption">Rune (Brett 3)</figcaption></figure>
<!-- /wp:image -->

<!-- wp:image {"id":$JULIAN,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_JULIAN" alt="Julian im blauen Vereinsshirt, die Hände vor dem Brett gefaltet" class="wp-image-$JULIAN"/><figcaption class="wp-element-caption">Julian (Brett 4)</figcaption></figure>
<!-- /wp:image --></figure>
<!-- /wp:gallery -->

<!-- wp:heading {"level":3} -->
<h3 class="wp-block-heading">Einzelergebnisse</h3>
<!-- /wp:heading -->

<!-- wp:table {"hasFixedLayout":false,"className":"scbb-tabelle"} -->
<figure class="wp-block-table scbb-tabelle"><table><thead><tr><th>Brett</th><th>SC Bonn Beuel</th><th>Ergebnis</th><th></th></tr></thead><tbody><tr><td>1</td><td>Noah Yang</td><td>3:1</td><td>Sieg</td></tr><tr><td>2</td><td>Daio Moussavian</td><td>4:0</td><td>kampflos</td></tr><tr><td>3</td><td>Rune Koch</td><td>2:2</td><td>Remis</td></tr><tr><td>4</td><td>Julian Tabares</td><td>3:1</td><td>Sieg</td></tr></tbody><tfoot><tr><td></td><td>Gesamt</td><td>12:4</td><td></td></tr></tfoot></table></figure>
<!-- /wp:table -->

<!-- wp:paragraph {"className":"scbb-klein"} -->
<p class="scbb-klein">In der Jugendliga zählt ein Sieg 3:1, ein Remis 2:2 und ein kampfloser Sieg 4:0 – daraus ergibt sich das Mannschaftsergebnis 12:4 (nach klassischer Zählung 3,5:0,5).</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/mannschaften/u16/">Aufstellung, Ergebnisse und Termine der U16</a></p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_content="$(printf '%s' "$INHALT")" \
  --post_excerpt="Unsere U16 hat ihren ersten Mannschaftskampf gewonnen: 12:4 gegen Tabellenführer SK Troisdorf 2. Siege für Noah und Julian, Remis für Rune, Daio gewann kampflos."

wp option add scbb_migration_022 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID), Bilder $TEAM/$NOAH/$DAIO/$RUNE/$JULIAN."
