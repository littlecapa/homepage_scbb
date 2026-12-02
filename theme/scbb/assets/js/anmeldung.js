/* Voranmeldung zu Blitz- und Schnellschachturnieren.
   Container: <div class="scbb-anmeldung" data-art="blitz|schnellschach">Hinweis ohne JavaScript</div>
   Daten liegen in der Azure-App (REST-API, Adresse in functions.php → scbb_daten()['anmeldung_api']).
   Spieler ändern oder melden sich ab mit ihrem Geburtsdatum (TT.MM.JJJJ) als Kennwort; es steht nie in der Liste.
   Alle Felder sind Pflicht; Verein ist mit „SC Bonn Beuel“, Wertungszahl mit 1000 vorbelegt. */
(function () {
	var API = (window.scbbAnmeldung && window.scbbAnmeldung.api) || '';
	var EMAIL = (window.scbbAnmeldung && window.scbbAnmeldung.email) || '';
	var VOR_ORT = 'Anmeldung vor Ort von 19:30 bis 19:55 Uhr';
	var VEREIN = 'SC Bonn Beuel';  // Vorbelegung bei neuer Anmeldung
	var WERTUNGSZAHL = '1000';     // Vorgabe ohne DWZ/Elo
	var TAGE = ['Sonntag', 'Montag', 'Dienstag', 'Mittwoch', 'Donnerstag', 'Freitag', 'Samstag'];
	var MONATE = ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'];

	function el(tag, attrs, kinder) {
		var e = document.createElement(tag);
		Object.keys(attrs || {}).forEach(function (k) {
			if (k === 'text') e.textContent = attrs[k];
			else if (k === 'hidden') e.hidden = attrs[k];
			else e.setAttribute(k, attrs[k]);
		});
		(kinder || []).forEach(function (k) { if (k) e.appendChild(k); });
		return e;
	}

	function datumText(iso) {
		var d = new Date(iso + 'T12:00:00');
		return TAGE[d.getDay()] + ', ' + d.getDate() + '. ' + MONATE[d.getMonth()] + ' ' + d.getFullYear();
	}

	function schlussText(iso) {
		var d = new Date(iso);
		var zwei = function (n) { return (n < 10 ? '0' : '') + n; };
		return zwei(d.getDate()) + '.' + zwei(d.getMonth() + 1) + '., ' + zwei(d.getHours()) + ':' + zwei(d.getMinutes()) + ' Uhr';
	}

	function aufruf(pfad, daten) {
		var opt = daten ? { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(daten) } : {};
		return fetch(API + pfad, opt).then(function (r) {
			return r.json().catch(function () { return {}; }).then(function (j) {
				if (!r.ok) {
					var f = new Error(j.fehler || 'Das hat leider nicht geklappt (Fehler ' + r.status + ').');
					f.feld = j.feld;
					throw f;
				}
				return j;
			});
		});
	}

	function feld(name, label, attrs) {
		var id = 'scbb-anm-' + name + '-' + Math.random().toString(36).slice(2, 8);
		var input = el('input', Object.assign({ id: id, name: name, type: 'text' }, attrs || {}));
		return el('p', { class: 'scbb-anmeldung__feld' }, [el('label', { for: id, text: label }), input]);
	}

	function formular(abschnitt, turnier, spieler) {
		var neu = !spieler;
		var form = el('form', { class: 'scbb-anmeldung__form', novalidate: 'novalidate' });
		form.appendChild(el('h4', { text: neu ? 'Anmelden' : 'Anmeldung von ' + spieler.vorname + ' ' + spieler.name }));
		form.appendChild(feld('vorname', 'Vorname', { required: 'required', maxlength: '60', autocomplete: 'given-name' }));
		form.appendChild(feld('name', 'Name', { required: 'required', maxlength: '60', autocomplete: 'family-name' }));
		form.appendChild(feld('verein', 'Verein', { required: 'required', maxlength: '100', autocomplete: 'off' }));
		form.appendChild(feld('wertungszahl', 'Wertungszahl (DWZ/Elo, sonst 1000)', {
			required: 'required', inputmode: 'numeric', maxlength: '4', pattern: '[0-9]{3,4}', autocomplete: 'off'
		}));
		form.appendChild(feld('geburtsdatum', 'Geburtsdatum (TT.MM.JJJJ)', {
			required: 'required', inputmode: 'decimal', maxlength: '10', autocomplete: 'off', placeholder: 'TT.MM.JJJJ'
		}));
		form.appendChild(el('p', { class: 'scbb-klein scbb-anmeldung__hinweis', text: neu
			? 'Das Geburtsdatum ist dein Kennwort, um die Anmeldung später zu ändern oder zurückzuziehen. Es erscheint nicht in der Teilnehmerliste.'
			: 'Zum Ändern oder Abmelden bitte das Geburtsdatum eingeben, das du bei der Anmeldung angegeben hast.' }));
		if (neu) {
			form.elements.verein.value = VEREIN;
			form.elements.wertungszahl.value = WERTUNGSZAHL;
			var box = el('input', { type: 'checkbox', name: 'einverstanden', id: 'scbb-anm-ok-' + turnier.id, required: 'required' });
			form.appendChild(el('p', { class: 'scbb-anmeldung__ok' }, [box, el('label', {
				for: box.id, text: ' Ich bin einverstanden, dass Name, Verein und Wertungszahl in der Teilnehmerliste auf dieser Seite erscheinen.'
			})]));
		} else {
			['vorname', 'name', 'verein', 'wertungszahl'].forEach(function (k) {
				form.elements[k].value = spieler[k] == null ? '' : spieler[k];
			});
		}
		var meldung = el('p', { class: 'scbb-anmeldung__meldung', role: 'alert', hidden: true });
		var knoepfe = el('p', { class: 'scbb-anmeldung__knoepfe' }, [
			el('button', { type: 'submit', class: 'scbb-anmeldung__knopf', text: neu ? 'Anmelden' : 'Speichern' }),
			neu ? null : el('button', { type: 'button', class: 'scbb-anmeldung__knopf scbb-anmeldung__knopf--ab', 'data-aktion': 'abmelden', text: 'Abmelden' }),
			el('button', { type: 'button', class: 'scbb-anmeldung__knopf scbb-anmeldung__knopf--leise', 'data-aktion': 'abbrechen', text: 'Abbrechen' })
		]);
		form.appendChild(meldung);
		form.appendChild(knoepfe);

		function werte() {
			var d = {};
			['vorname', 'name', 'verein', 'wertungszahl', 'geburtsdatum'].forEach(function (k) { d[k] = form.elements[k].value; });
			if (neu) d.einverstanden = form.elements.einverstanden.checked;
			return d;
		}

		function senden(pfad, daten) {
			meldung.hidden = true;
			form.querySelectorAll('[aria-invalid]').forEach(function (e) { e.removeAttribute('aria-invalid'); });
			form.querySelectorAll('button').forEach(function (b) { b.disabled = true; });
			aufruf(pfad, daten).then(function (j) {
				zeigen(abschnitt, j.turnier, j.meldung);
			}).catch(function (f) {
				meldung.textContent = f.message;
				meldung.hidden = false;
				if (f.feld && form.elements[f.feld]) {
					form.elements[f.feld].setAttribute('aria-invalid', 'true');
					form.elements[f.feld].focus();
				}
				form.querySelectorAll('button').forEach(function (b) { b.disabled = false; });
			});
		}

		form.addEventListener('submit', function (ev) {
			ev.preventDefault();
			var leer = ['vorname', 'name', 'verein', 'wertungszahl', 'geburtsdatum'].filter(function (k) {
				return !form.elements[k].value.trim();
			});
			if (leer.length) {  // alles Pflicht; genaue Prüfung macht die API
				form.querySelectorAll('[aria-invalid]').forEach(function (e) { e.removeAttribute('aria-invalid'); });
				leer.forEach(function (k) { form.elements[k].setAttribute('aria-invalid', 'true'); });
				meldung.textContent = 'Bitte alle Felder ausfüllen.';
				meldung.hidden = false;
				form.elements[leer[0]].focus();
				return;
			}
			if (neu) senden('turniere/' + turnier.id + '/anmelden/', werte());
			else senden('anmeldungen/' + spieler.id + '/aendern/', werte());
		});
		form.addEventListener('click', function (ev) {
			var aktion = ev.target.getAttribute('data-aktion');
			if (aktion === 'abbrechen') zeigen(abschnitt, turnier);
			if (aktion === 'abmelden' && window.confirm(spieler.vorname + ' ' + spieler.name + ' wirklich abmelden?')) {
				senden('anmeldungen/' + spieler.id + '/abmelden/', { geburtsdatum: form.elements.geburtsdatum.value });
			}
		});
		return form;
	}

	function zeigen(abschnitt, turnier, nachricht) {
		abschnitt.textContent = '';
		abschnitt.appendChild(el('h3', { text: datumText(turnier.datum) + ', ' + turnier.beginn + ' Uhr' }));
		var n = turnier.teilnehmer.length;
		abschnitt.appendChild(el('p', { class: 'scbb-klein', text: (turnier.offen
			? 'Online-Anmeldung bis ' + schlussText(turnier.anmeldeschluss) + '. ' + VOR_ORT + ' weiterhin möglich'
			: 'Die Online-Anmeldung ist geschlossen – ' + VOR_ORT) +
			' · ' + (n === 1 ? '1 Anmeldung' : n + ' Anmeldungen') }));
		if (turnier.bemerkung) abschnitt.appendChild(el('p', { text: turnier.bemerkung }));
		if (nachricht) abschnitt.appendChild(el('p', { class: 'scbb-anmeldung__erfolg', role: 'status', text: nachricht }));

		if (n) {
			var kopf = el('tr', {}, ['Nr.', 'Name', 'Verein', 'DWZ/Elo', ''].map(function (t) { return el('th', { text: t }); }));
			var koerper = el('tbody');
			turnier.teilnehmer.forEach(function (s, i) {
				var knopf = turnier.offen ? el('button', {
					type: 'button', class: 'scbb-anmeldung__aendern', text: 'ändern',
					'aria-label': 'Anmeldung von ' + s.vorname + ' ' + s.name + ' ändern oder zurückziehen'
				}) : null;
				if (knopf) knopf.addEventListener('click', function () { platz(formular(abschnitt, turnier, s)); });
				koerper.appendChild(el('tr', {}, [
					el('td', { text: String(i + 1) }),
					el('td', { text: s.name + ', ' + s.vorname }),
					el('td', { text: s.verein || '' }),
					el('td', { text: s.wertungszahl == null ? '' : String(s.wertungszahl) }),
					el('td', {}, [knopf])
				]));
			});
			abschnitt.appendChild(el('figure', { class: 'scbb-tabelle' }, [el('table', {}, [el('thead', {}, [kopf]), koerper])]));
		} else {
			abschnitt.appendChild(el('p', { text: 'Noch keine Anmeldungen.' }));
		}

		var formPlatz = el('div', { class: 'scbb-anmeldung__formplatz' });
		var startZeile = null;
		function platz(form) {
			formPlatz.textContent = '';
			formPlatz.appendChild(form);
			if (startZeile) startZeile.hidden = true; // solange ein Formular offen ist
			form.elements[form.elements.vorname.value ? 'geburtsdatum' : 'vorname'].focus();
		}
		if (turnier.offen) {
			var start = el('button', { type: 'button', class: 'scbb-anmeldung__knopf', text: 'Jetzt anmelden' });
			start.addEventListener('click', function () { platz(formular(abschnitt, turnier, null)); });
			startZeile = el('p', {}, [start]);
			abschnitt.appendChild(startZeile);
		}
		abschnitt.appendChild(formPlatz);
		if (turnier.offen && EMAIL) {
			abschnitt.appendChild(el('p', { class: 'scbb-klein scbb-anmeldung__hilfe' }, [
				document.createTextNode('Sollte es Probleme mit dem Anmeldeformular geben, dann bitte eine kurze E-Mail an '),
				el('a', { href: 'mailto:' + EMAIL, text: EMAIL }),
				document.createTextNode('.')
			]));
		}
	}

	document.querySelectorAll('.scbb-anmeldung').forEach(function (box) {
		var art = box.getAttribute('data-art') || '';
		box.setAttribute('aria-busy', 'true');
		aufruf('turniere/?art=' + encodeURIComponent(art)).then(function (j) {
			box.textContent = '';
			box.removeAttribute('aria-busy');
			if (!j.turniere.length) {
				box.appendChild(el('p', { text: 'Derzeit ist kein Turnier zur Anmeldung freigegeben.' }));
				return;
			}
			j.turniere.forEach(function (t) {
				var abschnitt = el('section', { class: 'scbb-anmeldung__turnier' });
				box.appendChild(abschnitt);
				zeigen(abschnitt, t);
			});
		}).catch(function () {
			box.removeAttribute('aria-busy');
			box.textContent = '';
			box.appendChild(el('p', { text: 'Die Anmeldeliste kann gerade nicht geladen werden. Bitte später noch einmal versuchen oder einfach vor Ort von 19:30 bis 19:55 Uhr anmelden.' }));
		});
	});
})();
