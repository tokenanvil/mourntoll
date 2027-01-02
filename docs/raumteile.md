# Raumteile des Gewölbes

## Maßstab und Aufbau

Eine Godot-Einheit entspricht einem Meter. Im [Grundriss](../game/room.gd)
sind die beiden Koordinaten X und Z der Szene. Y gibt die Höhe an. Der
Ursprung liegt in der Mitte der jeweiligen Halle. Ab Generator 3 hängen
die Abmessungen von der Aufgabe des Raums ab. Generator 11 verdreifacht
die rechteckige Grundfläche jedes Raums gegenüber dem vorigen Grundriss.
Pfeiler, Brunnen und Wasserflächen liegen innerhalb dieser Maße.

| Raum | Bisher | Neue Breite × Tiefe | Neue Fläche |
| --- | ---: | ---: | ---: |
| Eingang | 32 × 28 m | 56 × 48 m | 2.688 m² |
| Wegscheide | 28 × 24 m | 48 × 42 m | 2.016 m² |
| Glockenschacht und Glockentor | 36 × 28 m | 56 × 54 m | 3.024 m² |
| Grabkammer, Bogenhalle, Galerie, Kehre und Lichtkammer | 24 × 20 m | 40 × 36 m | 1.440 m² |
| Glockenkammer | 36 × 32 m | 64 × 54 m | 3.456 m² |
| Arena | 30 × 26 m | 52 × 45 m | 2.340 m² |

