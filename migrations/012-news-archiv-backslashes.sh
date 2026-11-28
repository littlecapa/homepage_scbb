#!/usr/bin/env bash
# Migration: Backslashes in importierten Beiträgen wiederherstellen.
# Migration 007 hat den Inhalt bis 28.11.2026 ohne wp_slash() gespeichert; WordPress hat dabei die Backslashes
# entfernt (z. B. " und \n im PGN der Partie-Blöcke -> „Error while analyzing the PGN string“).
# Betroffen: alle Beiträge aus content/news/archiv/, deren inhalt.html einen Backslash enthält.
# Der Inhalt wird neu aus inhalt.html geschrieben; die Bild-Platzhalter {{bild:…}} bekommen der Reihe nach
# die Bild-Adressen, die im gespeicherten Beitrag stehen (Bilder sind nicht betroffen). Wiederholbar.
# Ausführen NACH deploy.sh: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/012-news-archiv-backslashes.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

PHP=$(mktemp --suffix=.php)
trap 'rm -f "$PHP"' EXIT
cat > "$PHP" <<'PHPCODE'
<?php
$basis = getenv( 'HOME' ) . '/scbb-content/news/archiv';
$n     = 0;
foreach ( glob( "$basis/*/inhalt.html" ) as $datei ) {
	$inhalt = file_get_contents( $datei );
	if ( false === strpos( $inhalt, '\\' ) ) {
		continue;
	}
	$meta  = json_decode( file_get_contents( dirname( $datei ) . '/meta.json' ), true );
	$posts = get_posts( array( 'name' => $meta['slug'], 'post_type' => 'post', 'post_status' => 'any', 'numberposts' => 1 ) );
	if ( ! $posts ) {
		continue;
	}
	$p = $posts[0];
	preg_match_all( '/\{\{bild:[^}]+\}\}/', $inhalt, $platz );
	preg_match_all( '/<img src="([^"]+)"/', $p->post_content, $urls );
	if ( count( $platz[0] ) !== count( $urls[1] ) ) {
		WP_CLI::warning( "Bildanzahl passt nicht, übersprungen: {$meta['slug']}" );
		continue;
	}
	foreach ( $platz[0] as $i => $ph ) {
		$inhalt = preg_replace( '/' . preg_quote( $ph, '/' ) . '/', $urls[1][ $i ], $inhalt, 1 );
	}
	if ( $inhalt === $p->post_content ) {
		continue;
	}
	wp_update_post( array( 'ID' => $p->ID, 'post_content' => wp_slash( $inhalt ) ) );
	WP_CLI::log( "repariert: #{$p->ID} {$meta['slug']}" );
	++$n;
}
WP_CLI::success( "$n Beiträge repariert." );
PHPCODE

wp eval-file "$PHP"
wp option update scbb_migration_012 "$(date +%Y-%m-%d)"
