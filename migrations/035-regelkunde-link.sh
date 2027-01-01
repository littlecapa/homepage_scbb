#!/usr/bin/env bash
# Einmalige Migration: News zur dreifachen Stellungswiederholung am Ende um einen Link auf /turniere/regelkunde/ ergänzt
# (Wunsch Roger, 01.01.2027). Migration 032 enthält den Link ebenfalls: Bei einem Neuaufbau ist hier nichts mehr zu ändern.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/035-regelkunde-link.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

if wp option get scbb_migration_035 >/dev/null 2>&1; then
  echo "Migration 035 wurde bereits am $(wp option get scbb_migration_035) ausgeführt – nichts zu tun."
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
if ( false !== strpos( $text, 'href="/turniere/regelkunde/"' ) ) {
	WP_CLI::log( 'Link steht schon im Beitrag.' );
	return;
}
$neu = <<<'HTML'
<!-- wp:paragraph {"className":"scbb-pfeil"} -->
<p class="scbb-pfeil"><a href="/turniere/regelkunde/">Mehr zur Regelkunde</a></p>
<!-- /wp:paragraph -->
HTML;
$ergebnis = wp_update_post( array( 'ID' => $posts[0]->ID, 'post_content' => wp_slash( rtrim( $text ) . "\n\n" . $neu ) ), true );
if ( is_wp_error( $ergebnis ) ) {
	WP_CLI::error( $ergebnis->get_error_message() );
}
WP_CLI::log( 'Link ergänzt: #' . $posts[0]->ID );
PHPCODE

wp eval-file "$PHP"
wp option add scbb_migration_035 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig."
