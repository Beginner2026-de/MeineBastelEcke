class_name PflanzenKorrekturen
extends RefCounted
## Korrekturen der Standarddaten aus der Prüfung vom 22.12.2026 (Datenbank-Version 11).
## Die neuen Werte stehen im Quelltext der Standarddaten (GartenDatenbankService, PflanzenKatalog);
## hier steht nur der alte Wert. Geändert wird nur, was noch genau dem alten Standardwert entspricht –
## eigene Änderungen bleiben also erhalten.

## [Pflanzen-ID, Feld, alter Wert]
const PFLANZEN_V11: Array[Array] = [
	["knoblauch", "beschreibung", "Sehr guter Gesundheitsschutz fürs ganze Beet. Staunässe unbedingt vermeiden, mag lockere, gut durchlässige Erde."],
	["ringelblume", "beschreibung", "Die universelle Gesundheits- und Schutzpflanze für jedes Mischkultur-Beet. Lockt Schwebfliegen, Marienkäfer und Bienen an."],
	["rosmarin", "frostempfindlich", true],
	["currykraut", "frostempfindlich", true],
	["feige", "frostempfindlich", true],
	["gladiole", "beschreibung", "Hohe Schnittblume aus Knollen. Gestaffelt gepflanzt blüht es den ganzen Sommer. Im Herbst ausgraben."],
	["zirbe", "beschreibung", "Langsam wachsende Kiefer der Alpen und Sibiriens mit essbaren Samen. Für raue Lagen."],
]

