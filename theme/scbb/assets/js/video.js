// Zwei-Klick-Video (Klasse scbb-video, data-youtube="<id>"): YouTube wird erst nach Klick geladen (youtube-nocookie.com).
document.querySelectorAll('.scbb-video[data-youtube]').forEach(function (box) {
	var knopf = box.querySelector('button');
	if (!knopf) return;
	knopf.addEventListener('click', function () {
		var id = encodeURIComponent(box.getAttribute('data-youtube'));
		var f = document.createElement('iframe');
		f.src = 'https://www.youtube-nocookie.com/embed/' + id + '?autoplay=1&rel=0';
		f.title = box.getAttribute('data-titel') || 'Video';
		f.allow = 'autoplay; encrypted-media; picture-in-picture; fullscreen';
		f.allowFullscreen = true;
		f.referrerPolicy = 'strict-origin-when-cross-origin';
		box.innerHTML = '';
		box.appendChild(f);
		box.classList.add('ist-geladen');
	});
});
