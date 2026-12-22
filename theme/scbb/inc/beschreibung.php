<?php
/**
 * Seitenbeschreibung (Meta-Description) für Suchmaschinen, ohne SEO-Plugin.
 * Startseite: fester Text (möglichst unter 160 Zeichen). News: der Auszug, falls einer gepflegt ist. Sonst keine.
 */
function scbb_beschreibung() {
	if ( is_front_page() ) {
		return 'Schach in Bonn-Beuel für Jung und Alt: Vereinsabend jeden Dienstag, Jugendtraining, Mannschaften, Blitz- und Schnellschachturniere. Gäste sind willkommen.';
	}
	if ( is_singular( 'post' ) && has_excerpt( get_queried_object_id() ) ) {
		return trim( wp_strip_all_tags( get_post_field( 'post_excerpt', get_queried_object_id() ), true ) );
	}
	return '';
}

add_action(
	'wp_head',
	function () {
		$text = scbb_beschreibung();
		if ( '' !== $text ) {
			printf( '<meta name="description" content="%s">' . "\n", esc_attr( $text ) );
		}
	},
	1
);
