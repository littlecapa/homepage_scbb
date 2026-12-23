#!/usr/bin/env bash
# Einmalige Migration: News „Internationales Schachfestival Monheim am Rhein 2027“ vom 22.12. auf den 13.12.2026, 10:00 Uhr
# zurückdatiert, damit sie nicht mehr unter den drei neuesten News auf der Startseite steht (Wunsch Roger, 23.12.2026).
# Inhalt und Adresse bleiben unverändert.
# Ausführen: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/029-news-monheim-datum.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }
SLUG=internationales-schachfestival-monheim-2027

if wp option get scbb_migration_029 >/dev/null 2>&1; then
  echo "Migration 029 wurde bereits am $(wp option get scbb_migration_029) ausgeführt – nichts zu tun."
  exit 0
fi
POST_ID=$(wp post list --post_type=post --name=$SLUG --post_status=publish --format=ids)
[ -n "$POST_ID" ] || { echo "Beitrag $SLUG fehlt."; exit 1; }

# Ortszeit und GMT gemeinsam setzen, sonst behält WordPress die alte GMT-Zeit
wp post update "$POST_ID" --post_date="2026-12-13 10:00:00" --post_date_gmt="2026-12-13 09:00:00"

wp option add scbb_migration_029 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig: Beitrag $POST_ID, Datum $(wp post get "$POST_ID" --field=post_date)."