## [Pflanze A, Pflanze B, alte Begründung] – nur die Begründung ändert sich, die Einstufung nicht.
const BEZIEHUNGEN_V11: Array[Array] = [
	["basilikum", "zucchini", "Fördert die Bestäubung durch Bienen und schützt vor Mehltau-Anfälligkeit."],
	["buschbohne", "fenchel", "Hemmt das Wachstum der Bohnen im Wurzelbereich."],
	["erdbeere", "knoblauch", "Bester Schutzpartner gegen Grauschimmel und Pilzkrankheiten."],
	["erdbeere", "zwiebel", "Ätherische Öle halten Pilzsporen und Schädlinge zuverlässig fern."],
	["karotte", "knoblauch", "Starker Duft schützt zuverlässig vor Wurzel- und Fliegenschädlingen."],
	["karotte", "ringelblume", "Wurzeln vertreiben Bodennematoden, ideal für gesundes Wurzelgemüse."],
	["knoblauch", "ringelblume", "Perfektes Gesundheits-Duo im Mischkultur-Beet."],
	["mangold", "spinat", "Gleiche Familie (Gänsefußgewächse) – gemeinsame Krankheiten & Nährstoffe."],
	["radieschen", "ringelblume", "Hält Erdflöhe und Bodenschädlinge in Schach."],
	["ringelblume", "tomate", "Vertreibt schädliche Nematoden und lockt Nützlinge gegen Blattläuse an."],
	["ringelblume", "zwiebel", "Schützt den Boden vor schädlichen Nematoden."],
	["rote_bete", "spinat", "Gleiche Familie (Gänsefußgewächse) – besser nicht direkt kombinieren."],
	["gurke", "kartoffel", "Gurken fördern bei Kartoffeln die Kraut- und Knollenfäule."],
	["ringelblume", "edelrose", "Ringelblumen vertreiben Fadenwürmer und locken Nützlinge an."],
	["kamille", "kartoffel", "Alte Gärtnerregel: Kamille fördert Kohl und Zwiebeln und lockt Schwebfliegen an."],
	["kuemmel", "rote_bete", "Alte Gärtnerregel: Kümmel fördert Kartoffeln und Gurken; Blüten locken Schlupfwespen."],
	["kuemmel", "dill", "Doldenblütler untereinander: gleiche Schädlinge, Fenchel hemmt Nachbarn."],
	["ysop", "rettich", "Soll das Wachstum von Rettich und Radieschen hemmen."],
	["ysop", "radieschen", "Soll das Wachstum von Rettich und Radieschen hemmen."],
	["winterling", "salweide", "Erste Pollenquelle im Februar, zusammen mit den Weidenkätzchen."],
	["christrose", "funkie", "Immergrüne Schattenpflanzen mit gleichem Standort."],
	["bergenie", "hortensie", "Halbschatten-Stauden, die sich in Blattform und Blütezeit ergänzen."],
	["herbstanemone", "hortensie", "Halbschatten-Stauden, die im Spätsommer gemeinsam wirken."],
	["johannisbeere", "ringelblume", "Unterpflanzung hält den Boden feucht; Lauchduft soll Pilzkrankheiten mindern."],
	["johannisbeere", "kapuzinerkresse", "Unterpflanzung hält den Boden feucht; Lauchduft soll Pilzkrankheiten mindern."],
	["schwarze_johannisbeere", "johannisbeere", "Gleiche Pflege wie Rote Johannisbeere; Lauchduft soll Pilzkrankheiten mindern."],
	["schwarze_johannisbeere", "ringelblume", "Gleiche Pflege wie Rote Johannisbeere; Lauchduft soll Pilzkrankheiten mindern."],
	["schwarze_johannisbeere", "knoblauch", "Gleiche Pflege wie Rote Johannisbeere; Lauchduft soll Pilzkrankheiten mindern."],
	["himbeere", "ringelblume", "Unterpflanzung gegen Bodenschädlinge; Knoblauch soll Pilzkrankheiten mindern."],
	["himbeere", "tagetes", "Unterpflanzung gegen Bodenschädlinge; Knoblauch soll Pilzkrankheiten mindern."],
	["himbeere", "knoblauch", "Unterpflanzung gegen Bodenschädlinge; Knoblauch soll Pilzkrankheiten mindern."],
	["kornelkirsche", "felsenbirne", "Blüht schon im Februar: mit Weiden erste Nahrung für Bienen."],
	["apfel", "saeulenapfel", "Äpfel brauchen eine andere Sorte als Befruchter: Zieräpfel sind dafür ideal."],
	["pfirsich", "kapuzinerkresse", "Knoblauch auf der Baumscheibe soll die Kräuselkrankheit mindern."],
	["aprikose", "pfirsich", "Wärmeliebendes Steinobst; Knoblauch soll Pilzkrankheiten mindern."],
	["mandel", "pfirsich", "Wärmeliebend; Lavendel lockt Bienen für die frühe Blüte."],
	["suesskirsche", "sauerkirsche", "Süßkirschen brauchen eine Befruchtersorte; die Wildkirsche hilft dabei."],
	["zirbe", "heidelbeere", "Natürliche Gemeinschaft der Bergwälder."],
	["waldkiefer", "heidelbeere", "Heidelbeeren wachsen natürlich im Kiefernwald."],
]


## Übernimmt die korrigierten Standardwerte aus standard. Gibt die Anzahl geänderter Werte zurück.
static func wende_an(db: PflanzenDatenbank, standard: PflanzenDatenbank) -> int:
	var anzahl: int = 0
	for k: Array in PFLANZEN_V11:
		var e: PflanzeEintrag = db.finde_nach_id(String(k[0]))
		var vorlage: PflanzeEintrag = standard.finde_nach_id(String(k[0]))
		if e == null or vorlage == null:
			continue
		var feld: String = String(k[1])
		if e.get(feld) == k[2] and e.get(feld) != vorlage.get(feld):
			e.set(feld, vorlage.get(feld))
			anzahl += 1
	for k: Array in BEZIEHUNGEN_V11:
		var b: PflanzenBeziehung = db.beziehung(String(k[0]), String(k[1]))
		var vorlage_b: PflanzenBeziehung = standard.beziehung(String(k[0]), String(k[1]))
		if b == null or vorlage_b == null:
			continue
		if b.grund == String(k[2]) and b.art == vorlage_b.art and b.grund != vorlage_b.grund:
			b.grund = vorlage_b.grund
			anzahl += 1
	return anzahl
