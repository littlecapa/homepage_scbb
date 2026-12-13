#!/usr/bin/env bash
# Einmalige Migration: Spieltag 13.12.2026 im Tentenhaus als News in der Kategorie „Mannschaften“:
# 5. Mannschaft 9:7 gegen SF Lohmar 4, 4. Mannschaft 8:8 gegen SV Hennef 4, 3. Mannschaft 14:10 gegen Rheinbacher SF 2.
# Text nach Roger (2026-12-13). Fotos in content/news/2026-12-13-spieltag-tentenhaus/ (von deploy.sh nach ~/scbb-content
# übertragen); im Saalfoto sind die Gesichter weichgezeichnet. Fotos von Irmuun und Artjom freigegeben (Angabe Roger). Namen der Gegner bewusst nicht im Beitrag (teils Jugendliche).
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/023-news-spieltag-tentenhaus.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }
DIR="$HOME/scbb-content/news/2026-12-13-spieltag-tentenhaus"
SLUG=full-house-im-tentenhaus

if wp option get scbb_migration_023 >/dev/null 2>&1; then
  echo "Migration 023 wurde bereits am $(wp option get scbb_migration_023) ausgeführt – nichts zu tun."
  exit 0
fi
if [ -n "$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)" ]; then
  echo "Beitrag $SLUG existiert schon – nichts zu tun."
  exit 0
fi

KAT_ID=$(wp term list category --slug=mannschaften --field=term_id)
[ -n "$KAT_ID" ] || { echo "Kategorie „Mannschaften“ fehlt (Migration 006)."; exit 1; }
POST_ID=$(wp post create --post_type=post --post_status=publish \
  --post_date="2026-12-13 18:30:00" \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="Full House im Tentenhaus: zwei Siege und ein Remis" --porcelain)

bild() { wp media import "$DIR/$1" --post_id="$POST_ID" --title="$2" --alt="$3" --porcelain; }
SAAL=$(wp media import "$DIR/spieltag-2026-12-13-saal.jpg" --post_id="$POST_ID" --featured_image \
  --title="Spieltag im Tentenhaus am 13.12.2026" --alt="Voller Spielsaal im Tentenhaus: zwei lange Tischreihen, an allen Brettern wird gespielt" --porcelain)
FLUR=$(bild spieltag-2026-12-13-brett1.jpg "Brett 1 im Flur" "Zwei Spieler an Brett 1 an einem Tisch im Flur vor der Garderobe")
IRMUUN=$(bild spieltag-2026-12-13-irmuun.jpg "Irmuun" "Irmuun im braunen Kapuzenpullover am Brett")
KONZ=$(bild spieltag-2026-12-13-konzentration.jpg "Artjom" "Artjom im grauen Pullover stützt das Kinn auf die Hand und schaut aufs Brett")
url() { wp eval "echo wp_get_attachment_image_url($1, 'large');"; }
U_SAAL=$(url $SAAL); U_FLUR=$(url $FLUR); U_IRMUUN=$(url $IRMUUN); U_KONZ=$(url $KONZ)

tabelle() { # $1 Mannschaft, $2 Zeilen, $3 Gesamt
  printf '%s' "<!-- wp:table {\"hasFixedLayout\":false,\"className\":\"scbb-tabelle\"} -->
<figure class=\"wp-block-table scbb-tabelle\"><table><thead><tr><th>Brett</th><th>$1</th><th>Ergebnis</th></tr></thead><tbody>$2</tbody><tfoot><tr><td></td><td>Gesamt</td><td>$3</td></tr></tfoot></table></figure>
<!-- /wp:table -->"
}
z() { printf '<tr><td>%s</td><td>%s</td><td>%s</td></tr>' "$1" "$2" "$3"; }
T5=$(tabelle "SC Bonn Beuel 5" "$(z 1 'Noah Yang' 2:2)$(z 2 'Melih Kalkan' 1:3)$(z 3 'Irmuun Bat-Otgon' 3:1)$(z 4 'Artjom Miller' 3:1)" "9:7")
T4=$(tabelle "SC Bonn Beuel 4" "$(z 1 'Dr. Kurt-Albrecht Köhler' 1:3)$(z 2 'Martin Willms' 3:1)$(z 3 'Jan Krause' 3:1)$(z 4 'Salma Timezquid' 1:3)" "8:8")
T3=$(tabelle "SC Bonn Beuel 3" "$(z 1 'Hans-Bernd von der Lippe' 2:2)$(z 2 'Qani Iljazi' 3:1)$(z 3 'Dennis den Brok' 1:3)$(z 4 'Luis Saalfeld' 3:1)$(z 5 'Wilfried Wolfgang' 2:2)$(z 6 'Justin Brands' 3:1)" "14:10")

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>Full House im Tentenhaus! Keine Sorge, wir sind nicht zum Poker gewechselt, es wird weiterhin Schach gespielt. Am heutigen Spieltag waren aber drei Mannschaften im Tentenhaus im Einsatz, so dass es keine freien Plätze mehr gab.</p>
<!-- /wp:paragraph -->

