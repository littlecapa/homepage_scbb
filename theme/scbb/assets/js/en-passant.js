/* En passant (/ueber/en-passant/): Heft über Jahr und Ausgabe wählen, Textsuche in allen Heften.
   Die Auswahl entsteht aus der Liste .scbb-ep-liste auf der Seite – neue Hefte nur dort eintragen.
   Suche: REST-Route scbb/v1/en-passant (inc/en-passant-suche.php). Ohne JavaScript bleibt die Liste nutzbar. */
(function () {
	var box = document.querySelector('.scbb-ep');
	var liste = document.querySelector('.scbb-ep-liste');
	if (!box || !liste) return;

	var jahre = []; // [{ jahr, hefte: [{ name, url }] }]
	var titel = {}; // ep-1997-3 → { text, url }
	liste.querySelectorAll('li').forEach(function (li) {
		var jahr = li.querySelector('strong').textContent.replace(/\D/g, '');
		var hefte = Array.from(li.querySelectorAll('a')).map(function (a) {
			var name = a.textContent.replace(/ /g, ' ');
			var url = a.getAttribute('href');
			titel[url.split('/').pop().replace('.pdf', '')] = { text: jahr + (/^Nr/.test(name) ? ', ' + name : ''), url: url };
			return { name: name, url: url };
		});
		jahre.push({ jahr: jahr, hefte: hefte });
	});

	function el(name, klasse, text) {
		var e = document.createElement(name);
		if (klasse) e.className = klasse;
		if (text !== undefined) e.textContent = text;
		return e;
	}

	/* --- Auswahl --- */
	var wahl = box.querySelector('.scbb-ep__wahl');
	var selJahr = wahl.querySelector('[name=jahr]');
	var selHeft = wahl.querySelector('[name=heft]');
	jahre.forEach(function (j, i) { selJahr.add(new Option(j.jahr, i)); });
	function hefteZeigen() {
		var hefte = jahre[selJahr.value].hefte;
		selHeft.length = 0;
		hefte.forEach(function (h) { selHeft.add(new Option(hefte.length > 1 || /^Nr/.test(h.name) ? h.name : 'Jahresheft', h.url)); });
		selHeft.disabled = hefte.length < 2;
	}
	selJahr.addEventListener('change', hefteZeigen);
	hefteZeigen();
	wahl.addEventListener('submit', function (e) {
		e.preventDefault();
		window.open(selHeft.value, '_blank', 'noopener');
	});

	/* --- Suche --- */
	var suche = box.querySelector('.scbb-ep__suche');
	var feld = suche.querySelector('input');
	var status = box.querySelector('.scbb-ep__status');
	var ziel = box.querySelector('.scbb-ep__treffer');
	var lauf = 0;

	function seiteZeigen(heft, s) {
		var li = el('li');
		var a = el('a', '', 'PDF-Seite ' + s.seite);
		a.href = heft.url + '#page=' + s.seite;
		a.target = '_blank';
		a.rel = 'noopener';
		li.appendChild(a);
		var p = el('span');
		s.text.forEach(function (t) { p.appendChild(t[1] ? el('mark', '', t[0]) : document.createTextNode(t[0])); });
		li.appendChild(p);
		return li;
	}

	function zeigen(d) {
		var gezeigt = 0;
		d.hefte.forEach(function (h) {
			var heft = titel[h.heft];
			if (!heft) return;
			gezeigt += h.seiten.length;
			var det = el('details', 'scbb-ep__heft');
			det.open = d.hefte.length <= 3;
			var sum = el('summary', '', 'En passant ' + heft.text);
			sum.appendChild(el('span', '', h.seiten.length + (h.seiten.length === 1 ? ' Seite' : ' Seiten')));
			det.appendChild(sum);
			var ul = el('ul');
			h.seiten.forEach(function (s) { ul.appendChild(seiteZeigen(heft, s)); });
			det.appendChild(ul);
			ziel.appendChild(det);
		});
		if (!d.gesamt) {
			status.textContent = 'Nichts gefunden. Versucht es mit einem kürzeren oder anderen Wort.';
		} else {
			status.textContent = d.gesamt + (d.gesamt === 1 ? ' Seite' : ' Seiten') + ' gefunden'
				+ (d.gesamt > gezeigt ? ', die neuesten ' + gezeigt + ' werden gezeigt. Mehr Wörter grenzen die Suche ein.' : '.');
		}
	}

	suche.addEventListener('submit', function (e) {
		e.preventDefault();
		var q = feld.value.trim();
		ziel.textContent = '';
		if (q.length < 3) { status.textContent = 'Bitte mindestens drei Buchstaben eingeben.'; return; }
		status.textContent = 'Suche läuft …';
		var nr = ++lauf;
		fetch(window.scbbEnPassant.api, {
			method: 'POST',
			headers: { 'Content-Type': 'application/json' },
			body: JSON.stringify({ suche: q })
		}).then(function (r) {
			return r.json().then(function (d) {
				if (nr !== lauf) return;
				if (r.ok) zeigen(d);
				else status.textContent = r.status === 400 || r.status === 503 ? d.message : 'Die Suche ist gerade nicht verfügbar.';
			});
		}).catch(function () {
			if (nr === lauf) status.textContent = 'Die Suche ist gerade nicht erreichbar. Versucht es später noch einmal.';
		});
	});

	box.hidden = false;
	var alle = document.querySelector('.scbb-ep-alle');
	if (alle) alle.open = false; // ohne JavaScript bleibt die Liste aufgeklappt
})();
