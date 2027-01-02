# Klassen und Fähigkeiten

Mit **C** oder **Klasse** wechselst du im Dorf die Spielweise. Deine
Erfahrung und alle Gegenstände bleiben erhalten. Legst du die gefundene
Waffe ab, greift die Figur wieder zur Grundwaffe. Diese kannst du weder
verlieren noch verkaufen.

| Klasse | Leben | Grundwaffe | Tempo | Taktik |
| --- | ---: | --- | --- | --- |
| Pilger | 100 | Schwert | normal | Dränge Gegner zurück, bevor sie dich einkreisen. |
| Eisenwacht | 130 | Hammer | 10 % langsamer | Warte auf das Ausholen und unterbrich mehrere Gegner auf einmal. |
| Dornläufer | 84 | Pike | 20 % schneller | Lock Gegner zusammen. Schieße aus der Entfernung durch die Gruppe. |

Beim Klassenwechsel kommt die Grundfähigkeit der neuen Klasse auf den ersten Platz.
Der zweite Platz bleibt erhalten, sofern die neue Klasse die Fähigkeit kennt.
Andernfalls rückt ab Stufe 2 der Bannschlag nach.
Der **Eisenchor** kostet 45 Kraft und trifft rundum bis 2,6 m für je
20 Schaden. Er bricht laufende Angriffe ab und heilt einmalig bis zu
12 Leben. Der **Dornenfächer** kostet 40 Kraft und trifft in einem
60°-Kegel bis 6,5 m für je 24 Schaden. Deckung schützt. Ab Stufe 2
lernen alle dieselben weiteren Fähigkeiten.

Der [Klassentest](../tests/test_callings.gd) meldete zunächst die fehlende
Auswahl im Dorf. Er prüft im [lokalen Testlauf](../README.md) die Wahl,
Klassenwerte, Sichtlinien, Unterbrechung, Laden und den erneuten Versuch
nach einer Niederlage. Beide Klassen schaffen die erste Horde auch ohne
Käufe oder Spezialfähigkeiten. Eine zusätzliche lokale Stichprobe mit
[dem Testpilger](../tests/pilgrim.gd) führte jede Klasse mit 15 Seeds
bis zum Erzgießer und zurück. Alle 45 Wege gelangen ohne Kauf, Waffenwechsel
oder aktive Fähigkeiten. Nach jedem Raum wurde eine Kopie des Spielstands
als JSON geladen und die Klasse geprüft.

## Reifanker

Bring den Eisuhu nach Hause und sprich bei geschlossenem Tor mit Ivo.
Er bringt dir den Reifanker kostenlos bei. Lege ihn auf einen freien
Platz und wähle ihn aus. Mit Rechtsklick markierst du deinen
Standort für 20 Mana. Die
Schneeflocke bleibt drei Sekunden liegen. Der Ring um sie wird kürzer.
Klicke in dieser Zeit erneut mit der rechten Maustaste. Das geht
auch mit leerem Manavorrat.

Bis zu sieben Meter überbrückst du in einem Schritt. Der direkte Weg
und der Landepunkt müssen frei sein. Bei einer Blockade kannst du es bis
zum Ablauf erneut versuchen. Eine Pause hält den Countdown an. Bei Wellenende,
Tod und Neustart verfällt die Markierung.

Die Rückkehr beendet deinen Angriff und verwirft angeklickte Laufziele,
Funde, Türen und Hebel. Schaden, Beute und Wartezeiten bleiben erhalten.
Achte vor der Rückkehr auf Warnflächen und die Richtung gegnerischer Schläge.

### Spielprobe mit Seed 1873

In der stummen Spielszene bei 720 × 480 Pixeln mit Godot 4.8 und Metal
führte ein Laufweg im Frostchor um die mittlere Spalte. Die direkte
Rückkehr über vier Meter war gesperrt. Der Anker blieb noch 1,87 Sekunden
liegen. In der Glockenkammer setzte der Pilger nach dem ersten Hammerschlag
je einen Anker seitlich und in der späteren Schlagbahn. Bei 1,1 Sekunden
Restzeit gelang die Rückkehr jeweils mit 0 Mana. Nach dem zweiten Schlag
blieben seitlich 100 Leben und in der Bahn 56 Leben. In einem weiteren
Durchgang blieb der Warnkreis unter der Schneeflocke erkennbar. Der Treffer
im Kreis kostete ebenfalls 44 Leben.

