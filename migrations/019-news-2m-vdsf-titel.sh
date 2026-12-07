#!/usr/bin/env bash
# Einmalige Migration: News der 2. Mannschaft vom 06.12.2026 (Migration 018) – „hoch“ durch das Ergebnis ersetzen:
# Titel „2. Mannschaft gewinnt 21:11 (6,5:1,5) gegen VdSF Bonn 2“, Slug angepasst (WordPress leitet den alten Slug
# über _wp_old_slug weiter), Text und Auszug „deutlich mit 21:11“ → „mit 21:11 (6,5:1,5)“. Wunsch Roger.
# Ausführen: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/019-news-2m-vdsf-titel.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

if wp option get scbb_migration_019 >/dev/null 2>&1; then
  echo "Migration 019 wurde bereits am $(wp option get scbb_migration_019) ausgeführt – nichts zu tun."
  exit 0
fi
ID=$(wp post list --post_type=post --name=2-mannschaft-gewinnt-hoch-gegen-vdsf-bonn-2 --post_status=any --format=ids)
if [ -z "$ID" ]; then
  echo "Beitrag mit altem Slug nicht gefunden (neu angelegt per 018?) – nichts zu tun."
else
  SCBB_ID="$ID" wp eval '
    $id = (int) getenv( "SCBB_ID" );
    $p  = get_post( $id );
    $c  = str_replace( "VdSF Bonn 2, deutlich mit 21:11 besiegt", "VdSF Bonn 2, mit 21:11 (6,5:1,5) besiegt", $p->post_content );
    $e  = str_replace( "deutlich mit 21:11", "mit 21:11 (6,5:1,5)", $p->post_excerpt );
    $r  = wp_update_post( wp_slash( array(
      "ID"           => $id,
      "post_title"   => "2. Mannschaft gewinnt 21:11 (6,5:1,5) gegen VdSF Bonn 2",
      "post_name"    => "2-mannschaft-gewinnt-21-11-gegen-vdsf-bonn-2",
      "post_content" => $c,
      "post_excerpt" => $e,
    ) ), true );
    echo is_wp_error( $r ) ? "Fehler: " . $r->get_error_message() : "Beitrag $id aktualisiert.";
  '
  echo
fi
wp option add scbb_migration_019 "$(date +%Y-%m-%d)" --autoload=no
