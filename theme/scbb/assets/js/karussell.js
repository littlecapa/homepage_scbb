/* Foto-Karussell: ergänzt Galerien mit der Klasse scbb-karussell um Zurück-/Weiter-Pfeile.
   Ohne JavaScript bleibt die Galerie seitlich wischbar bzw. scrollbar. */
document.querySelectorAll('.wp-block-gallery.scbb-karussell').forEach(function (spur) {
	var rahmen = document.createElement('div');
	rahmen.className = 'scbb-karussell-rahmen';
	spur.parentNode.insertBefore(rahmen, spur);
	rahmen.appendChild(spur);

	var quelle = spur.querySelector(':scope > .blocks-gallery-caption');
	if (quelle) {
		var p = document.createElement('p');
		p.className = 'scbb-karussell-quelle';
		p.innerHTML = quelle.innerHTML;
		rahmen.appendChild(p);
	}

	function knopf(richtung, text, label) {
		var b = document.createElement('button');
		b.type = 'button';
		b.className = 'scbb-karussell__pfeil scbb-karussell__pfeil--' + richtung;
		b.setAttribute('aria-label', label);
		b.textContent = text;
		rahmen.appendChild(b);
		return b;
	}
	var zurueck = knopf('zurueck', '‹', 'Vorheriges Foto');
	var weiter = knopf('weiter', '›', 'Nächstes Foto');

	function schritt() {
		var bild = spur.querySelector('figure.wp-block-image');
		return bild ? bild.getBoundingClientRect().width + 12 : spur.clientWidth;
	}
	zurueck.addEventListener('click', function () { spur.scrollBy({ left: -schritt(), behavior: 'smooth' }); });
	weiter.addEventListener('click', function () { spur.scrollBy({ left: schritt(), behavior: 'smooth' }); });

	function pruefen() {
		zurueck.disabled = spur.scrollLeft <= 2;
		weiter.disabled = spur.scrollLeft + spur.clientWidth >= spur.scrollWidth - 2;
	}
	spur.addEventListener('scroll', pruefen, { passive: true });
	window.addEventListener('resize', pruefen);
	pruefen();
});
