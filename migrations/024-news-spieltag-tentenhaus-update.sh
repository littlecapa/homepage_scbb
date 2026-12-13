#!/usr/bin/env bash
# Einmalige Migration: überarbeitet den Beitrag „Full House im Tentenhaus“ (Migration 023) nach Rogers Wünschen (2026-12-13):
# - Saalfoto ohne Weichzeichnung (Genehmigungen liegen laut Roger vor); neues Bild wird Beitragsbild, das alte
#   weichgezeichnete Bild bleibt ungenutzt in der Mediathek.
# - Namen der Gegner in den Tabellen (stehen öffentlich im Ergebnisportal des SV Mittelrhein).
# - Fotos von Irmuun und Artjom direkt unter dem Bericht der 5. Mannschaft.
# - Bildunterschrift „Auch der letzte Tisch wurde genutzt“ statt „Auch im Flur wurde gespielt“.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/024-news-spieltag-tentenhaus-update.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }
DIR="$HOME/scbb-content/news/2026-12-13-spieltag-tentenhaus"
SLUG=full-house-im-tentenhaus

if wp option get scbb_migration_024 >/dev/null 2>&1; then
  echo "Migration 024 wurde bereits am $(wp option get scbb_migration_024) ausgeführt – nichts zu tun."
  exit 0
fi
POST_ID=$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)
[ -n "$POST_ID" ] || { echo "Beitrag $SLUG fehlt (Migration 023)."; exit 1; }

anhang() { # Anhang des Beitrags nach Titel
  wp post list --post_type=attachment --post_parent="$POST_ID" --title="$1" --field=ID --posts_per_page=1
}
TISCH=$(anhang "Brett 1 im Flur"); [ -n "$TISCH" ] || TISCH=$(anhang "Der letzte Tisch")
IRMUUN=$(anhang "Irmuun"); ARTJOM=$(anhang "Artjom")
[ -n "$TISCH" ] && [ -n "$IRMUUN" ] && [ -n "$ARTJOM" ] || { echo "Bilder des Beitrags nicht gefunden."; exit 1; }
ALT_TISCH="Zwei Spieler an Brett 1 an einem einzelnen Tisch neben der Garderobe"
wp post update "$TISCH" --post_title="Der letzte Tisch" >/dev/null
wp post meta update "$TISCH" _wp_attachment_image_alt "$ALT_TISCH" >/dev/null

ALT_SAAL="Voller Spielsaal im Tentenhaus: zwei lange Tischreihen, an allen Brettern wird gespielt"
SAAL=$(wp media import "$DIR/spieltag-2026-12-13-saal.jpg" --post_id="$POST_ID" --featured_image \
  --title="Spieltag im Tentenhaus am 13.12.2026" --alt="$ALT_SAAL" --porcelain)

url() { wp eval "echo wp_get_attachment_image_url($1, 'large');"; }
U_SAAL=$(url $SAAL); U_TISCH=$(url $TISCH); U_IRMUUN=$(url $IRMUUN); U_ARTJOM=$(url $ARTJOM)

