#!/usr/bin/env bash
# Baut den Suchindex der Vereinszeitung neu auf (nach jedem neuen Heft; nur auf einem Mac, wegen der Texterkennung).
# Ablauf neues Heft: PDF als ep-JJJJ-N.pdf nach public/wp-content/uploads/en-passant/ laden, Zeile in
# content/en-passant.html ergänzen, ./deploy.sh, dann dieses Skript.
# Arbeitsordner (PDFs und Texte, ca. 500 MB, nicht im Repo): ~/Library/Caches/scbb-en-passant – nur Neues wird verarbeitet.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .deploy.env ] && source .deploy.env
: "${SCBB_SSH:?SCBB_SSH fehlt – siehe deploy.sh}"
DIR="${EP_DIR:-$HOME/Library/Caches/scbb-en-passant}"
mkdir -p "$DIR/pdf" "$DIR/text"

echo "== Neue PDFs von der Website laden"
BASIS=$(ssh "$SCBB_SSH" 'wp --path="$HOME/public" option get home')
grep -o 'ep-[0-9-]*\.pdf' content/en-passant.html | sort -u | xargs -P 6 -I{} sh -c \
  '[ -s "$1/$3" ] || { curl -sfL --retry 3 -o "$1/$3.part" "$2/$3" && mv "$1/$3.part" "$1/$3"; } || echo "FEHLER: $3" >&2' \
  _ "$DIR/pdf" "$BASIS/wp-content/uploads/en-passant" {}
echo "== Text auslesen (neue Hefte)"
swiftc -O tools/en-passant-text.swift -o "$DIR/ep-text"
find "$DIR/pdf" -name 'ep-*.pdf' -print0 | xargs -0 -P 4 -n 5 "$DIR/ep-text" "$DIR/text"
echo "== Suchtabelle laden"
PRAEFIX=$(ssh "$SCBB_SSH" 'wp --path="$HOME/public" db prefix')
python3 tools/en-passant-index.py "$DIR/text" "$PRAEFIX" > "$DIR/index.sql"
ssh "$SCBB_SSH" 'wp --path="$HOME/public" db query' < "$DIR/index.sql"
ssh "$SCBB_SSH" "wp --path=\"\$HOME/public\" db query 'SELECT COUNT(DISTINCT heft) AS hefte, COUNT(*) AS seiten FROM ${PRAEFIX}scbb_ep_seiten'"
