#!/usr/bin/env bash
# Einmalige Migration: In vier alten News (2016 bis 2022) die früheren Mailadressen durch die Vereinsadresse ersetzen
# (Wunsch Roger, 28.12.2026). Neuer Text wie in content/news/archiv/<datum>-<slug>/inhalt.html; sonst bleibt alles unverändert.
# Ausführen: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/031-news-mailadressen.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

if wp option get scbb_migration_031 >/dev/null 2>&1; then
  echo "Migration 031 wurde bereits am $(wp option get scbb_migration_031) ausgeführt – nichts zu tun."
  exit 0
fi

PHP=$(mktemp --suffix=.php)
trap 'rm -f "$PHP"' EXIT
cat > "$PHP" <<'PHPCODE'
<?php
$v    = 'scbonnbeuel@gmail.com';
$mail = '[\w.+-]+@[\w-]+\.[a-z]+';
$neu  = array(
	'1201-2'                                       => array( '~<a href="https://3c\.gmx\.net/[^"]*"[^>]*>' . $mail . '</a>~', '<a href="mailto:' . $v . '">' . $v . '</a>' ),
	'mitstreiter-fuer-schach-ki-projekt-gesucht'   => array( "~$mail~", $v ),
	'spielbetrieb-im-februar'                      => array( "~\($mail bzw\. $mail\)~", "($v)" ),
	'ankuendigung-schnellturnier-am-15-03-22'      => array( "~$mail~", $v ),
);
$fertig = array();
foreach ( $neu as $slug => $regel ) {
	$posts = get_posts( array( 'name' => $slug, 'post_type' => 'post', 'post_status' => 'publish', 'numberposts' => 1 ) );
	if ( ! $posts ) {
		WP_CLI::error( "Beitrag fehlt: $slug" );
	}
	$text = preg_replace( $regel[0], $regel[1], $posts[0]->post_content, -1, $anzahl );
	if ( 1 !== $anzahl ) {
		WP_CLI::error( "Erwartet 1 Treffer, gefunden $anzahl: $slug" );
	}
	$fertig[ $posts[0]->ID ] = $text;
}
// Erst schreiben, wenn alle vier Beiträge passen.
foreach ( $fertig as $id => $text ) {
	$ergebnis = wp_update_post( array( 'ID' => $id, 'post_content' => wp_slash( $text ) ), true );
	if ( is_wp_error( $ergebnis ) ) {
		WP_CLI::error( "Beitrag $id: " . $ergebnis->get_error_message() );
	}
	WP_CLI::log( "geändert: #$id" );
}
PHPCODE

wp eval-file "$PHP"
wp option add scbb_migration_031 "$(date +%Y-%m-%d)" --autoload=no
echo "Fertig."
