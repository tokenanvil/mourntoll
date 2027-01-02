# Der zweite Schacht

Klicke nach der Heimkehr mit der Namenstafel auf die obere Hälfte
des Holzbretts links vom Abstieg. Unten findest du nach der ersten
Schicht den Heimkehrbericht. Der zweite Schacht ist auch über die
Aufträge zugänglich. Die Wahl des Ufers
im Schöpfwerk und die Rettung des Moorhirschs sind davon unabhängig.

Jede Schicht führt über vier Ebenen. Auf jeder Ebene öffnest du die Torhallen
der Abschnitte A, B und C. Eine Seitenkammer verbindet Eingang und
Torhalle direkt. Die anderen beiden halten Vorräte bereit. Die Karte
zeigt entdeckte Verbindungen und offene Abzweige. Klicke auf die
Durchgänge, um herauszufinden, wohin sie führen.

Auf den ungeraden Ebenen 1 bis 39 hinterlässt die letzte Welle am
Eingang A jeweils eine [Sagenwaffe](waffen.md). Nach der Heimkehr
über die vierte Torhalle C kannst du beide Waffen dieser Schicht bei
Raban nachkaufen.

* Besiege die Wachen am Eingang und an der Torhalle. Weitere Gruppen
  erscheinen ohne Vorwarnung auf freien Flächen.
* Klicke nach dem Kampf direkt auf ein Werkstück. **E** wählt den
  nächsten erreichbaren Griff. Oben steht der aktuelle Hinweis. **L** zeigt
  den Hintergrund der Schicht. Die Lektüre ist freiwillig.
* Öffnet ein Werkstück eine Abkürzung, klicke es erneut an, um den
  kürzeren Rückweg zu nehmen.
* Beim Endgegner helfen die markierten Tritte. Klicke in den doppelten Ring,
  weiche der schraffierten Fläche aus und nutze die Öffnung zum Angriff.
* Das Zaubertor erlaubt einen Besuch im Dorf. **R** nach der Niederlage
  wiederholt den aktuellen Raumkampf. Erst die Heimkehr über die Treppe in
  der vierten Torhalle C ändert Jaras Brett.

## Spielprobe

[Die Lichtprobe](lichtprobe-119.md) beschreibt den Vergleich der alten Gewölbe
und die erste Schicht. Die automatisierten Durchläufe verwenden Godot 4.8
mit getrenntem Testprofil. Die Spielprobe steuert Bewegung, Dauerangriff und
die Handgriffe über die Spielregeln. Ohne Zusatz nutzt sie die Grundwaffe,
die Startfähigkeit der Klasse und die Parade. Seltene Funde und Zauber
aus Nebenpfaden bleiben dann ungenutzt. Ein eigener Szenentest prüft
Klickziele, Neustart und Zaubertor.

```sh
"$GODOT" --headless --path . --script tests/run.gd
"$GODOT" --headless --path . --script tests/shaft_play.gd
```

Mit `-- waffen` am zweiten Aufruf hebt die Figur alle 20 Sagenwaffen auf,
legt jede sofort an und die vorige ab. Nach jedem Wechsel prüft die
Spielprobe die Ausrüstung durch erneutes Laden. Alle drei Klassen kamen
auf beiden Wegen durch alle zehn Schichten. Die Probe umfasste 1.440
Kämpfe, 120 Waffenwechsel und 2.106 Ladevorgänge.

Hänge für eine einzelne Schicht etwa `-- 1` an den zweiten Aufruf an.
Mit `-- matrix 1873`, `-- matrix 1874` oder `-- matrix 2828` beginnt
jede der zehn Schichten mit dem gewählten Seed. Ohne Argumente steigt
der Seed bei jeder regulären Heimkehr wie im Spiel. Beim Test mit 2828
bleibt der Ersatzplan erzwungen.

Die Planprüfung deckt die Seeds 1873, 1874 und den erzwungenen Ersatzplan
2828 auf beiden Wegen ab. Die Spielprobe läuft je Klasse direkt und mit
Seitenkammern. Sie lädt nach den Geräten, am Tor und nach der Heimkehr.

### 01 · Die zwölf Schwellen · #119

Ebenen 01–04, Mondstahl, 99 bis 96 % Streulicht. Der Pfahlzieher lässt den
Schild fallen, wenn sich das Tau am markierten Pfosten verfängt. Ab halber
Lebenskraft zeigen I und II die Reihenfolge.