## Die Fähigkeiten des Pilgers

Der Pilger beginnt mit dem normalen Angriff und **Wuchtstoß**. Klicke ein
Skelett an, um es anzugreifen. Sobald es in Reichweite ist, kannst du
zusätzlich auf **Wuchtstoß** klicken.

Bis zur sechsten Stufe gibt jeder gewonnene Raumkampf 100 Erfahrungspunkte
(EP). Damit lernst du jeweils eine weitere Fähigkeit. Nach dem ersten Sieg
ist der **Bannschlag** auf dem zweiten Platz einsatzbereit. Danach bleibt deine
Belegung bei jedem Aufstieg erhalten. Mit **K** belegst du beide Plätze
neu. Wählst du die andere aktive Fähigkeit, tauschen die Plätze. Auch im
Kampf hält die Auswahl die Zeit an. **K** oder **Esc** schließt das Menü.

| Stufe | Fähigkeit | Kraft | Reichweite | Wirkung |
| --- | --- | ---: | --- | --- |
| 1 | Wuchtstoß | 35 | 2,2 m | Eine Druckwelle drängt Gegner im 120°-Kegel zurück und verursacht je 28 Schaden. |
| 2 | Bannschlag | 30 | 3,2 m | Runen unterbrechen alle ausholenden Gegner für je 14 Schaden. |
| 3 | Wundsegen | 55 | Selbst | Stellt bis zu 40 Leben wieder her. |
| 4 | Klingenwurf | 35 | 5,2 m | Wirbelnde Klingen durchschneiden eine 1,1 m breite Reihe für je 20 Schaden. |
| 5 | Entzug | 55 | 1,8 m | Entzieht jedem Gegner bis zu 21 Leben und heilt dich insgesamt um höchstens 21. Ein Blutstropfen fliegt von jedem Ziel zu dir. |
| 6 | Urteil | 65 | 2,4 m | Der Geisterhammer trifft alle erschöpften Gegner für je 46 Schaden. |

Eisenchor und Entzug treffen alle Gegner in Reichweite mit freier Sicht,
auch wenn du gerade einen weiter entfernten Gegner anvisierst.
Bannschlag unterbricht alle sichtbaren Gegner, die innerhalb von 3,2 m
ausholen. Du kannst dein bisheriges Ziel weiter angreifen. Für ein normales
Urteil muss dein Ziel gerade erschöpft sein.
Jeder Einsatz kostet einmal Kraft, unabhängig von
der Zahl der Treffer. Hindernisse schützen auch die hinteren Reihen.

Vor jedem regulären Raumkampf hast du 100 Kraft. Pro Sekunde kommen bis zu 8 Kraft
zurück. Nach einem Einsatz wartest du drei Sekunden, auch wenn du die
Fähigkeit wechselst. Steht eine Wand im Weg, ist der Gegner zu weit
entfernt oder stimmt der Zeitpunkt nicht, behältst du deine Kraft und
kannst es sofort erneut versuchen. Der normale Angriff bleibt verfügbar.

## Knochenkegeln

Richte den Wuchtstoß längs einer Reihe aus. Selbst ein tödlich getroffenes
Skelett fliegt bis zu 2,5 m weit. Es reißt bis zu zwei weitere leichte
Gegner mit. Jeder von ihnen verliert 8 Leben, taumelt für 0,4 s und bricht
seinen Angriff ab. Trifft eine geschleuderte Wache auf eine Wand oder
Säule, verliert sie weitere 12 Leben. An einer Kluft endet der Stoß ohne
Aufprallschaden. Trolle, Hüter und der Erzgießer halten die Kette auf.

## Spezialisierungen

Öffne nach der regulären Heimkehr **K → Spezialisierung**. Die Wahl ist
für alle Klassen freiwillig und kostenlos. Sie belegt beide Plätze mit
den beiden passenden Fähigkeiten. Du kannst sie umlegen oder die
Spezialisierung im Dorf wieder abwählen. Die Plätze bleiben dabei belegt.

