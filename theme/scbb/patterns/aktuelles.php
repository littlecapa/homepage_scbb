<?php
/**
 * Title: SCBB Aktuelles
 * Slug: scbb/aktuelles
 * Categories: text
 * Inserter: no
 * Description: Zwei Bild-Kacheln auf der Startseite zwischen Vereinsabend und Fotoband, jeweils mit Detailseite. Unabhängig von News und Fotoband (Seiten, keine Beiträge).
 */

// ---- Kacheln: links, rechts. Bild unter assets/fotos/aktuelles/ (z. B. 1200×800; angezeigt 16:9, oberer Teil bleibt sichtbar), Ziel = Detailseite ----
// Leere Liste ($scbb_aktuelles = array();) blendet den Abschnitt aus.
$scbb_aktuelles = array(
	array(
		'bild'     => 'geschichte.jpg',
		'alt'      => 'Titelseiten der Vereinszeitung „en passant“ von 1981 bis heute',
		'nachweis' => '',
		'titel'    => 'Unsere Vereinsgeschichte seit 1946',
		'text'     => 'Angestoßen von Hans-Bernd von der Lippe haben wir die Geschichte unseres Vereins aufgeschrieben. Und unsere Vereinszeitung „en passant“ ist jetzt mit allen Heften seit 1981 online und durchsuchbar.',
		'ziel'     => '/geschichte/',
		'link'     => 'Zur Geschichte',
	),
	array(
		'bild'     => 'wm-2026-partie-5.jpg',
		'alt'      => 'Javokhir Sindarov und Gukesh D. geben sich vor der Partie die Hand',
		'nachweis' => 'Foto: Michal Walusza / FIDE',
		'titel'    => 'Javokhir Sindarov ist neuer Schachweltmeister!',
		'text'     => 'Remis in Partie 13: Sindarov gewinnt die WM 2026 gegen Gukesh mit 7,5–⁠5,5. Er ist der 19. Weltmeister der Geschichte.',
		'ziel'     => '/schach-wm-2026/',
		'link'     => 'Zur WM',
	),
);
// ------------------------------------------------------------------------------------------------

if ( ! $scbb_aktuelles ) {
	return;
}
$scbb_basis = get_stylesheet_directory_uri() . '/assets/fotos/aktuelles/';
?>
<!-- wp:html -->
<section class="scbb-aktuelles alignwide" aria-label="Aktuelles">
	<?php foreach ( $scbb_aktuelles as $scbb_a ) : ?>
	<article class="scbb-aktuell">
		<a class="scbb-aktuell__bild" href="<?php echo esc_url( $scbb_a['ziel'] ); ?>" tabindex="-1" aria-hidden="true">
			<img src="<?php echo esc_url( $scbb_basis . $scbb_a['bild'] ); ?>" alt="<?php echo esc_attr( $scbb_a['alt'] ); ?>" width="1200" height="800" loading="eager">
			<?php if ( $scbb_a['nachweis'] ) : ?>
			<span class="scbb-aktuell__nachweis"><?php echo esc_html( $scbb_a['nachweis'] ); ?></span>
			<?php endif; ?>
		</a>
		<div class="scbb-aktuell__text">
			<h2 class="scbb-aktuell__titel"><a href="<?php echo esc_url( $scbb_a['ziel'] ); ?>"><?php echo esc_html( $scbb_a['titel'] ); ?></a></h2>
			<p><?php echo esc_html( $scbb_a['text'] ); ?></p>
			<p class="scbb-bereich__mehr"><a href="<?php echo esc_url( $scbb_a['ziel'] ); ?>"><?php echo esc_html( $scbb_a['link'] ); ?> →</a></p>
		</div>
	</article>
	<?php endforeach; ?>
</section>
<!-- /wp:html -->
