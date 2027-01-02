extends RefCounted

# Bevorzugte Plätze für frisch gelesene Bücher, sofern dort noch Platz ist.
const PREFERRED := [7, 8, 9, 0]
const BOOKS := ["fireball", "ring", "wall", "frost"]
const LESSONS := {
	"lure": {"region": "fen", "teacher": "Jara", "guardian": "Moorhirsch"},
	"anchor": {"region": "frost", "teacher": "Ivo", "guardian": "Eisuhu"},
}
const INITIAL: Array[String] = ["heal", "portal"]
const NAMES := {
	"anchor": "Reifanker",
	"fireball": "Feuerball", "ring": "Flammenring", "wall": "Flammenwand",
	"frost": "Frostschuss", "heal": "Heilung", "portal": "Tor ins Dorf",
	"lure": "Lockgeläut",
}
const COST := {"fireball": 12, "ring": 20, "wall": 30, "frost": 24, "heal": 18, "portal": 15, "lure": 16, "anchor": 20}
const HINTS := {
	"anchor": "Ort merken. In 3 s bis zu 7 m auf freier Bahn zurück.",
	"fireball": "Fliegt zum Gegner oder zum Mauszeiger und explodiert am Ziel.",
	"ring": "Brennt drei Sekunden lang um dich herum und zieht mit dir.",
	"wall": "Brennt vier Sekunden. Mit Rechtsklick auf freien Boden setzen.",
	"frost": "Schickt gewundene Eisblitze über den Boden in alle Richtungen.",
	"lure": "Lenkt bis zu drei Nahkämpfer im Umkreis von 6 m bis zu 2 s ab.",
	"heal": "Heilt bis zu %d Leben.",
	"portal": "Auch im Kampf ins Dorf reisen. Die Rückkehr ist kostenlos.",
}
const FROST_FORMS := {"base": "Grundform", "steel": "Kalter Stahl", "steam": "Dampfschlag"}
const HEAL := 40
const ROOM_MANA := 15
