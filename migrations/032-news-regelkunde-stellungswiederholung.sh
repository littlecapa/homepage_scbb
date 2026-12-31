#!/usr/bin/env bash
# Einmalige Migration: News „Regelkunde: Wie reklamiert man eine dreifache Stellungswiederholung richtig?“ (Kategorie „Allgemein“)
# mit Link auf den Artikel bei ChessBase. Einleitung von Roger (31.12.2026); die Regeln sind in eigenen Worten
# zusammengefasst, nicht aus dem Artikel übernommen (keine fremden Texte, siehe CLAUDE.md). Kein Foto.
# Ohne --post_date: Es gilt der Zeitpunkt der Ausführung.
# Ausführen: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/032-news-regelkunde-stellungswiederholung.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

SLUG=regelkunde-dreifache-stellungswiederholung

if wp option get scbb_migration_032 >/dev/null 2>&1; then
  echo "Migration 032 wurde bereits am $(wp option get scbb_migration_032) ausgeführt – nichts zu tun."
  exit 0
fi
if [ -n "$(wp post list --post_type=post --name=$SLUG --post_status=any --format=ids)" ]; then
  echo "Beitrag $SLUG existiert schon – nichts zu tun."
  exit 0
fi

KAT_ID=$(wp term list category --slug=allgemein --field=term_id)
[ -n "$KAT_ID" ] || { echo "Kategorie „Allgemein“ fehlt."; exit 1; }

INHALT=$(cat <<'HTML'
<!-- wp:paragraph -->
<p>Auch Topspieler sind hier anscheinend nicht immer regelfest. Sowohl bei der klassischen WM in Genf als auch bei der Blitz-WM in Istanbul gab es dazu Kontroversen.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph -->
<p>Für ChessBase war das der Anlass, das Thema noch einmal genauer zu betrachten: <a href="https://de.chessbase.com/post/regelkunde-schachregeln-verstehen-richtig-anwenden-und-typische-fehler-vermeiden-folge-1">Regelkunde, Folge 1</a>.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph -->
<p>Für alle, die nicht den ganzen Artikel lesen wollen, hier die Zusammenfassung. Remis reklamieren könnt ihr nur, wenn ihr selbst am Zug seid. Dann gibt es zwei Fälle:</p>
<!-- /wp:paragraph -->

<!-- wp:list -->
<ul class="wp-block-list"><!-- wp:list-item -->
<li><strong>Die Stellung steht schon zum dritten Mal auf dem Brett</strong> (Artikel 9.2.2 der FIDE-Regeln): Zieht nicht mehr, sondern haltet die Uhr an und reklamiert beim Schiedsrichter Remis.</li>
<!-- /wp:list-item -->

<!-- wp:list-item -->
<li><strong>Euer nächster Zug führt die Stellung zum dritten Mal herbei</strong> (Artikel 9.2.1): Schreibt den Zug auf, aber führt ihn nicht aus. Haltet die Uhr an, nennt dem Schiedsrichter den Zug und reklamiert Remis.</li>
<!-- /wp:list-item --></ul>
<!-- /wp:list -->

<!-- wp:paragraph -->
<p>Der typische Fehler: erst ziehen, dann reklamieren. Dann ist der Gegner am Zug, und euer Anspruch ist erst einmal weg.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph -->
<p>Auf die Zugfolge kommt es übrigens nicht an. Es zählt nur, dass dreimal dieselbe Stellung entsteht: gleiche Figuren auf gleichen Feldern, derselbe Spieler am Zug und dieselben Zugmöglichkeiten, auch bei Rochade und En passant.</p>
<!-- /wp:paragraph -->
HTML
)
POST_ID=$(wp post create --post_type=post --post_status=publish \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="Regelkunde: Wie reklamiert man eine dreifache Stellungswiederholung richtig?" \
  --post_content="$INHALT" \
  --post_excerpt="Auch Topspieler sind hier anscheinend nicht immer regelfest. Das Wichtigste: reklamieren, bevor ihr zieht." --porcelain)

wp option add scbb_migration_032 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID)."
