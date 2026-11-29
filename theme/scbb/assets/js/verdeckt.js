/* Verdeckte Angaben (Klasse scbb-verdeckt, data-v aus tools/verdecken.py): Base64 → UTF-8 → umdrehen.
   Zeilen werden mit <br> getrennt; ohne JavaScript bleibt der Hinweistext im Element stehen. */
document.querySelectorAll('.scbb-verdeckt[data-v]').forEach(function (el) {
	try {
		var bytes = Uint8Array.from(atob(el.getAttribute('data-v')), function (c) { return c.charCodeAt(0); });
		var zeilen = Array.from(new TextDecoder().decode(bytes)).reverse().join('').split('\n');
		el.textContent = '';
		zeilen.forEach(function (zeile, i) {
			if (i) el.appendChild(document.createElement('br'));
			el.appendChild(document.createTextNode(zeile));
		});
		el.removeAttribute('data-v');
	} catch (e) { /* Hinweistext bleibt stehen */ }
});
