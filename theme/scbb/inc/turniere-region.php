<?php
/**
 * Turniere in der Region (/turniere/turniere-in-der-region/): kommende Turniere anderer Veranstalter,
 * vergangene im Archiv (/turniere/turniere-in-der-region/archiv-turniere-region/).
 * Einbinden: [scbb_turniere_region] in content/turniere-region.html, [scbb_turniere_region archiv="1"] in
 * content/turniere-region-archiv.html.
 *
 * Neues Turnier: unten einen Eintrag ergänzen, dann ./deploy.sh. Die Reihenfolge ist egal (sortiert nach Beginn);
 * nach dem letzten Turniertag wandert ein Eintrag von selbst ins Archiv (Cache: bis zu einer Stunde später).
 * Vergangene Turniere deshalb nicht löschen.
 */
function scbb_turniere_region_daten() {
	return array(
		array(
			'von'  => '2026-12-27',
			'bis'  => '2026-12-27',
			'name' => 'Weihnachtsferien-Cup 2026 (Jugend-Schnellschach bis U18)',
			'ort'  => 'Wermelskirchen, Haus der Begegnung, Schillerstraße 6',
			'web'  => 'https://schachverein-wermelskirchen.de/jugend-schnellschachturnier/',
			'news' => '',
			'plakat' => 'weihnachtsferien-cup-2026.jpg',              // optional: Bild in assets/fotos/turniere-region/
		),
		array(
			'von'  => '2027-01-08',
			'bis'  => '2027-02-26',                                     // letzte Runde, Siegerehrung 27.02.
			'name' => '41. Lohmarer Schach-Open (7 Runden, freitags 19:30 Uhr)',
			'ort'  => 'Lohmar, Villa Friedlinde, Bachstr. 12',
			'web'  => 'https://www.sflohmar.de/2026/10/28/lohmar-open-2027/',
			'news' => '',
		),
		array(
			'von'  => '2027-01-22',
			'bis'  => '2027-03-12',                                     // letzte Runde, Siegerehrung und Blitzturnier 19.03.
			'name' => '28. Offene Linksrheinische Meisterschaft (OLM, 7 Runden, freitags 20:00 Uhr)',
			'ort'  => 'Swisttal-Heimerzheim, Altes Kloster, Kölner Str. 23',
			'web'  => 'https://www.schach-heimerzheim.de/OLM-2027/',
			'news' => '',
		),
		array(
			'von'  => '2027-01-23',
			'bis'  => '2027-01-23',
			'name' => 'Elo-Blitz-Open Brühl',
			'ort'  => 'Brühl-Badorf, Vereinsheim des Brühler SK',
			'web'  => 'https://docs.google.com/document/d/1oZuzfvGMsFrI6cBH9R_oFf7N_WLAg_ubeF7GlKgHODI/edit?tab=t.0', // Ausschreibung, verlinkt auf bsk1920.de
			'news' => '',
		),
		array(
			'von'  => '2027-02-19',
			'bis'  => '2027-02-21',
			'name' => '5. Internationales Brühler Open',
			'ort'  => 'Brühl, Clemens-August-Schule',
			'web'  => 'https://www.bsk1920.de/pages/turniere/5-internationales-bruehler-open.php',
			'news' => '',
		),
		array(
			'von'  => '2027-08-21',                                     // JJJJ-MM-TT
			'bis'  => '2027-08-28',                                     // bei eintägigen Turnieren wie „von“
			'name' => 'Internationales Schachfestival Monheim am Rhein',
			'ort'  => 'Monheim am Rhein, Kulturraffinerie K714',
			'web'  => 'https://www.kulturraffinerie.de/de/programm/schach-festival', // Seite des Veranstalters, sonst ''
			'news' => 'internationales-schachfestival-monheim-2027',   // Slug unserer News, sonst ''
		),
	);
}

/** Zeitraum kurz: 21.08.2027, 21.–28.08.2027, 30.08.–05.09.2027 oder 27.12.2027–02.01.2028. */
function scbb_turniere_region_zeitraum( $von, $bis ) {
	$v = explode( '-', $von );
	$b = explode( '-', $bis );
	$ende = "$b[2].$b[1].$b[0]";
	if ( $von === $bis ) {
		return $ende;
	}
	if ( $v[0] !== $b[0] ) {
		return "$v[2].$v[1].$v[0]–$ende";
	}
	return ( $v[1] === $b[1] ? "$v[2]." : "$v[2].$v[1]." ) . "–$ende";
}

/** Tabelle der Turniere, die am Tag $heute (JJJJ-MM-TT) noch nicht vorbei sind; mit $archiv die vergangenen, neueste zuerst. */
function scbb_turniere_region_html( $turniere, $heute, $archiv = false ) {
	$turniere = array_filter(
		$turniere,
		function ( $t ) use ( $heute, $archiv ) {
			return $archiv ? $t['bis'] < $heute : $t['bis'] >= $heute;
		}
	);
	if ( ! $turniere ) {
		return $archiv ? '<p>Noch keine vergangenen Turniere.</p>' : '<p>Zurzeit sind keine Turniere eingetragen.</p>';
	}
	usort(
		$turniere,
		function ( $a, $b ) use ( $archiv ) {
			return $archiv ? strcmp( $b['von'], $a['von'] ) : strcmp( $a['von'], $b['von'] );
		}
	);
	$html = '<figure class="wp-block-table scbb-tabelle scbb-tabelle--region"><table><thead><tr><th>Datum</th><th>Turnier</th><th>Ort</th><th>Infos</th></tr></thead><tbody>';
	foreach ( $turniere as $t ) {
		$links = array();
		// News nur verlinken, wenn der Beitrag veröffentlicht ist
		$news = $t['news'] ? get_page_by_path( $t['news'], OBJECT, 'post' ) : null;
		if ( $news && 'publish' === $news->post_status ) {
			$links[] = sprintf( '<a href="%s">Unsere News</a>', esc_url( get_permalink( $news ) ) );
		}
		if ( $t['web'] ) {
			$links[] = sprintf( '<a href="%s">Veranstalter</a>', esc_url( $t['web'] ) );
		}
		if ( ! empty( $t['plakat'] ) ) {
			$links[] = sprintf( '<a href="%s">Plakat</a>', esc_url( get_theme_file_uri( 'assets/fotos/turniere-region/' . $t['plakat'] ) ) );
		}
		$html .= sprintf(
			'<tr><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>',
			esc_html( scbb_turniere_region_zeitraum( $t['von'], $t['bis'] ) ),
			esc_html( $t['name'] ),
			esc_html( $t['ort'] ),
			$links ? implode( '<br>', $links ) : '–'
		);
	}
	return $html . '</tbody></table></figure>';
}

add_shortcode(
	'scbb_turniere_region',
	function ( $atts ) {
		$atts = shortcode_atts( array( 'archiv' => '' ), $atts );
		return scbb_turniere_region_html( scbb_turniere_region_daten(), wp_date( 'Y-m-d' ), (bool) $atts['archiv'] );
	}
);