- **Blutzeichen ab Stufe 5.** Wirf die Klingen für 35 Kraft. Das Hauptziel
  trägt 2,5 Sekunden lang einen Tropfen. Geh auf 1,8 m heran und klicke
  auf **Entzug** für 55 Kraft. Entzug trifft dieses Ziel für 35 statt 21 Schaden.
  Die Heilung aus allen Treffern zusammen steigt auf höchstens 35 Leben.
  Hält dich ein Hindernis auf oder stirbt das Ziel, zählt ein anderer
  Gegner in deiner Nähe allein nicht für den Folgeangriff.
- **Nachsetzen ab Stufe 6.** Warte mit dem Bannschlag für 30 Kraft auf das
  Ausholen. Bannschlag markiert dein Ziel, wenn er es unterbricht, sonst
  den nächsten unterbrochenen Gegner. Gehe bis auf 2,4 m an das Kreuz heran.
  Während sich der Gegner erholt, hast du höchstens 1,2 Sekunden für
  **Urteil**. Der Schlag folgt der Markierung ohne zusätzlichen Klick
  und kostet 65 Kraft.

Beide Folgen überspringen die Wartezeit einmal. Danach gelten wieder volle
drei Sekunden. Die verbleibende Zeit am Ziel und der Hinweis **Jetzt!** an
der passenden Aktion helfen dir beim zweiten Einsatz.

### Spielprobe am Glockentor und in der Glockenkammer

In der stummen Spielszene mit Godot 4.8 und Metal bei 720 × 480 Pixeln
startete der Pilger auf Stufe 6 mit Bronzeklinge und Brustpanzer
(Seed 1873, 136 Leben). Die Auswahl erfolgte im Dorf per Klick. Die
Eingaben für die ersten beiden Angriffe wechselten zwischen Tastatur und
Maus. Die Werte zeigen den Stand direkt nach dem zweiten Einsatz.

| Hauptziel | Nachsetzen | Blutzeichen |
| --- | --- | --- |
| Speerwache am Glockentor | 72 auf 12 Leben. Der Bannschlag stoppte den Stoß. Der Pilger behielt 136 Leben. | 72 auf 17 Leben. Entzug traf auch den Grubengnom und heilte den Pilger von 110 auf 136. |
| Erzgießer | 210 auf 150 Leben. Nach der Unterbrechung bei 2,43 m musste der Pilger für Urteil noch einen Schritt machen. | 210 auf 155 Leben. Nach dem Hammertreffer stieg das Leben des Pilgers von 92 auf 127. |

Für Blutzeichen ging der Pilger nach dem ersten Gegentreffer auf 3,28 m
Abstand. Nach dem Wurf erreichte er in 0,30 Sekunden wieder 1,72 m und
setzte Entzug ein. Die Warnung des Grubengnoms lief während des Wurfs
weiter.

## Blutrausch

Besiegst du fünf Gegner mit höchstens drei Sekunden Abstand zwischen
zwei Siegen, schlägst du **15 % schneller** zu. Ab zehn Siegen sind es
insgesamt **30 %**. Jeder weitere Sieg erneuert den Balken über dem
Glockenwappen. Die Serie zählt auch Siege durch Magie, Fallen und den
Glockenklang während seines Nachhalls.

Das Tempo gilt ab dem nächsten normalen Hieb für Ausholen und Erholung.
Mit dem unveränderten Spalter sinkt der Abstand von 0,800 auf 0,696 und
dann 0,615 Sekunden. Konter, Schaden und Fähigkeiten bleiben gleich.
An der Wegscheide und im Ansturm zählen auch direkt aufeinanderfolgende
Gruppen zur selben Serie. Nach mehr als drei Sekunden ohne Sieg, bei
Niederlage oder beim Verlassen des Kampfplatzes endet sie. Menüs halten
die Zeit an. Im regulären Duell endet die Serie mit der Welle.

## Glockenklang

Acht Siege mit höchstens drei Sekunden Abstand füllen das Glockenwappen.
Solange die Glocke noch lädt, zeigt der Balken die verbleibende Zeit bis
zum nächsten nötigen Sieg. Eine volle Ladung hält bis zum Ende der Welle.
Doppelklicke rechts oder klicke auf das Glockenwappen. Der Schlag kostet keine Kraft.
Auch außerhalb eines Kampfes löst der Doppelklick nur die Glocke aus.
Ein einzelner Rechtsklick wirkt den gewählten Zauber nach 0,32 Sekunden.
Die Schallwelle breitet sich vom Standort des Pilgers in 1,15 Sekunden
über 14 Meter aus. Sie trifft auch hinter Säulen und verursacht pro Gegner
einmal 60 Schaden. Während des Nachhalls laden Siege die Glocke nicht auf.
Der Glockenklang verbraucht die Ladung und lässt deine Serie bestehen. Ein Neustart
beginnt bei null. Dieselbe Wache zählt auch nach einem Totenruf nur einmal.

