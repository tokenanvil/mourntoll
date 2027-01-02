# Spielstand und Wiederherstellung

Mourntoll führt eine lokale Reise. **Fortsetzen** zeigt Ort, Stufe und
Gold. **Neues Spiel** fragt bei vorhandenem Stand nach, bevor die
neue Reise im Dorf den bisherigen Fortschritt ersetzt.

## Wo geht es weiter?

| Zeitpunkt | Sicherer Stand |
| --- | --- |
| Neues Spiel | Dorfplatz mit Startausrüstung, Wuchtstoß, 30 Gold, zwei kleinen Heiltränken und 100 Mana |
| Im Dorf | Nach Klassenwechsel, Gespräch, Handel und Änderungen im Inventar oder an der Fähigkeit |
| Kiste oder Fass zerstört | Außerhalb eines Kampfes sofort, im Kampf zusammen mit dem nächsten sicheren Stand |
| Raum- oder Ebenenwechsel | Am sicheren Eintrittspunkt des jeweiligen Raums |
| Monsteransturm | Vor der ersten Bewegung jeder Welle und nach der Auszahlung. In der Pause auch beim Aufheben und beim Ändern der Ausrüstung. |
| Während eines laufenden Kampfes | Stand vor dem Kampf, einschließlich der damals vorhandenen Heilmittel |
| Sieg über die Raumwache | Besiegte Wache, Erfahrung, Gold und gegebenenfalls ein Fund am Boden |
| Sieg über Gegner aus einer Ecke | Die Ecke löst in diesem Abstieg keinen weiteren Angriff aus. |
| Sieg über einen Streiftrupp | Lebenspunkte und Vorräte nach dem Kampf. Die reguläre Raumprämie bleibt einmalig. |
| Zweiter Schacht | Jede Bedienung eines Geräts, jede besiegte Raumwache und das Ergebnis der regulären Heimkehr |
| Sieg in der Glockenkammer | Abgeschlossener Auftrag und einmalige Goldprämie |
| Aufträge nach dem Sieg | Nach der Wahl, der Bergung oder der letzten Welle. Erst die reguläre Heimkehr zahlt den Lohn aus. |
| Spur der Vermissten | Nach dem Lesen jeder Platte, auch bei erneutem Besuch |
| Grabkammer der Vorkrypta | Nach jedem Spiegeldreh und beim Lösen des Keils |
| Nach einem Kampf | Auch Änderungen an Beute, Ausrüstung, Rucksack, Schnellauswahl, Fähigkeiten, Zaubern und Mana |
| Torbesuch außerhalb von Kampf und Arena | Dorf mit offenem Tor, Rückkehrposition und vollständigem Abstieg einschließlich der Funde |
| Rückkehr | Am Dorfbrunnen mit allem, was du trägst. Der nächste Abstieg hat einen neuen Seed. |

Du kannst das Fenster schließen. Das Spiel schreibt bei den genannten
Ereignissen. Es speichert keine laufende Bewegung oder Schlaganimation.
Nach einer Niederlage stellt **R** den letzten sicheren Stand im Speicher
wieder her. Nach dem Beenden lädt **Fortsetzen** den letzten erfolgreich
geschriebenen Stand. Bei mehreren Gegnergruppen beginnt der Kampf wieder
mit der ersten Gruppe im Raum.