Im Test öffnete ein alter Dorfstand die Kellerstiege. Ein falscher Schlüssel
blieb korrigierbar. Der elfte Riegel blieb beim Laden erhalten und der
zwölfte zählte einmal. Erst die Planke gab die Treppe frei. Sechs Durchläufe
endeten mit 144 Raumkämpfen und 1.260 festen Gegnern. Beim Review fiel auf,
dass Beschriftungen das Brett verdeckten. Im korrigierten Bild bleiben alle
zwölf Striche sichtbar.

### 02 · Das Winterkorn · #120

Ebenen 05–08, Knochenasche, 95 bis 92 % Streulicht. Ganze Körner gehören
zur Ähre, Bruch zum Mühlstein. Am Aufzug funktionieren beide Reihenfolgen.
Eine falsche Zuordnung ruft nur den noch ungesicherten Korb zurück.

Beide Folgen wurden zwischen den Fahrten gespeichert und wieder geladen.
Die sechs Spielproben endeten nach je 258 festen Gegnern im Dorf. Im Review
verdeckte ein Brunnen einen Teil der leeren Waagschale. Die Sichtprüfung
bezieht jetzt alle drei Schalen ein. Der Szenentest klickt den freien Tritt
in beiden Zoomstufen an. Der äußere Weg bleibt während der Finte frei.

### 03 · Ilses Vogel · #121

Ebenen 09–12, Salz und Asche, 91 bis 88 % Streulicht. Der Schnabel muss
an beiden Anschlägen ruhen. Nach einem Fehlguss lässt sich der Sand erneut
glätten. Beim Former bleibt zwischen den beiden nummerierten Abdrücken ein
Rücken frei. Der offene Hahn verkürzt den Angriff.

Der Review zeigte, dass eine ausgezahlte Belohnung keinen dauerhaften
Nachweis für die Vorarbeit lieferte. Ein eigener Eintrag hält jetzt beide
Aufträge unabhängig voneinander fest. Alle vier Kombinationen wurden vor
und nach dem Laden geprüft, ebenso die Kühlzeit mit und ohne Seitenkammer.
In sechs Durchläufen standen jeweils 306 feste Gegner auf dem Weg.

### 04 · Der stille Sonntag · #122

Ebenen 13–16, Mondstahl, 87 bis 84 % Streulicht. Setze die Keile, wenn
die Köpfe an der oberen Kerbe stehen. Die runden Ringe in der gesprungenen
Schale und der gerippte Rücklauf zeigen den Takt auch ohne Ton.

Alle sechs Folgen der drei Keile beim Feldkantor und beide Reihenfolgen
der Sperren am Oberhammer wurden geprüft. Der Review fand einen mehrfach
nutzbaren Sandsack und einen ungeschützten Gnom. Jetzt dämpft der Sack
nur einen Rücklauf am Unterhammer. Der Kantor kann auch einen Gnom in
der zweiten Reihe schützen. Hahn und Keil stehen in beiden Zoomstufen
lesbar unter den übrigen Anzeigen. Alle drei Klassen kamen mit und ohne
Abstecher zurück, jede Begegnungsfolge umfasste 354 feste Gegner.

### 05 · Die Straße der kleinen Leute · #123

Ebenen 17–20, Nachtviolett, 83 bis 80 % Streulicht. Der leere Karren
prüft die Keile. Am Bogen ist nur der schwarze Armabdruck ein Gegner.
Nach drei Stützen senkt der lebende Träger die Hände.

Die Spielprobe durchlief die Straße sechsmal mit je 402 Gegnern. Der
Szenentest sicherte das Holz, setzte zwei Stützen und löste eine Niederlage
aus. Mit **R** begann der Kampf wieder vor der ersten Welle. Die Stützen
waren fort, das Holz blieb. Beim Review verdeckte ein Stempel die Figur
während des zweiten Stoßes. Der Stempel wird nun durchsichtig, wenn er
die Sicht versperrt. Bei dicht beieinanderliegenden Markierungen gilt
das nächstgelegene Klickziel. Die Probe erfasst auch Hahn und Pfeiler.

### 06 · Vierzig Riemen · #124

