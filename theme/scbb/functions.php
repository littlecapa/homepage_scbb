<?php
/**
 * Child-Theme SC Bonn Beuel.
 * Quelle: github.com/littlecapa/homepage_scbb – Änderungen bitte dort, nicht auf dem Server.
 */

/**
 * Zentrale Vereinsdaten. Werden im Kopf, im Vereinsabend-Kasten und im Fußbereich verwendet.
 * Hier ändern, dann ./deploy.sh.
 */
function scbb_daten() {
	return array(
		'name'        => 'Schachclub Bonn/Beuel e.V.',
		'email'       => 'scbonnbeuel@gmail.com',
		'ort_name'    => 'Tenten – Haus der Begegnung',
		'ort_strasse' => 'An der Wolfsburg 1',
		'ort_plz_ort' => '53225 Bonn-Beuel',
		'ort_bus'     => 'Bus 540 und 640, Haltestelle „An der Wolfsburg“',
		'ort_bus_en'  => 'Bus 540 and 640, stop “An der Wolfsburg”',
		'instagram'   => 'https://www.instagram.com/schachclub_bonn_beuel/',
		'insta_name'  => '@schachclub_bonn_beuel',
		'spenden'     => 'https://www.hiermitherz.de/project/unterstuetzung-der-schachjugend-des-sc-bonn-beuel-16c4a0/',
		// REST-API der Turnieranmeldung (Azure-App, Repo az_dj_lc_app, App turnieranmeldung)
		'anmeldung_api' => 'https://littlecapa.com/turnieranmeldung/api/',
	);
}

/**
 * Instagram-Symbol als Inline-SVG (keine externen Dateien, kein Tracking).
 */
function scbb_icon_instagram( $size = 20 ) {
	return sprintf(
		'<svg class="scbb-icon" width="%1$d" height="%1$d" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><rect x="3" y="3" width="18" height="18" rx="5" fill="none" stroke="currentColor" stroke-width="2"/><circle cx="12" cy="12" r="4.2" fill="none" stroke="currentColor" stroke-width="2"/><circle cx="17.4" cy="6.6" r="1.3" fill="currentColor"/></svg>',
		(int) $size
	);
}

/**
 * Herz-Symbol für Spenden-Links.
 */
function scbb_icon_herz( $size = 18 ) {
	return sprintf(
		'<svg class="scbb-icon" width="%1$d" height="%1$d" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M12 21s-7.5-4.6-9.6-9.3C.9 8.3 3 4.5 6.7 4.5c2.1 0 3.6 1.1 4.3 2.6.7-1.5 2.2-2.6 4.3-2.6 3.7 0 5.8 3.8 4.3 7.2C19.5 16.4 12 21 12 21z" fill="currentColor"/></svg>',
		(int) $size
	);
}

/**
 * Brief-Symbol für E-Mail-Links.
 */
function scbb_icon_mail( $size = 18 ) {
	return sprintf(
		'<svg class="scbb-icon" width="%1$d" height="%1$d" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><rect x="3" y="5" width="18" height="14" rx="2" fill="none" stroke="currentColor" stroke-width="2"/><path d="M3.5 6.5 12 13l8.5-6.5" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/></svg>',
		(int) $size
	);
}

// Textsuche in der Vereinszeitung (REST-Route für /ueber/en-passant/)
require_once __DIR__ . '/inc/en-passant-suche.php';
// Kommende Turniere anderer Veranstalter (Shortcode für /turniere/turniere-in-der-region/)
require_once __DIR__ . '/inc/turniere-region.php';
// Seitenbeschreibung für Suchmaschinen (Meta-Description)
require_once __DIR__ . '/inc/beschreibung.php';

// Sitemap ohne Autorenseiten (sonst stehen dort Benutzernamen)
add_filter(
	'wp_sitemaps_add_provider',
	function ( $provider, $name ) {
		return 'users' === $name ? false : $provider;
	},
	10,
	2
);

// Startseite: Vereinsname im Kopf als H1 (sonst fehlt dort die Hauptüberschrift; alle anderen Seiten haben eine eigene)
add_filter(
	'render_block_data',
	function ( $block ) {
		if ( 'core/site-title' === $block['blockName'] && 'scbb-header__title' === ( $block['attrs']['className'] ?? '' ) && is_front_page() ) {
			$block['attrs']['level'] = 1;
		}
		return $block;
	}
);

