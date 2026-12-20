#!/usr/bin/env bash
# Einmalige Migration: News der 1. Mannschaft vom 20.12.2026 (Migration 026) – Tabelle der Einzelergebnisse
# mit der Heimmannschaft SF Lieme zuerst (Spalten und Ergebnisse aus Lieme-Sicht). Wunsch Roger.
# Ausführen: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/027-news-1m-lieme-heim-zuerst.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

if wp option get scbb_migration_027 >/dev/null 2>&1; then
  echo "Migration 027 wurde bereits am $(wp option get scbb_migration_027) ausgeführt – nichts zu tun."
  exit 0
fi
ID=$(wp post list --post_type=post --name=1-mannschaft-erkaempft-4-4-bei-sf-lieme --post_status=any --format=ids)
[ -n "$ID" ] || { echo "Beitrag nicht gefunden (Migration 026 fehlt?)."; exit 1; }

ALT=$(cat <<'HTML'
<figure class="wp-block-table scbb-tabelle"><table><thead><tr><th>Brett</th><th>SC Bonn Beuel 1</th><th>Ergebnis</th><th>SF Lieme 1</th></tr></thead><tbody><tr><td>1</td><td>FM Martin Haag</td><td>½:½</td><td>FM Rene Wittke</td></tr><tr><td>2</td><td>Oliver Albrecht</td><td>½:½</td><td>FM Arnold Essing</td></tr><tr><td>3</td><td>Carsten Schirrmacher</td><td>½:½</td><td>Holger Stork</td></tr><tr><td>4</td><td>Stefan Dzierzenga</td><td>½:½</td><td>Lennart Oelschläger</td></tr><tr><td>5</td><td>Roger Lorenz</td><td>1:0</td><td>Jörg Bundesmann</td></tr><tr><td>6</td><td>Severin Paul Höfer</td><td>0:1</td><td>Lars Langenhop</td></tr><tr><td>7</td><td>Andreas Basilius Gikas</td><td>0:1</td><td>Joachim Stork</td></tr><tr><td>8</td><td>Philipp Boos</td><td>1:0</td><td>Henry Hoffmann</td></tr></tbody><tfoot><tr><td></td><td>Gesamt</td><td>4:4</td><td></td></tr></tfoot></table></figure>
HTML
)
NEU=$(cat <<'HTML'
<figure class="wp-block-table scbb-tabelle"><table><thead><tr><th>Brett</th><th>SF Lieme 1</th><th>Ergebnis</th><th>SC Bonn Beuel 1</th></tr></thead><tbody><tr><td>1</td><td>FM Rene Wittke</td><td>½:½</td><td>FM Martin Haag</td></tr><tr><td>2</td><td>FM Arnold Essing</td><td>½:½</td><td>Oliver Albrecht</td></tr><tr><td>3</td><td>Holger Stork</td><td>½:½</td><td>Carsten Schirrmacher</td></tr><tr><td>4</td><td>Lennart Oelschläger</td><td>½:½</td><td>Stefan Dzierzenga</td></tr><tr><td>5</td><td>Jörg Bundesmann</td><td>0:1</td><td>Roger Lorenz</td></tr><tr><td>6</td><td>Lars Langenhop</td><td>1:0</td><td>Severin Paul Höfer</td></tr><tr><td>7</td><td>Joachim Stork</td><td>1:0</td><td>Andreas Basilius Gikas</td></tr><tr><td>8</td><td>Henry Hoffmann</td><td>0:1</td><td>Philipp Boos</td></tr></tbody><tfoot><tr><td></td><td>Gesamt</td><td>4:4</td><td></td></tr></tfoot></table></figure>
HTML
)
SCBB_ID="$ID" SCBB_ALT="$ALT" SCBB_NEU="$NEU" wp eval '
  $id = (int) getenv( "SCBB_ID" );
  $p  = get_post( $id );
  $alt = getenv( "SCBB_ALT" );
  if ( false === strpos( $p->post_content, $alt ) ) { echo "Alte Tabelle nicht gefunden – nichts geändert."; return; }
  $r = wp_update_post( wp_slash( array( "ID" => $id, "post_content" => str_replace( $alt, getenv( "SCBB_NEU" ), $p->post_content ) ) ), true );
  echo is_wp_error( $r ) ? "Fehler: " . $r->get_error_message() : "Beitrag $id aktualisiert.";
'
echo
wp option add scbb_migration_027 "$(date +%Y-%m-%d)" --autoload=no