Ebenen 21–24, Grünspan, 79 bis 76 % Streulicht. Die Messleine verbindet
je fünf nummerierte Plätze. Ein Zähler zeigt am Ende vierzig an. Nach
zwei gesicherten Kettengliedern kündigt die gerade Pinne den Stoß an.

Die sechs Durchläufe enthielten je 450 Gegner. Alle vierzig Plätze wurden
einzeln nachgezählt und nach dem Laden erneut geprüft. Bei der Heimkehr
hängt die kleine Tafel neben dem Brett, getrennt von den vier Namen.
Die Spielprobe prüft jetzt bei 60 Schritten pro Sekunde zusätzlich die
Parade, das reguläre Raumgold und das Ausbleiben des Glockenschlags.
Im Review fehlte auf dem direkten Weg ein Teil der Deckung. Die erste
Schussbahn hat nun schon vor dem Seilzug einen Zuber. Der Querbalken
im Wrack bremst den Lastträger.

### 07 · Der Zoll der Westfahrer · #125

Ebenen 25–28, Knochenasche, 75 bis 72 % Streulicht. Der Zöllner dreht
die Lochmünze nach jeder Platte. Der Bericht unten am Brett enthält jetzt Ivos
Abzüge auf vier Seiten mit jeweils zehn Plätzen. Die Zuordnung von Bank,
Name und Zeichen bleibt auch nach dem Weiterblättern erhalten.

Der Review prüfte die vier Seiten bei vollem Rucksack und in wechselnder
Reihenfolge. Die sechs Durchläufe mit je 498 Gegnern kamen ohne Lektüre
aus. In der Speicherprobe überschritt ein Einkauf über das Tor zusammen
mit unberührten Vorräten das bisherige Limit. Jetzt bleibt das 65. Stück
im Rucksack. 256 abgelegte Gegenstände auf vier Ebenen, die Vorräte und
ein voller Rucksack ließen sich gemeinsam wieder laden.

### 08 · Das Gericht in der Tür · #126

Ebenen 29–32, Nachtviolett, 71 bis 68 % Streulicht. Der Faden des Bürgen
reißt am Pfosten oder wenn sein Griff unterbrochen wird. Beim Käufer bleibt
der Durchgang zwischen den versetzten Kreisen offen. Beide Türflügel lassen
sich mit der Maus wählen.

Jede Klasse prüfte nach dem Laden die Zählerstände 10, 20, 30 und 40.
Beide Wege führten durch je 546 feste Gegner. Die Zeugen stehen während
der Lesung im Raum und gehören zu keiner Gruppe von Kampfzielen. Beim
Review banden zwei Bürgen dieselbe Wache. Nun wechselt die Bindung an
eine freie Wache. Der erste Hieb hat eine geschlossene Warnlinie, der
Nachschlag eine schraffierte Bahn.

### 09 · Jons Obstgarten · #127

Ebenen 33–36, Grünspan, 67 bis 64 % Streulicht. Die Kerben unterscheiden
die Bojen. Das Siel schließt bei Flut und öffnet bei Ebbe. Nach dem ersten
Riegel des Deichvogts führt der Steg auf den anderen Hochstein.

Die beiden Wasserproben funktionierten in beiden Reihenfolgen mit einem
Ladevorgang dazwischen. Auf dem Hochstein blieb ein Weg zur Tür frei.
Alle drei Reiser kamen auch auf dem direkten Weg an. Die sechs Durchläufe
enthielten je 594 Gegner. Der Review zeigte, dass der Schimmer beim
ersten Schließen zu lange blieb. Er folgt jetzt dem Zustand der Klappe.
Die Sichtprüfung berücksichtigt beide Ränder der breiten Bedienelemente.
Unmögliche Verstecke vor der Raumwache oder in der letzten Torhalle lehnt
die Ladeprüfung ab.

### 10 · Die zweite Schicht · #128

Ebenen 37–40, Salz und Asche, 63 bis 60 % Streulicht. Die vier
Schatten am Rad teilen sich einen Lebensbalken. Nach dem vierten Griff
gehört die Kurbel auf die Bank. Beim Schritt über die Schwelle greift
der nächste Mensch zu. Im Dorf schöpft jetzt das Rad. Jons Land bleibt
Wasser. Jara und Odo übernehmen die nächste Frühschicht.