Auf den [Nebenpfaden](ebenen.md#nebenpfade) wächst eine Seite um die
Hälfte, die andere auf das Doppelte. Neue Ufer, Lücken und Pfeiler
säumen die Wege. Im [Schöpfwerk](ebenen.md#das-schöpfwerk) haben
Einstieg, Wehr, Maschinenraum und Rücksteg jeweils einen eigenen
[Grundriss](../game/mill.gd). Das Dorf behält seine Größe.

Die [Raumdarstellung](../art/crypt.gd) übernimmt Lage und Größe von
Säulen, Felsen, Öfen, Trennwänden und Durchgängen aus demselben Grundriss
wie die Wegsuche. Der [Hallenplan](../game/hall.gd) ergänzt die Pfeiler
der Seitenschiffe, Brunnen, Treppen und das Glockenjoch. An der Mitte jeder
verbundenen Außenwand bleiben zwei Meter offen. Der Klickpunkt liegt
60 Zentimeter vor der Schwelle. Die Steine dahinter zeigen die Richtung
zum Nachbarraum. Der Übergang erfolgt am Klickpunkt.

Auf der Wegscheide bleiben alle drei Türen und beide Brunnen erhalten.
Der [Hallentest](../tests/test_halls.gd) durchquert sie auf allen drei
Ebenen mit den Seeds 1873 bis 1904. Bei unverändertem Lauftempo und
60 Physikschritten pro Sekunde ergeben sich für die 96 Wege vom Eingang
zum Ausgang folgende Zeiten.

| Generator | Wegscheide | Median | Längster Weg |
| --- | ---: | ---: | ---: |
| 3 | 40 × 32 m | 4,63 s | 7,27 s |
| 10 | 28 × 24 m | 3,37 s | 4,98 s |
| 11 | 48 × 42 m | 5,83 s | 8,80 s |

Mit dem Mausrad lässt sich die ganze Halle überblicken. Die äußersten
Ecken bleiben zwischen Gegneranzeige und Aktionsleiste sichtbar. Die
Kampfansicht behält ihren Maßstab. Wenn du am Schacht die Wache noch
nicht siehst, zeigt der Pfeil am Lebensbalken ihre Richtung an. Klicke
auf den Balken, um sie anzugreifen.

An den kamerafernen Mauern stehen die hohen Bauten. Vorne lassen niedrige
Sockel den Blick auf die Wege frei. Verdeckt ein Hindernis eine Figur,
einen Fund oder das Laufziel, blendet der Aufbau in 0,12 Sekunden aus.
Der Sockel zeigt weiterhin den gesperrten Bereich. Bei freier Sicht
kehrt der Aufbau in 0,22 Sekunden zurück. Die Pause hält den Übergang an.

Feuerschalen rahmen die Durchgänge ein. Sieben Stufen mit je zwölf
Zentimetern Höhe führen von allen Seiten auf das Torpodest. Kerzen säumen
den Rückweg, zwei Feuer markieren den Abstieg. Die Figur und der
[Beutebeutel](../art/pouch.gd) stehen auf der Höhe des jeweiligen Tritts.
Die [Markierungen](../art/stairs.gdshaderinc) folgen den Stufenkanten.
Die Beutel erkennt man am gebundenen Hals und zwei hellen Rauten.

## Gewundene Gänge

Ab Generator 13 führen die Türen der Gewölbe und des zweiten Schachts
in [versetzte Mauergänge](../game/cloister.gd). Zwischen den 1,40 m
starken Mauern bleiben 3,80 m frei. An der ersten Tür führen fünf
Stufen je 12 cm hoch und wieder hinunter. Die Stufen sind auch von der
Seite begehbar. Die große Wegscheide behält ihre sechs Bezirke samt
Hochweg. Die Nebenpfade behalten ihre Ufer und Stege.

Die [Blender-Modelle](blender/cloister.jpg) zeigen die Ausläufe des
Brunnens, das Maßwerk der Mauerkronen, den Glockenschrein der Vorkrypta,
die Lore des Salzstollens und den Gusstiegel der Glutgießerei. Der
[Aufbau im Spiel](../art/cloister.gd) ergänzt beide Wasserflächen und
die bewegten Strahlen. Bei verdeckter Sicht weicht nur das betroffene
Mauerstück. Sowohl die Deckung als auch die Stufen bleiben wirksam.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/cloister.py -- --preview
```

## Spuren des Verfalls

Die [4K-Galerie mit Vorher-Nachher-Vergleich](galerien/Verfall/Vergleich.html)
zeigt je zwei Stellen in den Eingangshallen von Vorkrypta, Salzstollen
und Glutgießerei. Für jedes Bildpaar stehen Pilger und Kamera an denselben
Positionen wie im Vergleichsstand `0b840cb`. Die Aufnahmen stammen aus
der Spielszene mit Seed 1873, näher gesetzter Kamera und ausgeblendetem
HUD (Godot 4.8, Metal, 3840 × 2160 Pixel, vierfaches MSAA).

In der Krypta wächst Moos zwischen ausgebrochenen Platten. Unter den
beschädigten Gesimsen liegen schwere Steine. Im Stollen hängen schiefe
Bretter und leere Laternenkäfige zwischen den Stützen. In der Gießerei
rosten die Bodenplatten, einzelne Öfen sind kalt und ihre Gitter gebrochen.
Die [Risse](../art/decay.gdshaderinc) laufen über Fugen hinweg. Ihre
[Textur](../art/fissures.png) lässt sich im Projektstamm mit
`godot --headless --script tools/fissures.gd` neu erzeugen.

An jeder der beiden hohen Wände brennt eine von zwei Feuerschalen.
Schiefe Halter drehen sich um ihren Bolzen. Kalte Schalen behalten ihre
Rußspur und werfen beim Treffer keine Funken. Die Feuer an Durchgängen
und Treppen bleiben Wegzeichen. Auf Ebene 39 des zweiten Schachts
erlöschen auch diese Feuer. Ein eigener Zufallsgenerator bestimmt aus
dem Raum-Seed die Schäden, [Spinnweben](../art/cobweb.gd) und
[Splitter](../art/rubble.gd). Bei der Rückkehr liegen sie wieder
an denselben Stellen. Der Grundriss und die Laufwege bleiben erhalten.

Der [Szenentest](../tests/test_decay.gd) prüft unter anderem die Lichtquellen,
die Wiederkehr und die Höhe der Splitter unter dem Standring. Der
[Architekturtest](../tests/test_architecture.gd) prüft die Mauerkanten und
den Sitz der Laternen am Seil. Bei der Sichtprüfung mit HUD in 1280 × 800
blieben die Ziele und Stufen in allen drei Eingangshallen erkennbar.

## Spuren des Kampfes

Zwischen den Pfeilern stehen bis zu 16 [zerstörbare Gegenstände](../art/breakables.gd).
Fässer zerfallen in Dauben und Eisenreifen, Kisten in einzelne Bretter.
Auch die Fässer vor der Stollenwand und im Dorf lassen sich per Klick
zerschlagen. Die [Beute](beute.md#kisten-und-fässer) wird pro Behälter
einmal vergeben. Zerstörte Behälter bleiben beim erneuten Betreten fort.
Von den Grabsteinen brechen Steinlagen ab. Aus den Knochenhaufen fliegen
Schädel und Knochen. Die Teile bleiben bis zum Verlassen des Raums liegen.
Ein Beutel hat an seinem Ablageort Vorrang. Die Wege bleiben frei.
Pro Raum bleiben die Überreste der letzten 32 zerfallenen Skelette liegen.

Gewöhnliche Treffer wirken nur auf Gegenstände mit freier Sicht zum
Trefferort. Die Welle des [Glockenklangs](faehigkeiten.md#glockenklang)
erreicht auch die andere Seite einer Mauer. Schläge an Pfeilern lösen
Splitter, bei Feuerschalen wirbeln Funken auf. Das Mauerwerk bleibt als
Deckung erhalten. Im [Szenentest](../tests/test_breakables.gd) werden
auch alte Grundrisse, Treppen, Pause und Raumwechsel geprüft.

## Seitenschiffe

Die [Seitenschiffe](../art/gallery.gd) tragen Steinbögen, Grubenholz oder
Eisenträger mit Hängelampen. Zwischen gebrochenen Pfeilern und Bannern
zieht [Bodennebel](../art/mist.gdshader) über den Stein. Unter dem
[Brunnenaufbau](../art/wellhead.gd) breiten sich [Wasserringe](../art/blackwater.gdshader) aus.
Die Wegscheide hat zwei Ziehbrunnen, die übrigen Hallen jeweils einen.
Ab Generator 13 kommen in freien Nischen die zweistufigen Brunnen hinzu.
Der Schacht versperrt den Weg und schützt vor Angriffen.

## Motive der Ebenen

| Ebene | Architektur | Boden |
| --- | --- | --- |
| Vorkrypta | Geflügelte Trauernde auf dem [Steinsarg](../art/tomb.gd), Grabnischen und vergitterte Arkaden | Abgetretene Steinplatten, Wachsreste, Messingring und ausgefranste Läufer |
| Salzstollen | [Salzlore](../art/mine.gd) mit Spitzhacke, gebrochene Felswände, Grubenholz und Seillampen | Salzkrusten, Geröll und Gleise zwischen den Felsinseln |
| Glutgießerei | [Kipptiegel](../art/foundry.gd) mit Handrad und fließender Schmelze, Ofenrohre und Feuer hinter Rosten | Genietete Randplatten, Ölflecken und Gussrinnen unter begehbaren Rosten |

In den großen Hallen unterscheidet sich schon der Umriss am Treppentor.
In der Vorkrypta steht ein Rundbogen, im Salzstollen ein verstrebter
Türstock aus Eiche und in der Glutgießerei ein gekantetes Eisentor.
Die sieben Stufen und die Schwellen bleiben an ihren bisherigen Orten.

Am Wasser erzählen die Aufbauten, wofür die Hallen genutzt wurden.
In der Vorkrypta stehen zwei beschädigte Grabplatten vor einem Kreuz mit
Messingreif. Viele Hände haben den Beckenrand glatt gerieben. Über der
Sole hängt eine beladene Mulde an der Seilscheibe. Salz wächst über
den Rand und bricht in hellen Tafeln ab. In der Gießerei hängt eine
gesprungene Glockenform zwischen zwei verrußten Abzügen über dem
Kühlwasser. Die niedrigen Pfeilersockel tragen kleinere Kreuze,
Salzstufen oder Abzüge. Sie helfen bei der Orientierung, wenn die
Kamera den Brunnen ausblendet.

Die Einlagen liegen flach unter den Lauf- und Angriffsmarkierungen.
Vier Grundrisse je Ebene bestimmen die Laufwege. Ab Generator 4 gibt es
pro Grundriss drei Anordnungen der Deckung. In der Glockenkammer bleiben
alle Standorte gleich. Begonnene Abstiege
behalten die [Geometrie ihrer Generatorversion](spielstand.md).
Am letzten Ausgang hängt
über der Treppe eine [Glocke](../art/bell.gd) am Joch. In der Glockenkammer
schwingen Flanke, Schlagring und Krone gemeinsam. Der Klöppel pendelt separat.

Der [Oberflächenshader](../art/masonry.gdshaderinc) nutzt eine einmal pro Prozess
erzeugte Körnung und einen Atlas mit Kalkstein, Salzgestein, Eisen und Eiche.
Die [Steine](../art/ashlar.gd) haben abgeschrägte Kanten. Relief und
Rauheit folgen den Poren, Rissen und Ablagerungen des Materials.
An abgenutzten und feuchten Stellen reflektiert der Boden das Licht stärker.
Die [Flammen](../art/flame.gdshader) flackern in zwei übereinander aufsteigenden
Schichten. Ein kühles Licht folgt dem Pilger. In diesem Licht werfen
nur die Figuren Schatten, damit Mauern neben dem Pilger ihn nicht
verdunkeln. Mit einem verdeckenden Aufbau
verschwindet dessen eigenes Licht. Die Beleuchtung hebt keinen Weg zum nächsten Raum hervor.
Weiche Kontaktschatten folgen der Tritthöhe des Pilgers und der zwölf
nächsten Gegner im Gewölbe. Auf den Nebenpfaden genügen zwei Gegner.
Beutel lösen nur die Sichtfreigabe aus. Nach oben gewandte
Metallkanten fangen mehr vom kühlen Streiflicht ein.
Ein schmaler Lichtkegel in den großen Hallen hebt beim Ausholen die
Figur hervor, deren Angriff die Warnung zeigt. Er trifft nur die Ebene
der Figuren. Bei gedämpftem Kampflicht entfällt dieser Kegel. Die
Bodenzeichen und die Hinweise im HUD bleiben erhalten.

In der Vorkrypta liegen die Steinplatten in versetzten Reihen. Über den
Bögen verläuft ein Zahnfries mit dem Glockensiegel. Warmes Feuer markiert
die Durchgänge. Beim Herauszoomen wird die ganze Halle heller, damit du
auch die entfernten Wege erkennen kannst. Auf den offenen Nebenpfaden
bleibt mehr Streulicht. Im Dorf gilt wieder die Tagesbeleuchtung.

Die [Zauber](../art/spell_effects.gd) teilen sich bis zu drei Lichtkegel.
Der Schein folgt dem Feuerball, den Spitzen der Eisäste oder den Flanken
der Flammenwand. Beim Eintritt in die Glockenkammer fällt Licht vom Joch
auf den Erzgießer. Jeder Glockenschlag hellt die Umgebung kurz auf.
Mit gedämpftem Kampflicht bleibt dieses Licht konstant und die Zauber
beleuchten den Boden schwächer. Die [Szenenprüfung](../tests/test_atmosphere.gd)
prüft auch den Wechsel zurück ins Dorf.

## Blender-Modelle der Gewölbe

Der [Raumplan](../game/hall.gd) bestimmt die Laufwege. Die Modelle sitzen
auf den vorhandenen Sockeln und Stufen. Die folgende Übersicht nennt
zehn Stellen, an denen sich die Gestaltung im Spiel prüfen lässt.

| Motiv | Sichtbare Details |
| --- | --- |
| [Treppentore](../tools/portals.py) | Fensterrose, Förderrad oder Glutgitter und dazu passende Beläge auf den sieben Stufen |
| [Arkaden](../tools/halls.py) | Bogensteine mit Messingkante, gefaltete Wappen und [Lichtkegel](../art/light_shaft.gdshader) unter den Laternen |
| [Grabmal](../tools/burial.py) | Zweifarbige Strahlen im Boden, gefasster Sarg und ein Lichtsaum an jedem Docht |
| [Gedenkbrunnen](../tools/wells.py) | Kreuz im Strahlenkranz, eingelassene Steine und [Wasserringe](../art/blackwater.gdshader) |
| [Salzförderung](../art/wellhead.gd) | Seilführung, Rad und Mulde über der Sole |
| [Salzbruch](../tools/mining.py) | Helle Kristallkanten, Grubenlampe am Wagen und beschlagene Schwellen |
| [Kühlbecken](../tools/wells.py) | Gesprungene Gussform, Manometer und zwei gerippte Abzüge |
| [Schmelzofen](../tools/casting.py) | Glut hinter gekrümmten Streben und [Funken über dem Rost](../art/updraft.gdshader) |
| [Kippvorrichtung](../art/foundry.gd) | Zahnkranz, Handkurbel, gefasste Pfanne und Gussstrahl |
| [Glockenkammer](../tools/bells.py) | Bronzeanker am Joch und ein Relief, das den Sprung im Glockenmantel frei lässt |

[Die Galerie](../art/gallery.gd) nutzt die vorhandenen Lampenpositionen.
Staub, Kerzenschein und Funken verbrauchen keine weiteren Punktlichter.
Verdeckt ein Aufbau die Figur, blenden auch seine Lichteffekte aus.
Die Brunnen spiegeln die Farben ihrer Aufbauten über ein animiertes
Muster. Die [Szenentests](../tests/test_vault_art.gd) prüfen unter anderem
die Höhe der Stufenbeläge, die Lage der Lichtquellen und das Ausblenden.

### Runde Gegenstände

Die [Blender-Bauteile](../tools/vault.py) bestimmen die Segmentzahl aus dem
Radius. Für einen Kreis mit Radius `r` und `n` Seiten beträgt der größte
Abstand zwischen Sehne und Kreisbogen `r × (1 − cos(π/n))`. Beim Modellieren
gilt ein Zielwert von höchstens 0,7 mm. Die [Konturtests](../tests/test_rounds.gd)
messen an ausgewählten Querschnitten der importierten Spielmodelle mit
0,85 mm Toleranz. Gemessen wird in den lokalen Koordinaten des Netzes.

Die Rundung steckt in der Geometrie. Die [Werkstatt](../tools/workshop.py)
glättet zusätzlich den Mantel und lässt die Deckflächen eben. Die
[Dauben](../tools/barrels.py) behalten ihre Wölbung als einzelne Bruchstücke.
Schilde, Flaschen, Räder und die runden Einlagen im Dorf verwenden dieselbe
Berechnung. Die [Lore](../art/mine.gd) gleicht die Streckung ihres Sockels
für Räder und Grubenlampe aus. Dasselbe gilt für die Kippvorrichtung.

Im Projektordner lassen sich die 19 betroffenen Bibliotheken mit Blender
5.3.1 neu erzeugen. Das Skript für die Knochen verwendet dazu das bereits
vorhandene [Skelett](../art/skeleton.glb).

```sh
for kit in barrels bells burial casting fixtures gates halls mining riddles wells \
           square chapel mill waterfront vesture guard_gear drops ossuary shrines
do
  blender -b --factory-startup --threads 4 --python-exit-code 1 \
    --python "tools/$kit.py" || exit 1
done
```

Danach [Godot-Import und Tests](../README.md#lokal-starten-und-testen)
wiederholen. Für den Sichtvergleich zeigt Seed 1873 in den Eingangshallen
die drei Brunnen und Treppentore. Mit dem Mausrad zwischen Nahansicht und
Hallenübersicht wechseln und die Figur hinter eine Säule führen.

## Quellen und Prüfung

Der [Projektimport](../README.md) genügt zum Spielen und Testen.
Godot baut die [Rückwände](../art/architecture.gd), die [Gegenstände am Rand](../art/relics.gd)
und die übrigen Raumteile aus eigenen Skripten auf. Der Raum-Seed bestimmt
die Plattenfolge, die Ablagerungen und das Geröll.

In der Vorkrypta zeichnen je zwei Dreiecke die Oberseite jeder Bodenplatte.
Die Platten teilen sich je acht mal acht Meter einen Zeichenaufruf. Der
[Schiefer](../art/slate.gdshader) und das Dorfpflaster nutzen denselben
[Shader für nassen Stein](../art/wet_stone.gdshaderinc). Er berechnet die
Reflexe aus Lichtrichtung, Blickwinkel und der Oberfläche der Steine.
Die [Kerzenspiegelungen](../art/lamplight.gd) liegen auf dem Boden oder
dem erhöhten Torpodest und blenden mit den Leuchtern aus. Der
[Grafiktest](../tests/test_gilding.gd) prüft das Podest, die Gruppierung
der Platten und den Wechsel in andere Tiefen.

Der [Materialatlas](../art/surfaces.png) entstand mit dem integrierten
Werkzeug OpenAI Imagegen für Mourntoll, ohne Bildvorlage. Die
[Grabfigur](../art/mourner.glb) wurde mit einem eigenen
[Blender-Skript](../tools/mourner.py) modelliert. Es erzeugt das Netz
und die Farbwerte der Oberflächen. Beide Dateien liegen mitsamt den
Godot-Importvorgaben im Repository. Das Spiel benötigt keine Verbindung
zu einem Bilderdienst. Zur erneuten Erzeugung der GLB-Datei im Projektordner
mit Blender 5.3.1 genügt folgender Aufruf.

```sh
blender -b --factory-startup --python-exit-code 1 --python tools/mourner.py
```

Danach den Godot-Import wiederholen. Der [Materialtest](../tests/test_materials.gd)
prüft die Kanten der Steine, die Schattenebenen und die Ausdehnung der
Grabfigur einschließlich ihrer Flügel.

Der [Geometrietest](../tests/test_crypt.gd) tastet die Steine an allen vier
Wänden ab und prüft freie Sicht, Stufen und Beutel beim Raumwechsel. Im
lokalen Grafiktest mit Godot 4.8 und Metal auf dem M2 Pro erreichte die
Figur in vier Raumvarianten zehn Türziele und beide Treppen. Die Wege
wurden im isolierten Aufbau mit 60 Simulationsschritten pro Sekunde
abgelaufen. Anhand der Bilder wurden die vordere Ecke geschlossen und
die Bögen neben den Durchgängen abgestützt. Der zweite Durchlauf zeigte
die Figur an allen vier Türseiten und auf beiden Treppen.

### Dreifache Grundfläche mit Generator 11

Im Metal-Fenster bei 1280 × 800 wurden die Übersicht, die Warnkreise
bei laufendem Pilger, der Weg zum Schacht und die beiden Ufer in der
Wehrvorschau geprüft. Im [Vollbildtest](../tests/measure_macos.py)
erreichte der lokale macOS-Export auf einem M2 Pro bei 3456 × 2168
Pixeln mit Seed 1873 sowohl in der Eingangshalle als auch im Kampf
60,0 FPS. Die GPU-Zeit pro Bild lag in diesen beiden viersekündigen
Abschnitten bei 10,22 und 11,46 ms. Raumwechsel und Ladezeiten sind
in diesen Werten nicht enthalten.

### Erster Vergleich der Architektur in #27

Auf dem M2 Pro mit Godot 4.8, Metal und 1280 × 800 wurden der Eingang
(Seed 13) und der Ausgang (Seed 42) aller drei Ebenen mit dem Stand
`f4e8448` verglichen. Die Kamera blieb gleich. Für die Sichtprobe entstand
je Raum eine Aufnahme ohne HUD, zusätzlich in Graustufen.

Für die Messung mit eingeblendetem HUD und deaktiviertem VSync griff der
Pilger von (0,55 m, 0,20 m) das erste Ziel bei (1,70 m, −1,15 m) an.
Im Stollen liegt jetzt ein Fels an dieser Stelle. Dort startete der
Pilger in beiden Durchläufen bei (0,25 m, −3,55 m) und griff das Ziel
bei (1,04 m, −4,94 m) an.
Nach 14 Bildern wurden 180 aufeinanderfolgende Zeitabstände zwischen
`RenderingServer.frame_post_draw` erfasst. Die Simulation lief in Echtzeit
ohne `--fixed-fps`. Die Tabelle zeigt das 95. Perzentil in Millisekunden.

| Ebene | Eingang vorher | Eingang nachher | Ausgang vorher | Ausgang nachher |
| --- | ---: | ---: | ---: | ---: |
| Vorkrypta | 13,88 | 14,11 | 13,21 | 13,82 |
| Salzstollen | 13,45 | 13,39 | 13,57 | 12,46 |
| Glutgießerei | 13,43 | 10,95 | 12,77 | 14,02 |

Je nach Raum lagen nach dem Umbau 176 bis 179 von 180 Bildern bei
höchstens 16,7 ms. Damit erreichten alle sechs Stichproben auf diesem Mac
das Ziel von 95 %.

Im nativen Vollbild des MacBook Pro mit 3456 × 2168 Pixeln blieben in
denselben sechs Kampfszenen alle 1080 gemessenen Bildabstände unter
16,7 ms. Das 95. Perzentil lag je nach Szene zwischen 4,46 und 6,82 ms.
Die kurzen Messungen beschreiben diese Kämpfe ohne VSync. Sie treffen
keine Aussage über die Bildrate bei längeren Spielsitzungen.

Die erste Sichtprobe in Graustufen zeigte zu ähnliche Räume. Auch nach einer
Änderung der Grundrisse wirkten sie auf die Testperson wie Gruft oder Höhle.
Daraufhin bekamen die Ebenen jeweils einen eigenen Aufbau mit Grabkreuz,
Lore oder Gusstiegel und eine überarbeitete Beleuchtung. Auch beim dritten
Versuch konnte die Testperson die sechs unbeschrifteten Graustufenbilder
nicht zuordnen.

### Zweiter Vergleich mit neuen Modellen und Materialien

Der Vergleich mit `ad3dca9` nutzt dieselben Positionen, Seeds, Auflösungen
und Messintervalle. Im Gewölbe blickt die Kamera nun unter einem Winkel
von 30 Grad auf den Boden. Im Dorf bleibt der bisherige Winkel erhalten.
Für die sechs Bildpaare bei 1280 × 800 wurde auch der alte Stand in
einer separaten Kopie mit 30 Grad aufgenommen. Die Zeitmessungen nutzen
jeweils den regulären Kamerawinkel der beiden Versionen.

Die Tabelle zeigt das 95. Perzentil der Bildzeiten in Millisekunden
bei 1280 × 800 und den Anteil bis einschließlich 16,7 ms nach dem Umbau.

| Ebene | Seed | Vorher | Nachher | Im Zeitbudget |
| --- | ---: | ---: | ---: | ---: |
| Vorkrypta | 13 | 13,48 | 13,17 | 178/180 |
| Vorkrypta | 42 | 8,52 | 13,10 | 179/180 |
| Salzstollen | 13 | 13,59 | 10,71 | 178/180 |
| Salzstollen | 42 | 8,50 | 13,74 | 178/180 |
| Glutgießerei | 13 | 8,47 | 13,61 | 178/180 |
| Glutgießerei | 42 | 8,54 | 13,47 | 176/180 |

Alle sechs Stichproben auf dem M2 Pro erfüllen die Grenze von 95 %.
Bei 3456 × 2168 im Vollbild lagen alle 1080 Zeitabstände unter
16,7 ms, das 95. Perzentil je nach Szene zwischen 5,83 und 6,67 ms.
Bei einer zusätzlichen Sichtprobe blieben im Titelbild, im Dorf, beim
Angriff, im Inventar und im Pausenmenü alle sichtbaren Schaltflächen
innerhalb des Bildschirms.

Die neue Sichtprobe umfasst die sechs Räume in Graustufen ohne HUD.
Die Zuordnung aller sechs Bilder durch eine Testperson steht noch aus.

### Kampf mit Blender-Figuren

Die [neuen Figuren](gegner.md#herkunft-und-prüfung) wurden im gleichen
Aufbau mit `4cc5583` verglichen. Die Kamera, die Kampfregeln und die
Positionen blieben unverändert. Die Zeitwerte sind das 95. Perzentil in
Millisekunden bei 1280 × 800 auf dem M2 Pro.

| Ebene | Seed | Vorher | Nachher | Bis 16,7 ms nachher |
| --- | ---: | ---: | ---: | ---: |
| Vorkrypta | 13 | 12,78 | 12,90 | 178/180 |
| Vorkrypta | 42 | 13,54 | 13,27 | 179/180 |
| Salzstollen | 13 | 13,32 | 13,11 | 179/180 |
| Salzstollen | 42 | 13,64 | 11,01 | 178/180 |
| Glutgießerei | 13 | 13,37 | 11,15 | 178/180 |
| Glutgießerei | 42 | 13,39 | 13,96 | 176/180 |

Im Vollbild mit 3456 × 2168 lagen alle 1080 Zeitabstände unter 16,7 ms.
Das 95. Perzentil lag je nach Szene zwischen 5,87 und 6,76 ms.
Die Stichprobe misst Abstände zwischen gerenderten Bildern ohne VSync.
Sie sagt nichts über die Bildwiederholrate des Displays aus.

### Kampfbewegungen

Nach der Überarbeitung der [Angriffe](gegner.md#herkunft-und-prüfung)
erfüllten alle sechs Szenen mit denselben Seeds und Kameras auf dem
M2 Pro erneut die Vorgabe. Bei 1280 × 800 lagen je Szene mindestens
178 von 180 Bildabständen bei höchstens 16,7 ms. Das 95. Perzentil lag
zwischen 10,64 und 14,03 ms. Bei 3456 × 2168 im Vollbild blieben alle
1080 Bildabstände unter der Grenze, das 95. Perzentil lag je nach
Szene zwischen 5,87 und 6,77 ms.

### Große Hallen mit Generator 3

Der [Hallentest](../tests/test_halls.gd) prüft in allen 13 Räumen die
Seitenschiffe, Hindernisse und Wege zu den Schwellen. In der alten Fassung
schlugen 60 Prüfungen fehl. Die [Wegeprüfung](../tests/test_dungeon.gd)
umfasst 128 Seeds auf drei Ebenen und den Ersatzplan für Seed 2828.
Der [Szenentest](../tests/test_scene.gd) klickt bei drei Fenstergrößen
alle sieben Stufen an. Der [Speichertest](../tests/test_save.gd) prüft
auch einen Fund zwölf Meter östlich der Raummitte. Dieser Ort gehört
ab Generator 3 zur begehbaren Fläche.

Beim lokalen Lauf mit Godot 4.8 bestanden alle 3.666 Prüfungen aus
`tests/run.gd`. Eine prozentuale Codeabdeckung erfasst der Testläufer
nicht. Der macOS-Export bestand `sh tests/check_macos.sh` mit Seed 13
bis zur Rückkehr ins Dorf und mit Seed 42 bis zum ersten Sieg.

Die Sichtprüfung mit Metal auf dem M2 Pro zeigte zunächst einen
zu dichten Bodennebel und einen schwebenden Warnkreis am Treppenrand.
Nach der Korrektur blieben die Steinplatten sichtbar und die Warnung
folgte den Stufen bis zum Boden. In neun Stichproben mit Seed 1873
wurden Eingang und Ausgang im Kampf sowie die Wegscheide in der
Übersicht geprüft. Nach 20 Bildern Vorlauf wurden je 180 Bildabstände
ohne VSync gemessen. Das 95. Perzentil lag bei 1280 × 800 zwischen
11,49 und 13,76 ms, bei 3456 × 1922 im Fenster zwischen 11,11 und
15,21 ms. Die Messung erfasst keine Ladezeiten.

### Hallenvergleich in #27 mit Generator 6

Alle neuen Bauteile stammen aus eigenen Skripten. Die Spielkamera und
der Grundriss sind gegenüber `ee7aa09` unverändert. Für jede Ebene
wurde der Pilger im Eingang mit Startseed 13 bei (−3,70 m, 2,40 m)
und im Ausgang mit Startseed 42 bei (0 m, 1,80 m) platziert. Jeweils
vor dem Kampf entstand ein Bild ohne HUD, zusätzlich in Graustufen.
Die sechs anonymisierten Graustufenbilder sind für eine Zuordnung durch
eine Testperson vorbereitet. Diese Prüfung steht noch aus.

Die Kampfmessung lief auf demselben M2 Pro mit Godot 4.8, Metal,
1280 × 800 im Fenster, stummem Ton und eingeblendetem HUD. Nach dem
Angriff auf das erste Ziel und 24 Bildern Vorlauf wurden je Raum 180
aufeinanderfolgende Abstände zwischen `RenderingServer.frame_post_draw`
gemessen. VSync und Bildratenlimit waren ausgeschaltet. Die Simulation
lief in Echtzeit. Die Tabelle zeigt das 95. Perzentil in Millisekunden
und in Klammern die Zahl der Bilder bis einschließlich 16,7 ms.

| Ebene | Seed | Vorher | Nachher | Wiederholung |
| --- | ---: | ---: | ---: | ---: |
| Vorkrypta | 13 | 12,07 (180) | 8,33 (179) | 12,61 (179) |
| Vorkrypta | 42 | 10,94 (179) | 10,05 (179) | 10,67 (180) |
| Salzstollen | 13 | 13,28 (180) | 13,16 (177) | 9,68 (178) |
| Salzstollen | 42 | 13,19 (180) | 13,78 (174) | 11,99 (180) |
| Glutgießerei | 13 | 13,06 (179) | 12,69 (180) | 12,19 (180) |
| Glutgießerei | 42 | 12,73 (180) | 12,97 (178) | 12,51 (180) |

In beiden Durchläufen nach dem Umbau lagen pro Raum mindestens 174 von
180 Bildern (96,7 %) im Zeitbudget. Der erste Nachher-Lauf überschnitt
sich mit einem Test ohne Grafik. Beim zweiten waren kurze parallele
Import- und Testarbeiten möglich. Die Messung belegt für diese
Stichproben die Einhaltung des Zeitbudgets. Kleine Zeitunterschiede
zwischen den Fassungen lassen sich daraus nicht sicher ableiten.

Der [Raumtest](../tests/test_room.gd) prüft in beiden Räumen pro Ebene
bei beiden Seeds den Weg zur Treppe, die Deckung und den Durchgang am
Brunnen. Der [Geometrietest](../tests/test_crypt.gd) kontrolliert die
Silhouetten, das Ausblenden der Aufbauten, die Wiederholbarkeit und das
Angriffslicht. Eine zusätzliche lokale Probe mit den Seeds 0 bis 1023
bestätigte für alle drei Motive, dass auch die äußersten Teile der
Brunnen und der niedrigen Stützen innerhalb der Sichtprüfung liegen.

### Lastmessung im nativen Vollbild

Die Ausgabe ist auf 60 Bilder pro Sekunde begrenzt. Die Simulation läuft
weiter mit 60 Schritten pro Sekunde. Auflösung, vierfache Kantenglättung,
Modelle, Schatten und Effekte bleiben erhalten. Statische Steine sind in
Abschnitte von vier mal vier Metern gruppiert. So kann der Renderer entfernte
Lichter für den jeweiligen Abschnitt ausschließen. Nur ausblendbare Aufbauten
und Bäume prüfen je Bildpunkt, ob sie den Blick freigeben müssen.

Der [Messlauf für macOS](../tests/measure_macos.py) verwendet Python 3 mit
der Standardbibliothek. Er kopiert jeden Release-Export in ein eigenes
temporäres Verzeichnis und lädt dort die [Spielsequenz](../tests/measure.gd)
mit einem leeren Benutzerprofil und stummer Audioausgabe. Zwei Exporte
lassen sich vom Projektverzeichnis aus vergleichen.

```sh
python3 tests/measure_macos.py /Pfad/zur/Referenz/Mourntoll.app
python3 tests/measure_macos.py /Pfad/zur/Optimierung/Mourntoll.app
```

Das Fenster während des Laufs sichtbar lassen und keine Eingaben machen.
Die Sequenz beginnt mit Seed 1873 auf dem Titelbild, öffnet das Dorf,
betritt die Eingangshalle, greift das erste Ziel an und öffnet die Pause.
Auf eine Sekunde Vorlauf folgen je Szene vier Sekunden Messzeit.
Ohne Pfadangabe misst `python3 tests/measure_macos.py` die lokale App unter
`build/`. Neben dem Mittelwert zeigt der Lauf, wie viele Bildabstände länger
als 20 ms waren. Der Wert `p95` ist der Abstand, den mindestens 95 % der
Bilder einhalten. Grundlage sind die Zeitpunkte, zu denen Godot das Zeichnen
abschließt. Die tatsächliche Anzeige auf dem Bildschirm kann davon abweichen.

`ps` liefert die CPU-Zeit des Spiels über alle Threads. 100 % entsprechen
einem ausgelasteten Kern. `ioreg` liefert etwa alle 200 ms die Auslastung
der gesamten GPU einschließlich anderer Anwendungen. Godot meldet zusätzlich
die GPU-Zeit der Spielansicht pro Bild in Millisekunden. Bei unterschiedlicher
Bildrate lässt sich dieser Wert allein nicht als Auslastung vergleichen.

Gemessen wurden zwei frisch exportierte Stände mit Godot 4.8 und Metal
auf einem M2 Pro unter macOS 27.3 bei 3456 × 2168 Pixeln und aktivem VSync
auf einem 120-Hz-Display. Die Tabelle zeigt die Mittelwerte aus zwei Läufen
je Stand, beim zweiten Vergleich in umgekehrter Reihenfolge. Links steht
jeweils `c8099d4`, rechts `dcf3451`. Für die letzte Spalte wird die GPU-Zeit
pro Bild mit den FPS desselben Messabschnitts multipliziert.

| Szene | FPS | CPU des Spiels in % | GPU gesamt in % | GPU-Zeit der Spielansicht in ms/s |
| --- | ---: | ---: | ---: | ---: |
| Titel | 120,0 → 60 | 22,8 → 16,7 | 80,5 → 50,4 | 730 → 437 |
| Dorf | 120,0 → 60 | 29,1 → 20,1 | 81,2 → 55,7 | 738 → 494 |
| Halle | 98,9 → 60 | 23,7 → 19,5 | 100,0 → 59,0 | 972 → 534 |
| Kampf | 86,0 → 60 | 29,5 → 25,7 | 100,0 → 65,5 | 975 → 590 |
| Pause | 84,7 → 60 | 16,3 → 19,0 | 100,0 → 67,1 | 979 → 606 |
| Mittel | 101,9 → 60 | 24,2 → 20,2 | 92,3 → 59,5 | 879 → 532 |

Bei gleicher Gewichtung der fünf Szenen sank die CPU-Last um rund 17 %,
die GPU-Gesamtlast um 36 % und die GPU-Zeit der Spielansicht pro Sekunde
um 39 %. Die angestrebte Halbierung wurde nicht erreicht. Besonders in
der Pause streute die CPU-Last stark. Vorher lagen die Werte bei 22,0
und 10,5 %, nachher bei 19,7 und 18,2 %. Das ergibt im Mittel eine
Verschlechterung. Die kurzen Läufe erlauben keine Aussage über längere
Spielsitzungen, andere Macs oder den Betrieb mit aktiver Audioausgabe.

### Weitere Messung bei 60 FPS

Im Dorf fasst der Renderer statische Bauteile in acht Meter breiten
Abschnitten zusammen. Die 16 Staubteilchen am Brunnen teilen sich einen
Zeichenaufruf. Die lokale Auswahl der Laternen kann die Helligkeit am
Steg verändern. Im Gewölbe werden unveränderte Sichtprüfungen, Lichtwerte
und Teile der Anzeige vor dem ersten Angriff wiederverwendet.

Bei Esc hält die 3D-Kulisse an. Eine Aufnahme in Fensterauflösung mit
vierfacher Kantenglättung bleibt hinter dem bedienbaren Menü stehen. Ein
Größenwechsel erneuert das Bild. Beim Fortsetzen wird der zusätzliche
Puffer freigegeben. Dorf und Glocke setzen ihre Bewegung fort. Effekte,
die Godots Shaderzeit verwenden, folgen dann der aktuellen Zeit.
Titelbild und Inventar behalten ihre laufende 3D-Darstellung.

Die Tabelle vergleicht auf demselben M2 Pro drei Release-Exporte mit dem
oben beschriebenen Ablauf bei 3456 × 2168 Pixeln und VSync. Jede Zelle
zeigt die Mittel aus je drei Läufen in der Reihenfolge ursprüngliche
Referenz `c8099d4` → bisheriger 60-FPS-Stand `f8ecebf` → `2a940e2`.
Die Bildrate des letzten Stands lag in den 15 Messabschnitten zwischen
59,9 und 60,0 FPS. „Mittel“ gewichtet alle fünf Szenen gleich.
„Spiel“ umfasst nur Dorf, Halle und Kampf.

| Szene | CPU des Spiels in % | GPU gesamt in % | GPU-Zeit der Spielansicht in ms/s |
| --- | ---: | ---: | ---: |
| Titel | 22,4 → 16,0 → 17,0 | 80,3 → 57,2 → 56,5 | 711 → 518 → 506 |
| Dorf | 30,3 → 20,6 → 21,8 | 80,9 → 58,0 → 49,5 | 741 → 522 → 442 |
| Halle | 24,6 → 19,8 → 19,9 | 100,0 → 52,2 → 58,7 | 971 → 478 → 527 |
| Kampf | 29,1 → 25,9 → 25,4 | 100,0 → 60,9 → 64,9 | 974 → 552 → 589 |
| Pause | 12,0 → 15,3 → 11,4 | 100,0 → 65,8 → 22,3 | 978 → 583 → 139 |
| Mittel | 23,7 → 19,5 → 19,1 | 92,2 → 58,8 → 50,4 | 875 → 531 → 441 |
| Spiel | 28,0 → 22,1 → 22,4 | 93,6 → 57,0 → 57,7 | 896 → 517 → 519 |

Gegenüber der ursprünglichen Referenz sanken im Fünf-Szenen-Mittel
die CPU-Last um 19,4 %, die GPU-Gesamtlast um 45,3 % und die GPU-Zeit
der Spielansicht pro Sekunde um 49,6 %. Das Ziel, beide Lastwerte zu
halbieren, bleibt offen. Die GPU-Gesamtlast schließt andere Programme ein.

Gegenüber dem bisherigen 60-FPS-Stand sanken CPU- und GPU-Last insgesamt
um 2,1 % und 14,3 %. Der größte Gewinn entfällt auf die Pause. In Dorf,
Halle und Kampf zusammen lagen die Lastwerte um 1,3 % und 1,2 % höher.
Die drei Kampfmessungen streuten bei der CPU zwischen 23,9 und 26,2 %
und bei der GPU zwischen 60,5 und 71,8 %. Aus den kurzen Läufen lässt
sich keine verlässliche Verbesserung im aktiven Spiel ableiten.
