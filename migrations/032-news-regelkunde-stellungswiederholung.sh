#!/usr/bin/env bash
# Einmalige Migration: News „Regelkunde: Wie reklamiert man eine dreifache Stellungswiederholung richtig?“ (Kategorie „Allgemein“)
# mit Link auf den Artikel bei ChessBase. Einleitung von Roger (31.12.2026); die Regeln sind in eigenen Worten
# zusammengefasst, nicht aus dem Artikel übernommen (keine fremden Texte, siehe CLAUDE.md).
# Bild (von Roger, mit Microsoft Copilot erzeugt) in content/news/2026-12-31-regelkunde/
# (von deploy.sh nach ~/scbb-content übertragen), zugleich Beitragsbild.
# Ohne --post_date: Es gilt der Zeitpunkt der Ausführung.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/032-news-regelkunde-stellungswiederholung.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

BILD="$HOME/scbb-content/news/2026-12-31-regelkunde/gelbe-karte.jpg"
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
[ -f "$BILD" ] || { echo "Bild fehlt: $BILD"; exit 1; }
ALT='Ein Fußballschiedsrichter mit Pfeife im Mund zeigt einem Schachspieler am Brett die gelbe Karte, der Spieler hebt ratlos die Hände'

POST_ID=$(wp post create --post_type=post --post_status=draft \
  --post_name=$SLUG \
  --post_category="$KAT_ID" \
  --post_title="Regelkunde: Wie reklamiert man eine dreifache Stellungswiederholung richtig?" --porcelain)

BILD_ID=$(wp media import "$BILD" --post_id="$POST_ID" --featured_image \
  --title="Gelbe Karte am Schachbrett" --alt="$ALT" --caption="Bild: mit KI erstellt (Microsoft Copilot)" --porcelain)
URL=$(wp eval "echo wp_get_attachment_image_url($BILD_ID, 'large');")

INHALT=$(cat <<HTML
<!-- wp:paragraph -->
<p>Auch Topspieler sind hier anscheinend nicht immer regelfest. Sowohl bei der klassischen WM in Genf als auch bei der Blitz-WM in Istanbul gab es dazu Kontroversen.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph -->
<p>Für ChessBase war das der Anlass, das Thema noch einmal genauer zu betrachten: <a href="https://de.chessbase.com/post/regelkunde-schachregeln-verstehen-richtig-anwenden-und-typische-fehler-vermeiden-folge-1">Regelkunde, Folge 1</a>.</p>
<!-- /wp:paragraph -->

<!-- wp:image {"id":$BILD_ID,"sizeSlug":"large","linkDestination":"none","className":"scbb-foto"} -->
<figure class="wp-block-image size-large scbb-foto"><img src="$URL" alt="$ALT" class="wp-image-$BILD_ID"/><figcaption class="wp-element-caption">Bild: mit KI erstellt (Microsoft Copilot)</figcaption></figure>
<!-- /wp:image -->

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
<p><strong>Blitz- und Schnellschach:</strong> Hier wird natürlich nicht mitgeschrieben. Haltet im zweiten Fall die Uhr an, holt den Schiedsrichter und nennt ihm den Zug, sobald er am Brett ist. Auch hier gilt: den Zug noch nicht ausführen.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph -->
<p>Ohne Mitschrift ist der Nachweis bei unseren Turnieren möglicherweise etwas schwerer. Daher bleibt der Schiedsrichter oder eine von ihm bestimmte Person am Brett, um den weiteren Partieverlauf zu kontrollieren.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph -->
<p>Der typische Fehler: erst ziehen, dann reklamieren. Dann ist der Gegner am Zug, euer Anspruch ist erst einmal weg, und der Schiedsrichter kann eine Verwarnung oder Strafe (z. B. eine Zeitgutschrift für den Gegner) aussprechen.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph -->
<p>Auf die Zugfolge kommt es übrigens nicht an. Es zählt nur, dass dreimal dieselbe Stellung entsteht: gleiche Figuren auf gleichen Feldern, derselbe Spieler am Zug und dieselben Zugmöglichkeiten, auch bei Rochade und En passant.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/turniere/regelkunde/">Mehr zur Regelkunde</a></p>
<!-- /wp:paragraph -->
HTML
)
wp post update "$POST_ID" --post_status=publish --post_content="$(printf '%s' "$INHALT")" \
  --post_excerpt="Auch Topspieler sind hier anscheinend nicht immer regelfest. Das Wichtigste: reklamieren, bevor ihr zieht."

wp option add scbb_migration_032 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig: Beitrag $POST_ID (Kategorie $KAT_ID), Bild $BILD_ID."