Mit drei ausgekuppelten Griffen wurde die Niederlage ausgelöst und mit **R**
der Raum neu begonnen. Der Test lud zwischen Kurbel und Schwelle, nach
der Übergabe, am Tor und nach der Heimkehr. Die Schicht blieb beendet.
Freier Abstieg, Aufträge, Arena, Schöpfwerk und Nebenpfade blieben offen.

Im Review fehlte der einzeln aufgebauten Schleuse der alten Gießerei ein
Lichtprofil. Sie hat nun schon vor dem Raumaufbau eine Grundbeleuchtung.
Die vier Schatten greifen mit beiden Händen an die Speichen. Die
[Lichtprobe](lichtprobe-128.md) zeigt alle neun Wechsel in Nahansicht
und Übersicht.

### Schlussprobe

* Jede der drei Klassen durchlief alle zehn Schichten direkt und mit
  Seitenkammern. Auf den sechs durchgehenden Wegen wurden 1.440 Raumkämpfe,
  25.560 feste Gegner und 1.985 Ladevorgänge gezählt.
* Die drei zusätzlichen Läufe mit jeweils festem Seed umfassten zusammen
  180 einzelne Schichten. In der ersten Probe blieb der Dornläufer bei
  Seed 1874 auf der Straße im Ansturm stehen. Mit den regulären
  Startfähigkeiten der Klassen gelangen alle 180 Durchläufe. Im Spiel
  änderte sich dafür weder die Kampfstärke noch die Ausrüstung.
* Die 40. Ebene hat 165 feste Gegner, davon 42 Elitewachen. Der Endgegner
  zählt einmal. Bei 960 × 540 und 1280 × 800 liefen je 900 Prüfungen
  der Zielpunkte der Endkämpfe und 986 der Wachen in beiden Zoomstufen.
  Die vollständigen Durchläufe waren skriptgesteuert.

## Kampfplätze an der Wegscheide

Die Zahlen gelten für neue Abstiege ab Generator 13. Die sechs Raumkämpfe
und die Wegscheide erhalten jeweils die Hälfte mehr Gegner, auf ganze
Figuren gerundet. Die Zahl der Schichtbosse und Eliteplätze bleibt gleich.

