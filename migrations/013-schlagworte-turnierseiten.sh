#!/usr/bin/env bash
# Migration: Schlagwörter für die Turnierseiten Bayernpokal, Vereinspokal und Schänzchen-Turnier.
# - Vergibt die Schlagwörter aus content/news/schlagworte.json an die dort genannten Beiträge (Slug).
#   Die Turnierseiten zeigen die Headlines per Shortcode [scbb_news schlagwort="…"] (theme/scbb/functions.php).
# - Links auf die alten Seiten scbb.de/turniere/bayernpokal/ und …/vereinspokalturnier/ zeigten bisher auf /turniere/;
#   in Beiträgen, deren inhalt.html jetzt auf die neue Seite zeigt, wird der Link umgebogen.
# Wiederholbar (Schlagwörter werden ergänzt, nicht ersetzt). Ausführen NACH deploy.sh:
#   ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/013-schlagworte-turnierseiten.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
wp() { command wp --path="$WP_PATH" "$@"; }

PHP=$(mktemp --suffix=.php)
trap 'rm -f "$PHP"' EXIT
cat > "$PHP" <<'PHPCODE'
<?php
$basis = getenv( 'HOME' ) . '/scbb-content/news';
$daten = json_decode( file_get_contents( "$basis/schlagworte.json" ), true );
function scbb_beitrag( $slug ) {
	$p = get_posts( array( 'name' => $slug, 'post_type' => 'post', 'post_status' => 'any', 'numberposts' => 1 ) );
	return $p ? $p[0] : null;
}
foreach ( $daten as $tag => $info ) {
	if ( '_' === $tag[0] ) {
		continue;
	}
	if ( ! term_exists( $tag, 'post_tag' ) ) {
		wp_insert_term( $info['name'], 'post_tag', array( 'slug' => $tag ) );
	}
	$n = 0;
	foreach ( $info['beitraege'] as $slug ) {
		$p = scbb_beitrag( $slug );
		if ( ! $p ) {
			WP_CLI::warning( "Beitrag fehlt: $slug" );
			continue;
		}
		wp_set_post_terms( $p->ID, array( $tag ), 'post_tag', true );
		++$n;
	}
	WP_CLI::log( "{$info['name']}: $n Beiträge" );
}
$links = 0;
foreach ( glob( "$basis/archiv/*/inhalt.html" ) as $datei ) {
	$inhalt = file_get_contents( $datei );
	foreach ( array( 'bayernpokal', 'vereinspokalturnier' ) as $ziel ) {
		if ( false === strpos( $inhalt, "href=\"/turniere/$ziel/\"" ) ) {
			continue;
		}
		$meta = json_decode( file_get_contents( dirname( $datei ) . '/meta.json' ), true );
		$p    = scbb_beitrag( $meta['slug'] );
		if ( $p && false !== strpos( $p->post_content, 'href="/turniere/"' ) ) {
			$neu = str_replace( 'href="/turniere/"', "href=\"/turniere/$ziel/\"", $p->post_content );
			wp_update_post( array( 'ID' => $p->ID, 'post_content' => wp_slash( $neu ) ) );
			++$links;
		}
	}
}
WP_CLI::success( "$links Links umgebogen." );
PHPCODE

wp eval-file "$PHP"
wp option update scbb_migration_013 "$(date +%Y-%m-%d)"
