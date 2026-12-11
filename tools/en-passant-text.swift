// Liest den Text der En-passant-PDFs seitenweise aus, als Grundlage der Textsuche auf /ueber/en-passant/.
// Seiten mit brauchbarer Textebene werden direkt gelesen, eingescannte per Texterkennung (Apple Vision, nur macOS, lokal).
// Aufruf:  swiftc -O tools/en-passant-text.swift -o /tmp/ep-text && /tmp/ep-text <zielordner> ep-1997-3.pdf …
// Ergebnis: je Heft <zielordner>/ep-JJJJ-N.json  (Liste: [{"seite":1,"ocr":true,"text":"…"}, …]); vorhandene werden übersprungen.
// Die Texte enthalten Namen von Mitgliedern und gehören NICHT ins öffentliche Repo.
import Foundation
import PDFKit
import Vision

// Unbrauchbare Textebene: fast leer oder Zeichensalat (Hefte 2002–2005 haben defekte Schriftkodierung, dort fehlt jedes normale Wort)
let ueblich: Set<Substring> = ["der", "die", "und", "das", "von", "mit", "ist", "in", "den", "im", "am", "für", "runde", "bonn", "punkte"]
func ueblicheWoerter(_ t: String) -> (treffer: Int, alle: Int) {
	let woerter = t.lowercased().split(whereSeparator: { !$0.isLetter })
	return (woerter.filter({ ueblich.contains($0) }).count, woerter.count)
}
func unbrauchbar(_ t: String) -> Bool {
	if t.filter({ $0.isLetter }).count < 80 { return true }
	let w = ueblicheWoerter(t)
	return w.treffer * 20 < w.alle // unter 5 % übliche Wörter: Texterkennung zum Vergleich
}

let args = CommandLine.arguments
guard args.count > 2 else { print("Aufruf: ep-text <zielordner> <pdf> …"); exit(1) }
let ziel = URL(fileURLWithPath: args[1])

for pfad in args.dropFirst(2) {
	let url = URL(fileURLWithPath: pfad)
	let name = url.deletingPathExtension().lastPathComponent
	let datei = ziel.appendingPathComponent(name + ".json")
	if FileManager.default.fileExists(atPath: datei.path) { continue }
	guard let pdf = PDFDocument(url: url) else { print("FEHLER: \(pfad) nicht lesbar"); continue }
	var seiten: [[String: Any]] = []
	var erkannt = 0
	for i in 0..<pdf.pageCount {
		autoreleasepool {
			guard let seite = pdf.page(at: i) else { return }
			var text = seite.string ?? ""
			var ocr = false
			if unbrauchbar(text) {
				let b = seite.bounds(for: .cropBox)
				let f = 2200 / max(b.width, b.height)
				let bild = seite.thumbnail(of: CGSize(width: b.width * f, height: b.height * f), for: .cropBox)
				var r = CGRect(origin: .zero, size: bild.size)
				if let cg = bild.cgImage(forProposedRect: &r, context: nil, hints: nil) {
					let anfrage = VNRecognizeTextRequest()
					anfrage.recognitionLanguages = ["de-DE"]
					anfrage.recognitionLevel = .accurate
					try? VNImageRequestHandler(cgImage: cg).perform([anfrage])
					let neu = (anfrage.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
					let fastLeer = text.filter({ $0.isLetter }).count < 80 && neu.count > text.count
					if fastLeer || ueblicheWoerter(neu).treffer > ueblicheWoerter(text).treffer { text = neu; ocr = true; erkannt += 1 }
				}
			}
			seiten.append(["seite": i + 1, "ocr": ocr, "text": text])
		}
	}
	let json = try! JSONSerialization.data(withJSONObject: seiten, options: [])
	try! json.write(to: datei)
	print("\(name): \(pdf.pageCount) Seiten, \(erkannt) per Texterkennung")
	fflush(stdout)
}
