#!/usr/bin/env bash
# Einmalige Migration: Bericht 2. Mannschaft gegen VdSF Bonn 2 (Bezirksliga, 4. Spieltag, 06.12.2026) als News
# in der Kategorie „Mannschaften“. Foto (Kennzeichen im Hintergrund unkenntlich gemacht) in
# content/news/2026-12-06-2m-vdsf/ (von deploy.sh nach ~/scbb-content übertragen), zugleich Beitragsbild.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/018-news-2m-vdsf.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }
DIR="$HOME/scbb-content/news/2026-12-06-2m-vdsf"
SLUG=2-mannschaft-gewinnt-21-11-gegen-vdsf-bonn-2

if wp option get scbb_migration_018 >/dev/null 2>&1; then
  echo "Migration 018 wurde bereits am $(wp option get scbb_migration_018) ausgeführt – nichts zu tun."
  exit 0
fi
if [ -n "$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)" ]; then
  echo "Beitrag $SLUG existiert schon – nichts zu tun."
  exit 0
fi

KAT_ID=$(wp term list category --slug=mannschaften --field=term_id)
[ -n "$KAT_ID" ] || { echo "Kategorie „Mannschaften“ fehlt (Migration 006)."; exit 1; }
POST_ID=$(wp post create --post_type=post --post_status=publish \
  --post_date="2026-12-06 17:00:00" \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="2. Mannschaft gewinnt 21:11 (6,5:1,5) gegen VdSF Bonn 2" --porcelain)

ALT="Vier Spieler der 2. Mannschaft in blauen Vereinshoodies vor dem Spiellokal"
FOTO=$(wp media import "$DIR/2m-2026-12-06-vdsf.jpg" --post_id="$POST_ID" --featured_image \
  --title="2. Mannschaft am 06.12.2026" --alt="$ALT" --porcelain)
U_FOTO=$(wp eval "echo wp_get_attachment_image_url($FOTO, 'large');")

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>Am 4. Spieltag der Bezirksliga hat die 2. Mannschaft die zweite Mannschaft der Stadtverwaltung, VdSF Bonn 2, mit 21:11 (6,5:1,5) besiegt. Sechs Siege, ein Remis und nur eine Niederlage – an sieben von acht Brettern blieben wir ungeschlagen.</p>
<!-- /wp:paragraph -->

<!-- wp:image {"id":$FOTO,"sizeSlug":"large","linkDestination":"none","className":"scbb-foto"} -->
<figure class="wp-block-image size-large scbb-foto"><img src="$U_FOTO" alt="$ALT" class="wp-image-$FOTO"/><figcaption class="wp-element-caption">Gut gekleidete Spieler der 2. Mannschaft</figcaption></figure>
<!-- /wp:image -->

<!-- wp:heading {"level":3} -->
<h3 class="wp-block-heading">Einzelergebnisse</h3>
<!-- /wp:heading -->

<!-- wp:table {"hasFixedLayout":false,"className":"scbb-tabelle"} -->
<figure class="wp-block-table scbb-tabelle"><table><thead><tr><th>Brett</th><th>SC Bonn Beuel 2</th><th>Ergebnis</th><th>VdSF Bonn 2</th></tr></thead><tbody><tr><td>1</td><td>Roger Lorenz</td><td>1:0</td><td>Meikel Weber</td></tr><tr><td>2</td><td>Severin Paul Höfer</td><td>0:1</td><td>Klaus Daniels</td></tr><tr><td>3</td><td>Arnd Rosskothen</td><td>1:0</td><td>Arndt von Itter</td></tr><tr><td>4</td><td>Carsten Wöltge</td><td>1:0</td><td>Jochen Grooß</td></tr><tr><td>5</td><td>Daniel Evtuschenko</td><td>½:½</td><td>Nils Wauben</td></tr><tr><td>6</td><td>Matthias Koch</td><td>1:0</td><td>Jonathan Heinz</td></tr><tr><td>7</td><td>Claus Stockhardt</td><td>1:0</td><td>Hans-Jürgen Karwatzki</td></tr><tr><td>8</td><td>Konrad Siehoff</td><td>1:0</td><td>Pascal Jaeger</td></tr></tbody><tfoot><tr><td></td><td>Gesamt</td><td>6,5:1,5</td><td></td></tr></tfoot></table></figure>
<!-- /wp:table -->

<!-- wp:paragraph {"className":"scbb-klein"} -->
<p class="scbb-klein">In der Bezirksliga zählt ein Sieg 3, ein Remis 2 und eine Niederlage 1 Punkt – daraus ergibt sich das Mannschaftsergebnis 21:11.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/mannschaften/2-mannschaft/">Aufstellung, Ergebnisse und Termine der 2. Mannschaft</a></p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_content="$(printf '%s' "$INHALT")" \
  --post_excerpt="Die 2. Mannschaft besiegte am 4. Spieltag der Bezirksliga VdSF Bonn 2 mit 21:11 (6,5:1,5) – sechs Siege, ein Remis, eine Niederlage."

wp option add scbb_migration_018 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID), Bild $FOTO."
