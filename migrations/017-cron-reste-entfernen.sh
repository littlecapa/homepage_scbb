#!/usr/bin/env bash
# Einmalige Migration: verwaiste WP-Cron-Einträge der beim Onboarding installierten und von setup.sh
# entfernten Plugins (Charitable, Imagify, RankingCoach, Extendify) löschen. Die Plugins sind weg,
# ihre geplanten Ereignisse liefen aber weiter ins Leere (harmlos, nur Ballast in der Option „cron“).
# Gelöscht wird nur, wenn das zugehörige Plugin nicht installiert ist; Kern- und Statify-Ereignisse bleiben.
# Ausführen: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/017-cron-reste-entfernen.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

if wp option get scbb_migration_017 >/dev/null 2>&1; then
  echo "Migration 017 wurde bereits am $(wp option get scbb_migration_017) ausgeführt – nichts zu tun."
  exit 0
fi

# Präfix der Cron-Hooks → Plugin-Slug
declare -A PLUGIN=(
  [charitable_]=charitable
  [imagify_]=imagify
  [rankingcoach_]=beyondseo
  [extendify_]=extendify
)

GELOESCHT=0
for praefix in "${!PLUGIN[@]}"; do
  slug=${PLUGIN[$praefix]}
  if wp plugin is-installed "$slug" 2>/dev/null; then
    echo "Plugin $slug ist installiert – Ereignisse $praefix* bleiben."
    continue
  fi
  for hook in $(wp cron event list --field=hook | grep "^$praefix" | sort -u); do
    wp cron event delete "$hook"
    GELOESCHT=$((GELOESCHT + 1))
  done
done

echo "Gelöschte Hooks: $GELOESCHT"
wp option add scbb_migration_017 "$(date +%Y-%m-%d)" --autoload=no