Auf dem Rückweg bleiben besiegte Raumwachen fort.
Noch unerforschte Ecken können beim ersten Betreten Gegner hervorlocken.
Nach dem Sieg merkt sich das Spiel die erkundeten Ecken auch bei einem
Raumwechsel, einem Torbesuch oder nach dem Laden.
Die [Streiftrupps](gegner.md#feste-besetzung) in den Durchgängen erscheinen
einmal. Wenn du ihnen entkommst, speichert das Spiel den Eintritt in
den nächsten Raum. An der Wegscheide triffst du bei der Rückkehr nur
noch auf die Überlebenden eines begonnenen Rudelkampfs.
Liegen gelassene Funde kannst du später abholen, auch nach dem Laden.
Ein Besuch durchs Tor unterbricht den Abstieg. Mit dem Torzauber oder über den Brunnen
gelangst du an dieselbe Stelle zurück. Bei einem Torbesuch während eines
Kampfs oder aus der Arena bleibt die Begegnung im Arbeitsspeicher.
Beim Laden gilt der letzte sichere Stand vor dem Besuch.
Erst die reguläre Heimkehr beendet den Abstieg.
Gegenstände am Boden bleiben dann im alten Gewölbe zurück.

Nach einer Niederlage in der Glockenkammer beginnt der nächste Versuch
am sicheren Eingang. Der Erzgießer hat wieder volles Leben. Nach dem Sieg
kannst du die Kammer verlassen und wieder betreten. Die Prämie gibt es
pro Reise nur einmal. Der Abschluss bleibt beim Laden im Dorf und bei
weiteren Abstiegen erhalten.

## Speicherpunkte im Monsteransturm

Beim Laden in einer Kampfpause liegt der Bossfund noch da, falls du ihn
noch nicht aufgenommen hast. Das Gold ist schon gutgeschrieben. Eine
laufende Welle beginnt nach dem Laden am Eingang der Arena. Nach einer
Niederlage setzen **R** und die Rückkehr mit **D** Ausrüstung und
verbrauchte Gegenstände auf den Stand vor dieser Welle zurück.
Die im Dorf gesicherten Aufgaben, die Glocke und der nächste Seed bleiben
erhalten. Solange ein Zaubertor offen ist, hat die Rückkehr Vorrang.
Die Arena speichert keine eigene Generatorversion. Auch ältere Wellen
starten in der vergrößerten Arena. Die bisherige Innenfläche mit ihren
Deckungen und Fundorten bleibt erhalten.

## Dateien und Fehler

Godot speichert unter `user://journey.json`. Unter macOS liegt die Datei
normalerweise in `~/Library/Application Support/Godot/app_userdata/Mourntoll/`.
Der [Speichercode](../game/save_store.gd) schreibt zuerst `journey.json.tmp`,
liest die Datei zurück und prüft Inhalt und Spielregeln. Erst dann verschiebt
er den gültigen Hauptstand nach `journey.json.bak` und setzt die geprüfte
Datei an dessen Stelle. Eine unvollständige temporäre Datei wird beim
Laden ignoriert.

Fehlt die Hauptdatei oder ist sie beschädigt, bietet das Spiel die letzte
gültige Sicherung mit einem Hinweis an. Bei einem Schreibfehler bleibt die
Reise im Arbeitsspeicher spielbar. **Nicht gespeichert** warnt vor dem
Beenden. Nach einem vorübergehenden Schreibfehler versucht es das Spiel
am nächsten sicheren Punkt erneut.

Erkennt das Spiel eine neuere Datei- oder Generatorversion, eine nicht
lesbare Datei oder eine Datei über 64 KiB, sperrt es Schreibzugriffe.
Das gilt auch für die Sicherung. Verwende bei einer neueren Version die
passende Spielfassung. **Ohne Speichern spielen** lässt die Dateien unberührt.

## Datenformat

[Version 28](../game/checkpoint.gd) ist JSON. `hero` bezeichnet die Klasse
(`pilgrim`, `sentinel` oder `ranger`). Spielstände bis Version 4 führen
den Pilger fort. Die Klassenfähigkeit und die maximale Lebenszahl müssen
zur Klasse passen. `quest` bezeichnet den Auftrag (`find_bell`). `completed` hält den Sieg
über den Erzgießer fest. `returned` und `spoke` beschreiben Rückkehr und
Gespräch. `xp` bestimmt die freigeschalteten Fähigkeiten. `active` ist die
Fähigkeit auf dem ersten Platz. `gold` enthält den Goldbestand. Jeder Gegenstand
speichert Vorlage, Zusatz und Bonus sowie
Ausrüstungsplatz oder Rasterposition. Kampfwerte werden daraus berechnet.

Version 27 speichert den Generator auch im zweiten Schacht. Frühere
Schachtstände behalten Plan 11. Ab Generator 12 merkt sich das Spiel die entdeckten
Bezirke pro Ebene in `reach.seen` und die sichere Position auf der
Wegscheide. Die sechs Bits bestimmen auch den Zustand des Querriegels.
Der Übergang zwischen Bezirken während eines Kampfes speichert keinen
Zwischenstand. Generator 13 legt beim Aufbruch die gewundenen Gänge und
die stärkere Besetzung fest. Ein laufender Abstieg behält beim Laden
seine bisherigen Wege, Mannschaften und Kennungen der besiegten Gegner.

Seit Version 26 gibt es je zwei Größen für [Heilung und Mana](beute.md#katalog-und-würfe).
Beim Laden älterer Spielstände werden Rucksack, Bodenfunde und Schnellplätze
gemeinsam umgestellt. Heiltränke und Moossalben werden zu kleinen Heiltränken.
Wurzelelixier, Goldnektar, Wundbalsam und Mondharz ergeben je einen großen
Heiltrank. Bisherige Manatränke entsprechen der kleinen Portion. Jede
Flasche behält die Position der alten Portion und belegt ein Feld.
Fallen mehrere Tasten zusammen, bleibt die bisherige Heiltranktaste oder
die erste passende Taste erhalten. Die übrigen werden frei.

Seit Version 24 enthält `quick_bar` zehn Einträge in der Reihenfolge
**1, 2, 3, 4, 5, 6, 7, 8, 9, 0**. Jeder Eintrag ist leer oder nennt die
Grundwaffe (`base`), ein Verbrauchsmittel oder einen gelernten Zauber.
Ausrüstung trägt die Ziffer im Feld `quick` am einzelnen Fund. Ihr Eintrag
in `quick_bar` bleibt leer. Die Ziffer 0 bezeichnet den letzten Platz.
Doppelte Belegungen, unbekannte IDs und ungelernte Zauber sind ungültig.
Der Vorrat ergibt sich aus dem Rucksack. Die aktuelle Auswahl wird beim
Laden zurückgesetzt.

Beim Laden von Spielständen vor Version 24 bleiben die Zuordnungen von Waffen,
Rüstungen und Zaubern erhalten. Grundwaffe und Tränke behalten die
bisherigen Plätze. Das Tor kommt auf **4** oder einen anderen freien
Platz. Bei voller Leiste ist es unter **K → Kampfzauber** verfügbar.
Zurück geht es auch über den Brunnen.

Version 23 ergänzt den optionalen Eintrag `arena`. Er enthält die
Wellennummer, den Pausenstatus, die Lebenspunkte und die Bodenfunde.
Gleichzeitig muss `level` leer sein. Die Aufstellung entsteht aus Seed
und Welle. Besiegte Gegner, Geschosse und Effekte werden nicht gespeichert.
Ein alter Spielstand ohne Arena bleibt gültig. Ungültige Wellen,
Gegenstände oder Fundorte verwerfen den Ladevorgang.

Seit Version 22 merkt sich `broken_barrels` die vier Fässer im Dorf.
`village_seed` hält deren Inhalt über alle Abstiege einer Reise hinweg fest.
In `level.floors` ordnet `broken` jedem betroffenen Raum die zerstörten
Kisten und Fässer zu. Jedes gesetzte Bit steht für einen festen Platz.
Die Fässer an der Stollenwand haben eigene Plätze ab Bit 16. Beim Laden
älterer Spielstände sind alle Behälter intakt. Im aktuellen Format werden
fehlende oder ungültige Masken und Einträge für unbesuchte Räume abgewiesen.

Seit Version 21 enthält jede Ebene in `level.floors` das Objekt `corners`.
Es ordnet besuchten Räumen anhand ihrer Raum-ID die erkundeten Ecken zu.
Für jede Ecke steht ein Bit in einer ganzen Zahl von 1 bis 15. Die Werte
1, 2, 4 und 8 stehen in den Raumachsen X und Z für (−, −), (+, −),
(−, +) und (+, +). Ein Raum ohne Eintrag hat noch keine erkundete Ecke.
Das gilt beim Laden älterer Spielstände für alle Räume. Fehlende Objekte
im aktuellen Format, ungültige Werte oder Einträge für unbesuchte Räume
verhindern das Laden.

Seit Version 20 speichert `level.contract` einen freiwilligen
[Auftrag](dorf.md#aufträge-nach-dem-sieg) nach dem Sieg im Hauptabstieg
ab Generator 10. Die `id` ist `recover` oder `defend`. Nur bei der
Verteidigung darf `risk` wahr sein. Für `done` muss die Figur die
Gussform in der Grabkammer der letzten Ebene erreicht oder die letzte
Welle am Glockentor besiegt haben. Die Pausen sind keine Speicherpunkte.
Bei Platzmangel vermerkt `pending` die Auftrags-ID des ausstehenden
Einzelstücks. Ein freier Abstieg oder Torbesuch lässt es dort. Erst
die Abholung entfernt den Eintrag. Ältere Stände haben beide Felder nicht.

Seit Version 16 speichert `secondary` die Fähigkeit auf dem zweiten Platz. Das Feld
bleibt nur auf Stufe 1 leer. Beide Plätze müssen zur Klasse und zum
Fortschritt passen und dürfen sich nicht wiederholen. `specialization`
bleibt ohne Wahl leer. Für `harvest` braucht die Figur Entzug, für
`counter` Urteil. Die Belegung darf auch nach der Wahl wechseln.
Fehlende oder ungültige Angaben verhindern das Laden.
Bis Version 15 bleibt die bisherige Fähigkeit auf dem ersten Platz. Ab Stufe 2
liegt auf dem zweiten Platz der Bannschlag oder, falls dieser bereits belegt ist,
die Klassenfähigkeit. Eine Spezialisierung wird erst im Dorf gewählt.
Laufende Trefferfolgen und Zeitfenster gehören zum aktuellen Kampf.

Seit Version 17 kann `affix` eine [besondere Wirkung](beute.md#waffen-mit-besonderer-wirkung)
bezeichnen. Dann muss `bonus` genau 0 sein und der Originalgriff erhalten bleiben.
`resolve`, `spring`, `rune` und `verdict` gelten nur für Waffen, `echo`
nur für den Grabdolch und `bloodcast` nur für das Handbeil. Generator 8
führt diese Würfe im Hauptabstieg ein. Bereits laufende Abstiege
behalten die bisherigen Chancen und alle Bodenfunde.

Seit Version 13 enthält `keepsakes` die [Andenken](dorf.md#andenken-aus-der-vorkrypta)
`rill` und `niche`, jedes höchstens einmal. Ohne Heimkehr und bei der
Übernahme älterer Spielstände ist die Liste leer.
Nur Hauptabstiege ab Generator 6 speichern `level.tomb` für die Vorkrypta,
auch in tieferen Ebenen und bei offenem Tor. Die `id` muss zum Seed passen.
Bei `rill` steht `progress` für den Keil (0 oder 1), bei `niche` für die
beiden Spiegel (1 für den ersten, 2 für den zweiten, 3 für beide).
Ohne Kammerbesuch ist nur 0 zulässig. `solved` muss genau dann wahr sein,
wenn der Keil gelöst ist oder beide Spiegel ausgerichtet sind.

Seit Version 14 trägt eine [umgebaute Waffe](beute.md#waffengriffe-bei-raban)
das Feld `grip` mit `long` oder `short`. Ohne dieses Feld gilt die ursprüngliche
Balance, auch bei älteren Spielständen. Der Griff bleibt beim Anlegen, Ablegen
und Abwerfen erhalten. Das Laden weist andere Werte und Griffe in früheren
Versionen, vor der ersten Heimkehr, an ungeeigneten Gegenständen oder in
unbesuchten Räumen ab.

Seit Version 12 hält `frost_form` die gewählte [Frostform](faehigkeiten.md#frostformen)
fest. `base` ist die Grundform für neue und ältere Reisen. `steel` erfordert
das gelesene Frostbuch, `steam` zusätzlich den Feuerball. Unbekannte
Formen und fehlende Voraussetzungen machen den Stand ungültig. Die
kurzlebigen Kampfmarken werden nicht gespeichert.

In Version 11 bis 23 enthält `spell_bar` genau vier Zeichenketten für die Tasten
7, 8, 9 und 0. Ein leerer Eintrag steht für einen freien Platz. Nur gelernte
Kampfzauber sind zulässig, jede ID höchstens einmal. Die Zuordnung von
Version 10 ergibt sich beim Laden aus den bisherigen Stammplätzen.
Unterricht setzt die gespeicherte Befreiung des zugehörigen Hüters
in `freed` voraus (`lure` erfordert `fen`, `anchor` erfordert `frost`). Das gilt beim Lernen und
beim Laden. Für diese Zauber gibt es keine Bücher.

Ab Version 10 stehen in `spells` zuerst `heal` und `portal`, dann die
gelernten Zauber in der Reihenfolge des Erwerbs. Jede ID darf nur einmal
vorkommen. Frühere Spielstände erhalten die beiden Startzauber. Ein
ungelesenes Buch liegt als `book_<Zauber-ID>` am Boden des zugehörigen
Raums. Bei einem Besuch durchs Tor bleibt der Abstieg in `level` gespeichert.
`level.portal` enthält die begehbare Rückkehrposition `x` und `y`.

Ab Version 9 enthält `mana` eine ganze Zahl von 0 bis 100. Das optionale
Feld `quick` am einzelnen Ausrüstungsteil belegt bis Version 23 eine der Tasten 2 bis 4.
Jede Taste darf nur einmal vorkommen. Grundwaffe und Trankzahl ergeben
sich aus Klasse und Rucksack. Spielstände der Versionen 1 bis 8 erhalten
volles Mana und die ersten drei Ausrüstungsteile in Speicherreihenfolge
als Schnellauswahl. Gold und Heilmittel bleiben erhalten. Nur neue Reisen
erhalten die zwei Starttränke.

Die Liste `freed` hält fest, welche Hüter nach einem Sieg ins Dorf
zurückgefunden haben. Jeder Pfad darf nur einmal vorkommen. Seit Version 7
sind `fen` und `frost` in beliebiger Reihenfolge erlaubt. Ab Version 8
darf `grove` folgen, sobald beide anderen Einträge vorhanden sind.
Ohne erste Heimkehr bleibt die Liste leer. Spielstände der Versionen
1 bis 6 beginnen mit einer leeren Liste. Ist in Version 6 ein Sieg
noch vor der Rückfahrt gespeichert, zählt er bei der Heimkehr.

Im Dorf ohne offenes Tor ist `level` leer. Unter der Erde bestimmen der Seed und
`level.generator` die drei Grundrisse. `level.depth` zählt die Ebenen von
0 bis 2. `room`, `guarded` und `hp` halten den aktuellen Raum, die
verbleibende Wache und die Lebenspunkte fest. Jeder der drei Einträge in
`level.floors` enthält die besuchten Räume (`visited`), die erkundeten Ecken
(`corners`) und die Bodenfunde (`ground`). Das Spiel prüft beim Laden unter anderem
die Verbindungen zwischen den Ebenen und die Fundorte im jeweiligen Raum.
Die Glockenkammer (`chamber`) lässt sich nur über das Glockentor auf der
dritten Ebene betreten. Bis zum Sieg muss die Figur nach Betreten der
Kammer dort bleiben.

Ab Version 18 kann das Gewölbe [mehrere Wege](ebenen.md#zwei-wege-zum-tor)
haben. In den beiden tieferen Ebenen von Generator 9 kommen die
Bogenhalle (`arch`), die Lichtkammer (`secret`) und je nach Seed
die Galerie (`gallery`) und Kehre (`bend`) hinzu. Jede neu besuchte
Kammer muss an einen zuvor besuchten Raum anschließen. Erst der Besuch
der Lichtkammer öffnet die Wand für diesen Abstieg. Ein bereits abgeholter
großer Heiltrank erscheint nach dem Laden kein zweites Mal.

Bei einem Türwechsel hält `level.via` den vorherigen Raum fest, damit
ein zweiter Versuch am Tor auf derselben Seite beginnt. Er muss besucht
und über eine Tür mit dem aktuellen Raum verbunden sein. Die alten
Raumkennungen bleiben erhalten.

Auf den [Nebenpfaden](ebenen.md#nebenpfade) enthält `level.expedition`
ab Version 6 den Wert `fen` oder `frost`. Ab Version 8 ist auch `grove`
möglich, wenn `freed` bereits `fen` und `frost` enthält. Jeder Nebenpfad
hat genau eine Ebene auf Tiefe 0 mit Generator 3, 11 oder 12.
Die Glockenkammer ist ausgeschlossen. Ist der
Schrein besucht und seine Wache besiegt, gilt der Schutz bis zur Rückkehr.
Ein geladener Kampf beginnt vor der ersten Fallenwarnung. Version 5
übernimmt die gespeicherte Klasse im Dorf oder in der Hauptgeschichte.

Für den [Ausflug ins Schöpfwerk](ebenen.md#das-schöpfwerk) gilt ab Version 15
`level.expedition = "mill"` mit Generator 4, 11 oder 12 und einer Ebene auf Tiefe 0.
Der Moorhirsch muss bereits im Dorf sein. `level.mill.bank` bleibt bis zur
Bestätigung leer und hält danach `west` oder `east` fest. Vor Betreten des
Maschinenraums muss die Wahl gefallen sein. `level.mill.released` wird erst
beim Lösen der Radsperre wahr. Der Spielstand enthält dann auch den Fund,
sofern er noch auf dem Boden liegt. Der Rücksteg setzt das laufende Rad
voraus. Der Ausflug fügt keinen Eintrag in `freed` hinzu.

Seit Version 19 enthält `inscriptions` die gelesenen Zeichen der Vermissten.
Zulässig sind `candle`, `ladle`, `tongs` und `chain`, jedes höchstens einmal.
Vor der ersten Heimkehr müssen die Fundorte im aktuellen Abstieg erreichbar
gewesen sein. Ältere Spielstände beginnen mit einer leeren Liste.
Der Spielstand vor dem Erzgießer umfasst die Spuren. Die zweite Kampfphase
und der laufende Nachhall gehören zum Kampf und werden beim Laden verworfen.

Die Karte zeigt beim Seed die Generatorversion des laufenden Abstiegs.
Mit **v1** behalten auch der Salzstollen und die Glutgießerei die bisherigen
Säulen und Trennwände. **v2** verwendet versetzte Felsinseln im Salzstollen
und einen freien Mittelgang zwischen den Öfen der Glutgießerei. In beiden
Fällen bleiben die 16 × 14 Meter großen Räume und alle Bodenfunde bis zur
Rückkehr ins Dorf erhalten. **v3** behält die festen Säulenreihen und Brunnen
der [großen Hallen](raumteile.md). **v4** variiert die Deckung und behält
die 40 × 32 Meter große Wegscheide. **v5** verkleinert die Wegscheide
auf 28 × 24 Meter. Ab **v6** gibt es eine
[Spur in der Grabkammer](ebenen.md#spuren-in-der-grabkammer) und nach dem
ersten Sieg eine [besondere Wache](gegner.md#der-nachschlag-am-glockentor).
Ab **v7** bestimmt der Startseed die
[zweite Gruppe am Glockentor](gegner.md#die-zweite-gruppe-am-glockentor).
Bis **v6** bleibt der Vampir am Tor. Ab **v8** gelten die zusätzlichen
Waffenwirkungen. **v9** ergänzt die drei Wegenetze und die wachsende Karte.
**v10** ergänzt vier Spuren und eine
[Glockenkammer mit Gussformen](ebenen.md#die-glockenkammer).
Ab **v11** haben Hallen die [dreifache Grundfläche](raumteile.md#maßstab-und-aufbau).
Bei begonnenen Reisen bleiben Grundriss und Beutewürfe bis zur regulären
Heimkehr erhalten. Die festen Gruppen gelten auch für diese Reisen.

Spielstände der Versionen 1 und 2 setzen den bisherigen Abstieg auf Ebene
eins fort. Besuchte Räume und Funde bleiben erhalten. Die beiden tieferen
Ebenen entstehen mit ihren eigenen Funden. Bei Version 1 fehlen Angaben
zur aktiven Fähigkeit und zum Gespräch. Dann gelten Wuchtstoß und ein
ausstehendes Gespräch. Version 3 behält alle drei Ebenen und den aktuellen
Raum. Bei allen drei älteren Versionen ist der Auftrag noch offen.
Ab Version 4 bleibt ein bereits abgeschlossener Auftrag erhalten.

## Der zweite Schacht

Seit Version 25 zählt `shaft_cleared` die regulären Heimkehren aus dem
Schacht. Ohne dieses Feld beginnt die erste Schicht, sobald die Namenstafel
im Dorf hängt. Der bisherige Abstieg behält seinen Generator. Während einer
Schicht enthält `shaft` die vier aktuellen Ebenen, die erledigten Handgriffe,
den geöffneten Rückweg, die Position und gegebenenfalls den Torbesuch.
`level` bleibt dann leer. Der Aufstieg aus der letzten Torhalle ersetzt
diese Daten durch das dauerhafte Ergebnis. Damit bleiben auch frühere
Heimkehren bei einem neuen freien Abstieg erhalten.

Das Laden prüft erreichbare Besuchsfolgen, benutzte Werkstücke, Bodenfunde,
Raumgrenzen und die Reihenfolge der Schichten. Zwischen zwei Wellen gilt
der letzte Stand vor dem Raumkampf. Das Dateilimit bleibt bei 64 KiB.

Die optionale Bitmaske `preparations` vermerkt „Form bergen“ (1) und
„Tor halten“ (2) ab der Heimkehr mit erfülltem Auftrag. Eine ausstehende
Belohnung hat darauf keinen Einfluss. Fehlt der Nachweis in einem älteren
Spielstand, stellt Hinrik die Lehmkopie oder die passende Stütze bereit.
Beide Aufträge können weiterhin angenommen werden.

Pro Schachtebene können 64 abgelegte Gegenstände liegen. Noch vorhandene
Vorräte in den drei Seitenkammern zählen gesondert. Auf ungeraden Ebenen
gilt das auch für ein Exemplar der [Sagenwaffe](waffen.md) im Eingangsraum.
Die festen Waffen verwenden das bisherige Gegenstandsformat mit Originalgriff
und ohne Zusatz. Bei voller Ebene bleibt das ausgewählte Stück im Rucksack.
Das Hafenbuch wird nach der
siebten Heimkehr aus den festen Banknummern aufgebaut. Es belegt keinen
Inventarplatz und erzeugt beim Blättern keine weiteren Einträge.

Ab Generator 12 kennzeichnet `reach.cleared` geräumte Reviere.
Fehlt das Feld, gilt noch kein Revier als besiegt. Ab Spielstandversion 28
enthält `reach.fallen` nach einem Rückzug die Kennungen bereits besiegter
Gegner. Nach dem vollständigen Sieg genügt wieder der Revierstatus.
Ältere Stände kennen nur vollständig geräumte Reviere.

Brutstätten verwenden `reach.nest` mit Haltbarkeit von 0 bis 48 und
je einem Wahrheitswert für die Ausgabe des Fundes und das Schlüpfen der
Gruppe. Eine intakte Brutstätte mit ausgezahltem Fund ist ungültig.
Fehlt in einem alten Stand der dritte Wert, kann aus dem intakten Nest
noch eine Gruppe schlüpfen.

Ab Bit 14 von `reach.cleared` folgen die Eliteposten. Nur bereits
besiegte Posten dürfen das entsprechende Bit in `reach.prizes`
für den ausgegebenen Fund tragen.

Die Einträge in `reach.events` markieren unbesuchte (0), verlassene (1)
und gewonnene Invasionen mit ausstehendem (2) oder ausgegebenem Fund (3).
Die Anzahl ergibt sich aus dem Plan. Ein laufender Angriff hat keinen
eigenen Speicherpunkt.

Die Schützen der Empore belegen das nächste Bit hinter den Eliteposten.
Die Oberseite hat eigene Wegkoordinaten, die auf dem Steg und seinen
beiden Aufgängen gültig sind. Alte Bodenkoordinaten bleiben unverändert.

`reach.chain` hält die acht abgeschlossenen Umgebungsreaktionen als
Bitmaske fest. `reach.vaults` enthält je Zugang einen Wert für verborgen
(0), entdeckt (1), geräumt (2) oder geborgen (3). Beim Laden werden
die Laufwege aus diesen Änderungen neu berechnet. Ältere Karten ohne
diese Felder starten mit intakten Auslösern und verborgenen Kammern.

Beim ersten Betreten des bewachten Ausgangs markiert `reach.siege` den
sicheren Stand vor dem Ansturm. Das Feld ist nur auf der aktuellen Ebene
am bewachten Tor zulässig. Im Schacht bleibt die Ankunftsposition in CT
für die anschließende Wache erhalten. Der Ansturm beginnt beim Laden
mit der ersten Reihe, voller Gesundheit und ohne Serie. Nach dem Sieg
verschwindet die Markierung. Der nächste sichere Stand gilt bereits
für die Torwache. Ältere Stände vor dieser Wache bleiben dort gültig.
