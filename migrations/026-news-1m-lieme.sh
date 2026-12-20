#!/usr/bin/env bash
# Einmalige Migration: Bericht 1. Mannschaft bei SF Lieme (NRW-Liga, 4. Spieltag, 20.12.2026) als News
# in der Kategorie „Mannschaften“. Foto in content/news/2026-12-20-1m-lieme/
# (von deploy.sh nach ~/scbb-content übertragen), zugleich Beitragsbild.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/026-news-1m-lieme.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }
DIR="$HOME/scbb-content/news/2026-12-20-1m-lieme"
SLUG=1-mannschaft-erkaempft-4-4-bei-sf-lieme

if wp option get scbb_migration_026 >/dev/null 2>&1; then
  echo "Migration 026 wurde bereits am $(wp option get scbb_migration_026) ausgeführt – nichts zu tun."
  exit 0
fi
if [ -n "$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)" ]; then
  echo "Beitrag $SLUG existiert schon – nichts zu tun."
  exit 0
fi

KAT_ID=$(wp term list category --slug=mannschaften --field=term_id)
[ -n "$KAT_ID" ] || { echo "Kategorie „Mannschaften“ fehlt (Migration 006)."; exit 1; }
POST_ID=$(wp post create --post_type=post --post_status=publish \
  --post_date="2026-12-20 18:00:00" \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="1. Mannschaft erkämpft sich ein 4:4 bei SF Lieme" --porcelain)

ALT="Blick über die Bretter 1 bis 3 im Spiellokal in Lemgo-Lieme während des Mannschaftskampfs"
FOTO=$(wp media import "$DIR/1m-2026-12-20-lieme.jpg" --post_id="$POST_ID" --featured_image \
  --title="1. Mannschaft bei SF Lieme am 20.12.2026" --alt="$ALT" --porcelain)
U_FOTO=$(wp eval "echo wp_get_attachment_image_url($FOTO, 'large');")

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>Die 1. Mannschaft erkämpft sich ein 4:4 bei SF Lieme in Lemgo. Der Kampf begann denkbar schlecht: Nach schnellen Remis von Carsten und Stefan verloren Basilius und Paul ihre Partien. Dann konnten aber Philipp und Roger mit ihren Siegen die Begegnung kurz vor der ersten Zeitkontrolle ausgleichen. Martin und Oliver sicherten mit ihren Remis gegen starke Gegner den Auswärtspunkt.</p>
<!-- /wp:paragraph -->

<!-- wp:image {"id":$FOTO,"sizeSlug":"large","linkDestination":"none","className":"scbb-foto"} -->
<figure class="wp-block-image size-large scbb-foto"><img src="$U_FOTO" alt="$ALT" class="wp-image-$FOTO"/><figcaption class="wp-element-caption">Auswärtsspiel bei SF Lieme am 20.12.2026</figcaption></figure>
<!-- /wp:image -->

<!-- wp:heading {"level":3} -->
<h3 class="wp-block-heading">Einzelergebnisse</h3>
<!-- /wp:heading -->

<!-- wp:table {"hasFixedLayout":false,"className":"scbb-tabelle"} -->
<figure class="wp-block-table scbb-tabelle"><table><thead><tr><th>Brett</th><th>SC Bonn Beuel 1</th><th>Ergebnis</th><th>SF Lieme 1</th></tr></thead><tbody><tr><td>1</td><td>FM Martin Haag</td><td>½:½</td><td>FM Rene Wittke</td></tr><tr><td>2</td><td>Oliver Albrecht</td><td>½:½</td><td>FM Arnold Essing</td></tr><tr><td>3</td><td>Carsten Schirrmacher</td><td>½:½</td><td>Holger Stork</td></tr><tr><td>4</td><td>Stefan Dzierzenga</td><td>½:½</td><td>Lennart Oelschläger</td></tr><tr><td>5</td><td>Roger Lorenz</td><td>1:0</td><td>Jörg Bundesmann</td></tr><tr><td>6</td><td>Severin Paul Höfer</td><td>0:1</td><td>Lars Langenhop</td></tr><tr><td>7</td><td>Andreas Basilius Gikas</td><td>0:1</td><td>Joachim Stork</td></tr><tr><td>8</td><td>Philipp Boos</td><td>1:0</td><td>Henry Hoffmann</td></tr></tbody><tfoot><tr><td></td><td>Gesamt</td><td>4:4</td><td></td></tr></tfoot></table></figure>
<!-- /wp:table -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/mannschaften/1-mannschaft/">Aufstellung, Ergebnisse und Termine der 1. Mannschaft</a></p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_content="$(printf '%s' "$INHALT")" \
  --post_excerpt="Nach schwachem Start mit zwei Niederlagen glichen Philipp und Roger aus, Martin und Oliver sicherten mit Remis gegen starke Gegner den Auswärtspunkt: 4:4 bei SF Lieme."

wp option add scbb_migration_026 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID), Bild $FOTO."