| Siege in Folge | Reichweite | Schaden | Auslösung |
| --- | --- | --- | --- |
| 8 bis 24 | 14 m | 60 | Bei voller Ladung per Rechtsdoppelklick |
| 25 bis 49 | 16 m | 60 | Bei voller Ladung per Rechtsdoppelklick |
| Ab 50 | 18 m | 80 | Bei voller Ladung per Rechtsdoppelklick |
| Beim 100. Sieg | 22 m | 120 | Einmal automatisch, ersetzt den laufenden Nachhall |

Die Zahlen über dem Blutrausch zeigen die Stärke deines nächsten Schlags.
Während des großen Glockenschlags siehst du seine Reichweite und seinen
Schaden. Danach gelten wieder 18 m und 80 Schaden, solange die Serie hält.

## Parade und Konter

Sobald **F** über dem Pilger erscheint, drücke das Mausrad oder **F**. Dafür hast du die letzten 0,50 Sekunden vor dem
Treffer Zeit. Der Pilger dreht sich zum Angreifer und wehrt den Schlag
beim Kontakt ab. Er kontert automatisch oder lenkt den Pfeil zum Schützen
zurück. Beides kostet keine Kraft. Ein Konter verursacht das Anderthalbfache
des normalen Schadens, aufgerundet auf ganze Punkte.

Der umrahmte Abschnitt am Balkenende und der doppelte Ring um **F**
zeigen die letzten **0,12 Sekunden** an. Drückst du dann, erscheint beim
Abwehren **Perfekt!** und der Konter verursacht doppelten Schaden. Mit
der Startklinge sind das 30 statt 23 Punkte. Es zählt der Zeitpunkt des
Drückens. Ein unterbrochener Angriff gibt keinen Bonus für den nächsten.

Auch bei einer Pfeilsalve zeigt dir **F**, wann du einen Pfeil abwehren
kannst. Achte weiterhin auf die zweite Schussbahn.
Wenn zwei Gegner versetzt ausholen, gelten Hinweis und Taste dem frühesten
parierbaren Angriff, der dich an deiner Position treffen würde. Weichst du
seiner Bahn aus, kann die Anzeige zum zweiten Angreifer wechseln.
Für jeden Angriff, der dich treffen würde, hast du einen Parierversuch.
Hast du zu früh gedrückt, kannst du immer noch ausweichen. Ein Laufbefehl
oder der Wechsel zu einem anderen Ziel bricht die Parade ab. Bei Angriffen
ohne **F** hilft dir die [Übersicht der Wachen](gegner.md).

Jeder zweite Schlag der normalen Angriffsfolge nutzt die besondere Bewegung
deiner Waffe. Beim Kontern setzt du sie sofort ein und änderst im Nahkampf
auch deine Position, soweit Platz ist. Schwert und Axt treffen im vorderen
Halbkreis, Zweihänder und Schlagwaffen ringsum. Stangenwaffen durchstoßen
eine schmale Reihe. Der Dolch trifft mit schnellen Einzelstichen.
Zurückgelenkte Pfeile treffen nur den Schützen. Deckung schützt bei jedem Hieb.

Halte beim Angriff die linke Maustaste für eine Viererfolge aus Hieb,
Rückhand, Drehung und Waffenabschluss. Jeder erfolgreiche Schlag zählt
einmal, auch wenn er mehrere Gegner trifft. Ein Fehlschlag zählt nicht.
Nach drei Treffern verursacht der nächste Hieb doppelten Waffenschaden.
Konter und Fähigkeiten zählen separat. Beim Loslassen und beim Wechsel
der Waffe beginnt die nächste Folge von vorn. Bewege die Maus, um nach einem Sieg
die Richtung vorzugeben. Loslassen beendet den automatischen Zielwechsel.
Ein Bodenklick bricht den Angriff ab.

