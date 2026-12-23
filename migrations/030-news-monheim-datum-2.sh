#!/usr/bin/env bash
# Einmalige Migration: News „Internationales Schachfestival Monheim am Rhein 2027“ vom 13.12. auf den 11.12.2026, 10:00 Uhr
# zurückdatiert, damit sie in der News-Liste weiter nach unten rückt (Wunsch Roger, 23.12.2026; vorher Migration 029).
# Inhalt und Adresse bleiben unverändert.
# Ausführen: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/030-news-monheim-datum-2.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }
SLUG=internationales-schachfestival-monheim-2027

if wp option get scbb_migration_030 >/dev/null 2>&1; then
  echo "Migration 030 wurde bereits am $(wp option get scbb_migration_030) ausgeführt – nichts zu tun."
  exit 0
fi
POST_ID=$(wp post list --post_type=post --name=$SLUG --post_status=publish --format=ids)
[ -n "$POST_ID" ] || { echo "Beitrag $SLUG fehlt."; exit 1; }

# Ortszeit und GMT gemeinsam setzen, sonst behält WordPress die alte GMT-Zeit
wp post update "$POST_ID" --post_date="2026-12-11 10:00:00" --post_date_gmt="2026-12-11 09:00:00"

wp option add scbb_migration_030 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig: Beitrag $POST_ID, Datum $(wp post get "$POST_ID" --field=post_date)."