Die Tabelle beschreibt den nordwestlichen Kampfplatz jeder Ebene.
Auf dem Rundweg wechselt die Anordnung der Deckung von Bezirk zu Bezirk.
Feuerschalen, Siebe und hölzerne Aufbauten markieren die Flanken.
Die Werkstücke der Geschichte bleiben an ihren bisherigen Orten.
Die letzte Spalte nennt [Angriff und Gelände](ebenen.md#der-ansturm-am-tor),
die Art des Torhauptmanns und die gesamte Zahl der Angreifer einschließlich
des Hauptmanns. Die Wache in CT folgt als eigener Kampf.

| Ebene | Wahrzeichen | Wege | Taktik | Finale vor CT |
| --- | --- | --- | --- | --- |
| 01 · Kellerstiege | Waschkeller · Pfahlbauten | Geteilte Mauer | Fernkämpfer durch die Lücke überraschen | Brückendurchbruch am Südgleis · Speerwache · 66 |
| 02 · Die schiefe Gasse | Querbalken · Pfahlbauten | Säulenfeld | Schützen von Säule zu Säule angehen | Festungssturm im Säulenhof · Knochenwache · 69 |
| 03 · Häuser ohne Boden | Bettstatt · Pfahlbauten | Querbahnen | Nachrücker an den Enden abfangen | Boss mit Gefolge an der Lavarinne · Speerwache · 72 |
| 04 · Die Tür ohne Schlüssel | Hakenboden · Pfahlbauten | Gabelung | Gefolge am langen Arm abtrennen | Brückendurchbruch am Südgleis · Gratspieß · 75 |
| 05 · Die Garbenrinne | Dreschplatz · Kornspeicher | Doppeldamm | Durch die Mitte brechen oder außen umgehen | Festungssturm im Säulenhof · Knochenwache · 78 |
| 06 · Mäusegänge | Siebhaus · Kornspeicher | Dreieck | Zum Scheitel locken und seitlich ausbrechen | Boss mit Gefolge im Ölkeller · Riesenratte · 168 |
| 07 · Der blinde Aufzug | Kettenrad · Kornspeicher | Offener Hof | Den Rücken an der Stirnseite decken | Brückendurchbruch am Südgleis · Ascheschütze · 84 |
| 08 · Die letzte Metze | Abgabenbank · Kornspeicher | Geteilte Mauer | Fernkämpfer durch die Lücke überraschen | Festungssturm im Säulenhof · Speerwache · 87 |
| 09 · Der zerlegte Stall | Zapfenlager · Formerei | Querbahnen | Nachrücker an den Enden abfangen | Boss mit Gefolge im Ölkeller · Knochenwache · 90 |
| 10 · Die Vogelprobe | Messbank · Formerei | Gabelung | Gefolge am langen Arm abtrennen | Brückendurchbruch am Südgleis · Grubengnom · 93 |
| 11 · Verlorene Form | Darrkammer · Formerei | Schikane | Eine Reihe im Knick aufstauen | Festungssturm im Säulenhof · Knochenwache · 96 |
| 12 · Der leere Antrieb | Gussbett · Formerei | Doppeldamm | Durch die Mitte brechen oder außen umgehen | Boss mit Gefolge im Ölkeller · Grubengnom · 99 |
| 13 · Das Bärensiegel | Knöchelsteg · Hammerwerk | Offener Hof | Den Rücken an der Stirnseite decken | Brückendurchbruch am Südgleis · Grubengnom · 102 |
| 14 · Die stehenden Hämmer | Oberhammer · Hammerwerk | Geteilte Mauer | Fernkämpfer durch die Lücke überraschen | Festungssturm im Säulenhof · Grubengnom · 105 |
| 15 · Die Hörwand | Tropfbank · Hammerwerk | Säulenfeld | Schützen von Säule zu Säule angehen | Boss mit Gefolge an der Lavarinne · Grubengnom · 108 |
| 16 · Die Messe unter Tage | Jochstube · Hammerwerk | Querbahnen | Nachrücker an den Enden abfangen | Brückendurchbruch am Südgleis · Kantor · 111 |
| 17 · Die kurzen Stufen | Fersenstiege · Wehrbögen | Schikane | Eine Reihe im Knick aufstauen | Festungssturm im Säulenhof · Grubengnom · 114 |
| 18 · Das umgestürzte Lager | Deckenstapel · Wehrbögen | Doppeldamm | Durch die Mitte brechen oder außen umgehen | Boss mit Gefolge im Ölkeller · Knochenwache · 117 |
| 19 · Die hohle Straße | Bruchbogen · Wehrbögen | Dreieck | Zum Scheitel locken und seitlich ausbrechen | Brückendurchbruch am Südgleis · Hetzer · 120 |
| 20 · Die beiden Hände | Widerlager · Wehrbögen | Offener Hof | Den Rücken an der Stirnseite decken | Festungssturm im Säulenhof · Grubengnom · 123 |
| 21 · Der Kiel im Fels | Kielgang · Schiffsrumpf | Säulenfeld | Schützen von Säule zu Säule angehen | Boss mit Gefolge im Ölkeller · Knochenwache · 126 |
| 22 · Zwanzig an Backbord | Riemengasse · Schiffsrumpf | Querbahnen | Nachrücker an den Enden abfangen | Brückendurchbruch am Südgleis · Speerwache · 129 |
| 23 · Zwanzig an Steuerbord | Löffelbord · Schiffsrumpf | Gabelung | Gefolge am langen Arm abtrennen | Festungssturm im Säulenhof · Knochenwache · 132 |
| 24 · Das Ruderhaus | Pinnenlager · Schiffsrumpf | Schikane | Eine Reihe im Knick aufstauen | Boss mit Gefolge im Ölkeller · Knochenwache · 135 |
| 25 · Die Lochmünze | Münztisch · Zollhaus | Dreieck | Zum Scheitel locken und seitlich ausbrechen | Brückendurchbruch am Südgleis · Grubengnom · 138 |
| 26 · Die Rückseite | Falzkammer · Zollhaus | Offener Hof | Den Rücken an der Stirnseite decken | Festungssturm im Säulenhof · Grubengnom · 141 |
| 27 · Der Preis einer Bank | Händlerloge · Zollhaus | Geteilte Mauer | Fernkämpfer durch die Lücke überraschen | Boss mit Gefolge an der Lavarinne · Hetzer · 144 |
| 28 · Der letzte Abdruck | Siegelpresse · Zollhaus | Säulenfeld | Schützen von Säule zu Säule angehen | Brückendurchbruch am Südgleis · Knochenwache · 147 |
| 29 · Die erste Bank | Leinentür · Gericht | Gabelung | Gefolge am langen Arm abtrennen | Festungssturm im Säulenhof · Gratspieß · 150 |
| 30 · Die Schuhe des Priesters | Korbsteg · Gericht | Schikane | Eine Reihe im Knick aufstauen | Boss mit Gefolge im Ölkeller · Hetzer · 153 |
| 31 · Die geliehene Hand | Kerbholz · Gericht | Doppeldamm | Durch die Mitte brechen oder außen umgehen | Brückendurchbruch am Südgleis · Speerwache · 153 |
| 32 · Die Tür zur See | Löschtrog · Gericht | Dreieck | Zum Scheitel locken und seitlich ausbrechen | Festungssturm im Säulenhof · Speerwache · 153 |
| 33 · Die roten Bojen | Messschnur · Apfelbäume | Geteilte Mauer | Fernkämpfer durch die Lücke überraschen | Boss mit Gefolge im Ölkeller · Speerwache · 153 |
| 34 · Maras Bierfleck | Messwand · Apfelbäume | Säulenfeld | Schützen von Säule zu Säule angehen | Brückendurchbruch am Südgleis · Grubengnom · 153 |
| 35 · Die einseitige Tür | Zapfensteg · Apfelbäume | Querbahnen | Nachrücker an den Enden abfangen | Festungssturm im Säulenhof · Knochenwache · 153 |
| 36 · Die zwei Ellen | Hochstein · Apfelbäume | Gabelung | Gefolge am langen Arm abtrennen | Boss mit Gefolge im Ölkeller · Hetzer · 153 |
| 37 · Die abgezogene Welle | Kupplungssteg · Maschinenhalle | Doppeldamm | Durch die Mitte brechen oder außen umgehen | Brückendurchbruch am Südgleis · Knochenwache · 153 |
| 38 · Vier freie Plätze | Kellenmulde · Maschinenhalle | Dreieck | Zum Scheitel locken und seitlich ausbrechen | Festungssturm im Säulenhof · Grubengnom · 153 |
| 39 · Das Lager der alten See | Rücklauf · Maschinenhalle | Offener Hof | Den Rücken an der Stirnseite decken | Boss mit Gefolge an der Lavarinne · Speerwache · 153 |
| 40 · Die letzte Speiche | Schichtbank · Maschinenhalle | Geteilte Mauer | Fernkämpfer durch die Lücke überraschen | Brückendurchbruch am Südgleis · Gratspieß · 153 |

Die [Geländeprobe](../tests/test_road_land.gd) scheiterte zunächst am
fehlenden Gelände. Sie prüft nun alle 47 Pläne bei drei Seeds und
die vier verschiedenen Grundrisse je Schicht. Die Metal-Probe bei
1280 × 800 umfasste beide Zoomstufen mit 1873 und 1874. Beim vierten
Stock einer Schicht fehlte das passende Material für die Bodenklappe.
Die Klappe nutzt jetzt wie die Halle das Material der Schicht.

### Spielprobe mit den neuen Vorhöfen

Die [Schachtprobe](../tests/shaft_play.gd) spielt jede Schicht bei 1873,
1874 und im Ersatzplan 2828 mit allen drei Klassen direkt und über die
Seitenkammern. Jeder Seed ergab 1.680 Kämpfe und 45.168 feste Gegner
auf den sechs Wegen durch alle 40 Ebenen. Die Probe lud den Spielstand
vor und nach dem Durchbruch und an den Werkstücken insgesamt 2.464,
2.463 und 2.465 Mal. Freiwillige Monstergruppen zählen hier nicht mit.
Die Zahlen unter „Schlussprobe“ beziehen sich auf die frühere Fassung.

Mit `-- waffen` nimmt der Pilger ab Ebene 29 Achills Speer mit. Der
Stoß trifft vor allem Gegner direkt vor ihm. Auf Ebene 30 kamen die
Hetzer an seinen Flanken durch. Mit dem anfänglichen Heilzauber bei
höchstens halbem Leben erreichte er die Torwache mit demselben Speer.
Die [Wiederholungsprobe](../tests/test_road_finale.gd) spielt diesen
Kampf mit den normalen Manakosten.
