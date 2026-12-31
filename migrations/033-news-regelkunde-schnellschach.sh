#!/usr/bin/env bash
# Einmalige Migration: News „Regelkunde: Wie reklamiert man eine dreifache Stellungswiederholung richtig?“ ergänzt um das
# Vorgehen im Blitz- und Schnellschach und bei unseren Turnieren (Wunsch Roger, 31.12.2026).
# Migration 032 enthält den ergänzten Text ebenfalls: Bei einem Neuaufbau ist hier nichts mehr zu ändern.
# Ausführen: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/033-news-regelkunde-schnellschach.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

if wp option get scbb_migration_033 >/dev/null 2>&1; then
  echo "Migration 033 wurde bereits am $(wp option get scbb_migration_033) ausgeführt – nichts zu tun."
  exit 0
fi

PHP=$(mktemp --suffix=.php)
trap 'rm -f "$PHP"' EXIT
cat > "$PHP" <<'PHPCODE'
<?php
$posts = get_posts( array( 'name' => 'regelkunde-dreifache-stellungswiederholung', 'post_type' => 'post', 'post_status' => 'publish', 'numberposts' => 1 ) );
if ( ! $posts ) {
	WP_CLI::error( 'Beitrag fehlt.' );
}
$text = $posts[0]->post_content;
if ( false !== strpos( $text, 'Blitz- und Schnellschach' ) ) {
	WP_CLI::log( 'Ergänzung steht schon im Beitrag.' );
	return;
}
$anker = "</ul>\n<!-- /wp:list -->\n";
$neu   = <<<'HTML'

<!-- wp:paragraph -->
<p><strong>Blitz- und Schnellschach:</strong> Hier wird natürlich nicht mitgeschrieben. Haltet im zweiten Fall die Uhr an, holt den Schiedsrichter und nennt ihm den Zug, sobald er am Brett ist. Auch hier gilt: den Zug noch nicht ausführen.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph -->
<p>Ohne Mitschrift ist der Nachweis bei unseren Turnieren möglicherweise etwas schwerer. Daher bleibt der Schiedsrichter oder eine von ihm bestimmte Person am Brett, um den weiteren Partieverlauf zu kontrollieren.</p>
<!-- /wp:paragraph -->

HTML;
if ( 1 !== substr_count( $text, $anker ) ) {
	WP_CLI::error( 'Textstelle nicht eindeutig gefunden.' );
}
$ergebnis = wp_update_post( array( 'ID' => $posts[0]->ID, 'post_content' => wp_slash( str_replace( $anker, $anker . $neu, $text ) ) ), true );
if ( is_wp_error( $ergebnis ) ) {
	WP_CLI::error( $ergebnis->get_error_message() );
}
WP_CLI::log( 'geändert: #' . $posts[0]->ID );
PHPCODE

wp eval-file "$PHP"
wp option add scbb_migration_033 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig."
