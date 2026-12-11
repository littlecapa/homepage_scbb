<?php
/**
 * Volltextsuche in der Vereinszeitung „En passant“ (Seite /ueber/en-passant/).
 * Die Texte stehen seitenweise in der Tabelle <präfix>scbb_ep_seiten, erzeugt mit tools/en-passant-index.sh.
 * POST /wp-json/scbb/v1/en-passant  { "suche": "Wilkes Simultan" }  ("…" = genaue Wortfolge)
 * POST statt GET: Suchbegriffe (oft Namen) landen so weder im Seiten-Cache noch in den Server-Protokollen.
 */

defined( 'ABSPATH' ) || exit;

const SCBB_EP_MAX_SEITEN = 150;

add_action(
	'rest_api_init',
	function () {
		register_rest_route(
			'scbb/v1',
			'/en-passant',
			array(
				'methods'             => 'POST',
				'callback'            => 'scbb_ep_suche',
				'permission_callback' => '__return_true', // öffentlich, nur lesend
				'args'                => array(
					'suche' => array(
						'type'      => 'string',
						'required'  => true,
						'maxLength' => 100,
					),
				),
			)
		);
	}
);

/** Zerlegt die Eingabe in höchstens sechs Suchbegriffe; Text in Anführungszeichen bleibt zusammen. */
function scbb_ep_begriffe( $suche ) {
	$suche = str_replace( array( '„', '“', '”', '«', '»' ), '"', $suche );
	preg_match_all( '/"([^"]+)"|([^\s"]+)/u', $suche, $treffer, PREG_SET_ORDER );
	$begriffe = array();
	foreach ( $treffer as $t ) {
		$wort = trim( preg_replace( '/\s+/u', ' ', '' !== $t[1] ? $t[1] : $t[2] ), " ,;:!?()" );
		if ( mb_strlen( $wort ) >= 2 ) {
			$begriffe[] = $wort;
		}
	}
	return array_slice( array_unique( $begriffe ), 0, 6 );
}

/** Regulärer Ausdruck zum Markieren, der wie die Datenbank ä = a und ß = ss behandelt. */
function scbb_ep_muster( $wort ) {
	$wort    = str_replace( 'ß', 'ss', mb_strtolower( $wort ) );
	$wort    = strtr( $wort, array( 'ä' => 'a', 'ö' => 'o', 'ü' => 'u', 'é' => 'e', 'è' => 'e' ) );
	$klassen = array( 'a' => '[aäàáâ]', 'o' => '[oöòóô]', 'u' => '[uüùúû]', 'e' => '[eéèêë]' );
	$muster  = '';
	$n       = mb_strlen( $wort );
	for ( $i = 0; $i < $n; $i++ ) {
		$z = mb_substr( $wort, $i, 1 );
		if ( 's' === $z && 's' === mb_substr( $wort, $i + 1, 1 ) ) {
			$muster .= '(?:ss|ß)';
			$i++;
		} else {
			$muster .= isset( $klassen[ $z ] ) ? $klassen[ $z ] : preg_quote( $z, '/' );
		}
	}
	return $muster;
}

/** Textausschnitt um den ersten Treffer als Liste von [ Text, ist Treffer ]. */
function scbb_ep_ausschnitt( $text, $begriffe ) {
	$muster = '/(' . implode( '|', array_map( 'scbb_ep_muster', $begriffe ) ) . ')/iu';
	$pos    = 0;
	if ( preg_match( $muster, $text, $m, PREG_OFFSET_CAPTURE ) ) {
		$pos = mb_strlen( substr( $text, 0, $m[0][1] ) );
	}
	$von   = max( 0, $pos - 80 );
	$stueck = mb_substr( $text, $von, 240 );
	if ( $von > 0 ) {
		$stueck = '… ' . preg_replace( '/^\S*\s/u', '', $stueck );
	}
	if ( $von + 240 < mb_strlen( $text ) ) {
		$stueck = preg_replace( '/\s\S*$/u', '', $stueck ) . ' …';
	}
	$teile = array();
	foreach ( preg_split( $muster, $stueck, -1, PREG_SPLIT_DELIM_CAPTURE ) as $i => $teil ) {
		if ( '' !== $teil ) {
			$teile[] = array( $teil, 1 === $i % 2 );
		}
	}
	return $teile;
}

function scbb_ep_suche( WP_REST_Request $anfrage ) {
	global $wpdb;
	$begriffe = scbb_ep_begriffe( (string) $anfrage['suche'] );
	if ( ! $begriffe || mb_strlen( implode( '', $begriffe ) ) < 3 ) {
		return new WP_Error( 'scbb_ep_kurz', 'Bitte mindestens drei Buchstaben eingeben.', array( 'status' => 400 ) );
	}

	$wo    = array();
	$werte = array();
	foreach ( $begriffe as $b ) {
		// Die Sortierung utf8mb4_unicode_ci ignoriert Groß/klein und Umlautpunkte; ß und ss werden hier abgedeckt.
		$formen = array_unique( array( $b, str_replace( 'ß', 'ss', $b ), str_replace( 'ss', 'ß', $b ) ) );
		$wo[]   = '(' . implode( ' OR ', array_fill( 0, count( $formen ), 'inhalt LIKE %s' ) ) . ')';
		foreach ( $formen as $f ) {
			$werte[] = '%' . $wpdb->esc_like( $f ) . '%';
		}
	}
	$tabelle = $wpdb->prefix . 'scbb_ep_seiten';
	$bed     = implode( ' AND ', $wo );
	// phpcs:disable WordPress.DB.PreparedSQL, WordPress.DB.DirectDatabaseQuery
	$gesamt = $wpdb->get_var( $wpdb->prepare( "SELECT COUNT(*) FROM $tabelle WHERE $bed", $werte ) );
	if ( null === $gesamt ) {
		return new WP_Error( 'scbb_ep_index', 'Die Suche ist gerade nicht verfügbar.', array( 'status' => 503 ) );
	}
	$zeilen = $wpdb->get_results(
		$wpdb->prepare( "SELECT heft, seite, inhalt FROM $tabelle WHERE $bed ORDER BY heft DESC, seite LIMIT " . SCBB_EP_MAX_SEITEN, $werte )
	);
	// phpcs:enable

	$hefte = array();
	foreach ( (array) $zeilen as $z ) {
		$hefte[ $z->heft ][] = array(
			'seite' => (int) $z->seite,
			'text'  => scbb_ep_ausschnitt( $z->inhalt, $begriffe ),
		);
	}
	$liste = array();
	foreach ( $hefte as $heft => $seiten ) {
		$liste[] = array(
			'heft'   => $heft,
			'seiten' => $seiten,
		);
	}
	return array(
		'gesamt' => (int) $gesamt,
		'hefte'  => $liste,
	);
}