add_action(
	'wp_enqueue_scripts',
	function () {
		wp_enqueue_style( 'scbb', get_stylesheet_uri(), array(), wp_get_theme()->get( 'Version' ) );
		// Foto-Karussell (Galerie mit Klasse scbb-karussell): Pfeil-Knöpfe nur laden, wo es eines gibt
		if ( is_singular() && false !== strpos( (string) get_post_field( 'post_content', get_queried_object_id() ), 'scbb-karussell' ) ) {
			wp_enqueue_script( 'scbb-karussell', get_theme_file_uri( 'assets/js/karussell.js' ), array(), wp_get_theme()->get( 'Version' ), array( 'strategy' => 'defer' ) );
		}
		// Verdeckte Angaben (Klasse scbb-verdeckt, z. B. Anschrift auf der Kontaktseite): nur dort entschlüsseln
		if ( is_singular() && false !== strpos( (string) get_post_field( 'post_content', get_queried_object_id() ), 'scbb-verdeckt' ) ) {
			wp_enqueue_script( 'scbb-verdeckt', get_theme_file_uri( 'assets/js/verdeckt.js' ), array(), wp_get_theme()->get( 'Version' ), array( 'strategy' => 'defer' ) );
		}
		// Zwei-Klick-Video (Klasse scbb-video, z. B. /uhreneinstellungen/): YouTube erst nach Klick
		if ( is_singular() && false !== strpos( (string) get_post_field( 'post_content', get_queried_object_id() ), 'scbb-video' ) ) {
			wp_enqueue_script( 'scbb-video', get_theme_file_uri( 'assets/js/video.js' ), array(), wp_get_theme()->get( 'Version' ), array( 'strategy' => 'defer' ) );
		}
		// Vereinszeitung (Klasse scbb-ep, /ueber/en-passant/): Auswahl nach Jahr/Ausgabe und Textsuche
		if ( is_singular() && false !== strpos( (string) get_post_field( 'post_content', get_queried_object_id() ), 'class="scbb-ep"' ) ) {
			wp_enqueue_script( 'scbb-en-passant', get_theme_file_uri( 'assets/js/en-passant.js' ), array(), wp_get_theme()->get( 'Version' ), array( 'strategy' => 'defer' ) );
			wp_add_inline_script( 'scbb-en-passant', 'window.scbbEnPassant = ' . wp_json_encode( array( 'api' => rest_url( 'scbb/v1/en-passant' ) ) ) . ';', 'before' );
		}
		// Vereinsgeschichte (Rahmen .scbb-hist, /geschichte/ und /geschichte/schlegel/): Stile, Karte, Partie, Lebenslinie
		if ( is_singular() && false !== strpos( (string) get_post_field( 'post_content', get_queried_object_id() ), 'scbb-hist' ) ) {
			wp_enqueue_style( 'scbb-geschichte', get_theme_file_uri( 'assets/css/geschichte.css' ), array( 'scbb' ), wp_get_theme()->get( 'Version' ) );
			wp_enqueue_script( 'scbb-geschichte', get_theme_file_uri( 'assets/js/geschichte.js' ), array(), wp_get_theme()->get( 'Version' ), array( 'strategy' => 'defer' ) );
		}
		// Turnier-Voranmeldung (Container mit Klasse scbb-anmeldung, z. B. Blitz- und Schnellschachseite)
		if ( is_singular() && false !== strpos( (string) get_post_field( 'post_content', get_queried_object_id() ), 'scbb-anmeldung' ) ) {
			wp_enqueue_script( 'scbb-anmeldung', get_theme_file_uri( 'assets/js/anmeldung.js' ), array(), wp_get_theme()->get( 'Version' ), array( 'strategy' => 'defer' ) );
			wp_add_inline_script( 'scbb-anmeldung', 'window.scbbAnmeldung = ' . wp_json_encode( array( 'api' => scbb_daten()['anmeldung_api'], 'email' => scbb_daten()['email'] ) ) . ';', 'before' );
		}
	}
);

add_action(
	'after_setup_theme',
	function () {
		add_editor_style( 'style.css' );
	}
);

// Suche: neueste Beiträge zuerst (WordPress sortiert sonst nach Relevanz)
add_action(
	'pre_get_posts',
	function ( $query ) {
		if ( ! is_admin() && $query->is_main_query() && $query->is_search() ) {
			$query->set( 'orderby', 'date' );
			$query->set( 'order', 'DESC' );
		}
	}
);

/**
 * Headlines aller Beiträge mit einem Schlagwort, neueste zuerst (Turnierseiten Bayernpokal, Vereinspokal, …).
 * Einbinden in content/*.html: <!-- wp:shortcode -->[scbb_news schlagwort="vereinspokal"]<!-- /wp:shortcode -->
 */
add_shortcode(
	'scbb_news',
	function ( $atts ) {
		$atts  = shortcode_atts( array( 'schlagwort' => '' ), $atts );
		$posts = get_posts(
			array(
				'post_type'   => 'post',
				'numberposts' => -1,
				'tag'         => sanitize_title( $atts['schlagwort'] ),
				'orderby'     => 'date',
				'order'       => 'DESC',
			)
		);
		if ( ! $posts ) {
			return '<p>Noch keine Beiträge.</p>';
		}
		$html = '<ul class="scbb-headlines">';
		foreach ( $posts as $p ) {
			$html .= sprintf(
				'<li><time datetime="%s">%s</time> <a href="%s">%s</a></li>',
				esc_attr( get_the_date( 'c', $p ) ),
				esc_html( get_the_date( 'd.m.Y', $p ) ),
				esc_url( get_permalink( $p ) ),
				esc_html( get_the_title( $p ) )
			);
		}
		return $html . '</ul>';
	}
);