tabelle() { # $1 unsere Mannschaft, $2 Gegner, $3 Zeilen, $4 Gesamt
  printf '%s' "<!-- wp:table {\"hasFixedLayout\":false,\"className\":\"scbb-tabelle\"} -->
<figure class=\"wp-block-table scbb-tabelle\"><table><thead><tr><th>Brett</th><th>$1</th><th>Ergebnis</th><th>$2</th></tr></thead><tbody>$3</tbody><tfoot><tr><td></td><td>Gesamt</td><td>$4</td><td></td></tr></tfoot></table></figure>
<!-- /wp:table -->"
}
z() { printf '<tr><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>' "$1" "$2" "$3" "$4"; }
T5=$(tabelle "SC Bonn Beuel 5" "SF Lohmar 4" "$(z 1 'Noah Yang' 2:2 'Leonas Claßen')$(z 2 'Melih Kalkan' 1:3 'Tino Fuchs')$(z 3 'Irmuun Bat-Otgon' 3:1 'Frederik Klauke')$(z 4 'Artjom Miller' 3:1 'Volodymyr Kolesnykov')" "9:7")
T4=$(tabelle "SC Bonn Beuel 4" "SV Hennef 4" "$(z 1 'Dr. Kurt-Albrecht Köhler' 1:3 'Boris Trendafilov')$(z 2 'Martin Willms' 3:1 'Dimitar Stankulov')$(z 3 'Jan Krause' 3:1 'Nicolai Stankulov')$(z 4 'Salma Timezquid' 1:3 'Konstantin Trendafilov')" "8:8")
T3=$(tabelle "SC Bonn Beuel 3" "Rheinbacher SF 2" "$(z 1 'Hans-Bernd von der Lippe' 2:2 'Achim Müller')$(z 2 'Qani Iljazi' 3:1 'Franz-Josef Grömping')$(z 3 'Dennis den Brok' 1:3 'Karl Pesch')$(z 4 'Luis Saalfeld' 3:1 'Norbert Haak')$(z 5 'Wilfried Wolfgang' 2:2 'Hendrik Smit')$(z 6 'Justin Brands' 3:1 'Jan Philip Zäpernick')" "14:10")

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>Full House im Tentenhaus! Keine Sorge, wir sind nicht zum Poker gewechselt, es wird weiterhin Schach gespielt. Am heutigen Spieltag waren aber drei Mannschaften im Tentenhaus im Einsatz, so dass es keine freien Plätze mehr gab.</p>
<!-- /wp:paragraph -->

<!-- wp:image {"id":$SAAL,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_SAAL" alt="$ALT_SAAL" class="wp-image-$SAAL"/><figcaption class="wp-element-caption">Kein Platz mehr frei: der Spielsaal im Tentenhaus am 13. Dezember</figcaption></figure>
<!-- /wp:image -->

<!-- wp:image {"id":$TISCH,"width":"420px","sizeSlug":"large","linkDestination":"none","align":"center"} -->
<figure class="wp-block-image aligncenter size-large is-resized"><img src="$U_TISCH" alt="$ALT_TISCH" class="wp-image-$TISCH" style="width:420px"/><figcaption class="wp-element-caption">Auch der letzte Tisch wurde genutzt</figcaption></figure>
<!-- /wp:image -->

<!-- wp:heading {"level":3} -->
<h3 class="wp-block-heading">5. Mannschaft: 9:7 gegen SF Lohmar 4</h3>
<!-- /wp:heading -->

<!-- wp:paragraph -->
<p>Zunächst gewann die 5. Mannschaft mit 9:7 gegen SF Lohmar 4. Irmuun und Artjom gewannen ihre Partien und waren so die heutigen Matchwinner – für beide war es der erste Sieg.</p>
<!-- /wp:paragraph -->

$T5

<!-- wp:gallery {"linkTo":"none","columns":2,"imageCrop":false,"className":"scbb-galerie"} -->
<figure class="wp-block-gallery has-nested-images columns-2 scbb-galerie"><!-- wp:image {"id":$IRMUUN,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_IRMUUN" alt="Irmuun im braunen Kapuzenpullover am Brett" class="wp-image-$IRMUUN"/><figcaption class="wp-element-caption">Irmuun (Brett 3)</figcaption></figure>
<!-- /wp:image -->

<!-- wp:image {"id":$ARTJOM,"sizeSlug":"large","linkDestination":"none"} -->
<figure class="wp-block-image size-large"><img src="$U_ARTJOM" alt="Artjom im grauen Pullover stützt das Kinn auf die Hand und schaut aufs Brett" class="wp-image-$ARTJOM"/><figcaption class="wp-element-caption">Artjom (Brett 4)</figcaption></figure>
<!-- /wp:image --></figure>
<!-- /wp:gallery -->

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

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/mannschaften/3-mannschaft/">3. Mannschaft</a> · <a href="/mannschaften/4-mannschaft/">4. Mannschaft</a> · <a href="/mannschaften/5-mannschaft/">5. Mannschaft</a>: Aufstellung, Ergebnisse und Termine</p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_content="$(printf '%s' "$INHALT")"

wp option add scbb_migration_024 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig: Beitrag $POST_ID überarbeitet, neues Saalfoto $SAAL, Bilder $TISCH/$IRMUUN/$ARTJOM."