<!-- wp:image {"id":$SAAL,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_SAAL" alt="Voller Spielsaal im Tentenhaus: zwei lange Tischreihen, an allen Brettern wird gespielt" class="wp-image-$SAAL"/><figcaption class="wp-element-caption">Kein Platz mehr frei: der Spielsaal im Tentenhaus am 13. Dezember</figcaption></figure>
<!-- /wp:image -->

<!-- wp:heading {"level":3} -->
<h3 class="wp-block-heading">5. Mannschaft: 9:7 gegen SF Lohmar 4</h3>
<!-- /wp:heading -->

<!-- wp:paragraph -->
<p>Zunächst gewann die 5. Mannschaft mit 9:7 gegen SF Lohmar 4. Irmuun und Artjom gewannen ihre Partien und waren so die heutigen Matchwinner – für beide war es der erste Sieg.</p>
<!-- /wp:paragraph -->

$T5

<!-- wp:heading {"level":3} -->
<h3 class="wp-block-heading">4. Mannschaft: 8:8 gegen SV Hennef 4</h3>
<!-- /wp:heading -->

<!-- wp:paragraph -->
<p>Danach erreichte die 4. Mannschaft ein 8:8 gegen SV Hennef 4. Martin erzielte hier den späten Ausgleich für seine Mannschaft.</p>
<!-- /wp:paragraph -->

$T4

<!-- wp:heading {"level":3} -->
<h3 class="wp-block-heading">3. Mannschaft: 14:10 gegen Rheinbacher SF 2</h3>
<!-- /wp:heading -->

<!-- wp:paragraph -->
<p>Schließlich gewann auch die 3. Mannschaft, mit 14:10 gegen Rheinbacher SF 2. Siege gab es hier von Qani, Luis und Justin. Gratulation an Luis zu seinem ersten Sieg!</p>
<!-- /wp:paragraph -->

$T3

<!-- wp:paragraph {"className":"scbb-klein"} -->
<p class="scbb-klein">In der Bezirksklasse und der Kreisklasse zählt ein Sieg 3, ein Remis 2 und eine Niederlage 1 Punkt – daraus ergeben sich die Mannschaftsergebnisse.</p>
<!-- /wp:paragraph -->

<!-- wp:gallery {"linkTo":"none","columns":3,"imageCrop":false,"className":"scbb-galerie"} -->
<figure class="wp-block-gallery has-nested-images columns-3 scbb-galerie"><!-- wp:image {"id":$FLUR,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_FLUR" alt="Zwei Spieler an Brett 1 an einem Tisch im Flur vor der Garderobe" class="wp-image-$FLUR"/><figcaption class="wp-element-caption">Auch im Flur wurde gespielt</figcaption></figure>
<!-- /wp:image -->

<!-- wp:image {"id":$IRMUUN,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_IRMUUN" alt="Irmuun im braunen Kapuzenpullover am Brett" class="wp-image-$IRMUUN"/><figcaption class="wp-element-caption">Irmuun (5. Mannschaft, Brett 3)</figcaption></figure>
<!-- /wp:image -->

<!-- wp:image {"id":$KONZ,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_KONZ" alt="Artjom im grauen Pullover stützt das Kinn auf die Hand und schaut aufs Brett" class="wp-image-$KONZ"/><figcaption class="wp-element-caption">Artjom (5. Mannschaft, Brett 4)</figcaption></figure>
<!-- /wp:image --></figure>
<!-- /wp:gallery -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/mannschaften/3-mannschaft/">3. Mannschaft</a> · <a href="/mannschaften/4-mannschaft/">4. Mannschaft</a> · <a href="/mannschaften/5-mannschaft/">5. Mannschaft</a>: Aufstellung, Ergebnisse und Termine</p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_content="$(printf '%s' "$INHALT")" \
  --post_excerpt="Drei Mannschaften, kein freier Platz: Die 5. Mannschaft gewann 9:7 gegen SF Lohmar 4, die 4. spielte 8:8 gegen SV Hennef 4, und die 3. gewann 14:10 gegen Rheinbacher SF 2."

wp option add scbb_migration_023 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID), Bilder $SAAL/$FLUR/$IRMUUN/$KONZ."
