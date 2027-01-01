#!/usr/bin/env bash
# Einmalige Migration (Anmerkungen von Basilius, 01.01.2027):
# - Schlagwort „Regelkunde“ anlegen und der News zur dreifachen Stellungswiederholung geben; die Seite /turniere/regelkunde/
#   listet alle Beiträge mit diesem Schlagwort. Neue Regelkunde-News bekommen es beim Anlegen (--tags_input=Regelkunde).
# - In derselben News ergänzen, dass der Schiedsrichter eine falsche Reklamation ahnden kann. Migration 032 enthält den
#   Satz ebenfalls: Bei einem Neuaufbau ist am Text nichts mehr zu ändern.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/034-regelkunde-schlagwort.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

if wp option get scbb_migration_034 >/dev/null 2>&1; then
  echo "Migration 034 wurde bereits am $(wp option get scbb_migration_034) ausgeführt – nichts zu tun."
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
$id   = $posts[0]->ID;
$text = $posts[0]->post_content;
$alt  = 'Dann ist der Gegner am Zug, und euer Anspruch ist erst einmal weg.';
$neu  = 'Dann ist der Gegner am Zug, euer Anspruch ist erst einmal weg, und der Schiedsrichter kann eine Verwarnung oder Strafe (z. B. eine Zeitgutschrift für den Gegner) aussprechen.';
if ( false === strpos( $text, $neu ) ) {
	if ( 1 !== substr_count( $text, $alt ) ) {
		WP_CLI::error( 'Textstelle nicht eindeutig gefunden.' );
	}
	$ergebnis = wp_update_post( array( 'ID' => $id, 'post_content' => wp_slash( str_replace( $alt, $neu, $text ) ) ), true );
	if ( is_wp_error( $ergebnis ) ) {
		WP_CLI::error( $ergebnis->get_error_message() );
	}
	WP_CLI::log( "Text ergänzt: #$id" );
}
if ( ! term_exists( 'regelkunde', 'post_tag' ) ) {
	wp_insert_term( 'Regelkunde', 'post_tag', array( 'slug' => 'regelkunde' ) );
}
$ergebnis = wp_set_post_terms( $id, array( 'Regelkunde' ), 'post_tag', true );
if ( is_wp_error( $ergebnis ) || ! $ergebnis ) {
	WP_CLI::error( 'Schlagwort nicht gesetzt.' );
}
WP_CLI::log( "Schlagwort gesetzt: #$id" );
PHPCODE

wp eval-file "$PHP"
wp option add scbb_migration_034 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig."