Der vierte Hieb und ein perfekter Konter ziehen einen breiteren Bogen.
Trifft der vierte Hieb mindestens drei Gegner direkt, fliegen vom Hauptziel
Staub und Splitter nach außen. Der Ausstoß verursacht keinen weiteren Schaden.
Die Zahlen zeigen den tatsächlichen Lebensverlust nach Schutz. Schnelle
Treffer auf dasselbe Ziel innerhalb von 0,12 Sekunden zählen zusammen.
Bis zu sechs Zahlen bleiben jeweils 0,6 Sekunden sichtbar.

| Waffen | Bewegung | Schritt beim Kontern |
| --- | --- | --- |
| Startklinge, Bronzeklinge, Zweihänder | Klingenwirbel | Mit einem kurzen Seitenschritt in den Hieb drehen. |
| Grabdolch | Tiefstich | An die Flanke treten und tief zustechen. |
| Handbeil, Doppelaxt, Spalter | Sichelhieb | Zur Gegenseite treten und die Schneide in einem weiten Bogen führen. |
| Schlägel, Glockenbrecher, Streitkolben | Sprungschlag | Nach vorn springen und von oben zuschlagen. |
| Eisenpike, Gruftgabel, Hellebarde | Fächerstoß | Mit einem Rückschritt Platz für die Spitze schaffen. |

## Frostformen

Nach dem Lesen des Frostbuchs findest du im Dorf unter **Fähigkeiten [K] →
Kampfzauber → Frostformen** drei Möglichkeiten. Das Tor muss geschlossen sein.
Wechsle nach jeder Heimkehr kostenlos. Du brauchst keine Erfahrungspunkte
und behältst deine Kraftfähigkeit. Fehlt ein gelernter Zauber auf der Leiste,
führt **Leiste belegen** direkt zur Platzwahl.

Der Frostschuss kostet immer 24 Mana. Die **Grundform** unterbricht das
Ausholen und trifft jeden Gegner höchstens einmal. Beide Varianten erhalten
diese Wirkung. Überlebende tragen eine gebrochene Raute. Ab dem ersten
Treffer hast du für alle markierten Ziele zusammen zwei Sekunden.
Ein einziger passender Folgeangriff verbraucht alle Marken. Ein neuer
Frostschuss, ein Wellenwechsel oder die Niederlage beendet die Frist ebenfalls.

- **Kalter Stahl** gibt beim direkten Waffentreffer auf ein markiertes
  Hauptziel bis zu 8 Mana zurück. Der Vorrat steigt höchstens auf 100 Mana.
  Streiftreffer, Brandschaden und Glockenklang lösen die Wirkung nicht aus.
- **Dampfschlag** braucht zusätzlich das Feuerballbuch. Triff ein markiertes
  Ziel direkt. Wird die Kugel abgefangen, zählt der Gegner, der sie abfängt.
  Außerhalb des Explosionsradius von 1,85 m bis einschließlich 4 m stößt
  der Druckring Hetzer und Grubengnome bis zu 2 m zurück. Der Ring verursacht
  keinen Schaden. Ausholende Gegner bleiben stehen. Deckung und Abgründe
  stoppen den Stoß.

### Spielprobe in der Glutgießerei

Bei Seed 1873 wurden beide Varianten in der stummen Spielszene mit Godot 4.8
und Metal bei 720 × 480 Pixeln geprüft. Die Wahl erfolgte im Dorf mit Tab
und Eingabe oder per Mausklick. Vor dem Vergleich wurden der Pilger, der
Vampir und ein nachgerückter Hetzer in beiden Durchgängen gleich platziert.

| Folgeangriff auf den markierten Vampir | Mana vorher | Nach Frostschuss | Danach |
| --- | ---: | ---: | ---: |
| Direkter Waffentreffer per Klick | 100 | 76 | 84 |
| Feuerball mit **7** und Rechtsklick | 100 | 76 | 64 |

Der Hetzer überlebte mit 12 Leben. Sein Abstand zum Einschlag stieg im
Treffertakt von 2,69 m auf 4,62 m. Er war im selben Takt noch auf den
Pilger zugelaufen. Der [Regeltest](../tests/test_magic.gd) prüft den
vollen Stoß über 2 m ohne Eigenbewegung.
