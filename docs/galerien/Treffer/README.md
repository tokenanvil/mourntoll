# Trefferreaktionen in der Vorkrypta

[Galerie öffnen](index.html) · [Film](Treffer.mp4) · [Standbild](Einschlag.jpg)

Die ursprüngliche Galerie zeigt einen Entwurf. Der Pilger, die Knochenwache, der Hetzer und der Steintroll
reagieren auf einen Stich und einen schweren Hieb. Beim zweiten Treffer
folgt ein Gegenangriff. Damit der Troll seine Keule innerhalb des Films
wieder senkt, spielt sein Gegenangriff mit dem Faktor 1,4.

Wähle eine Figur für die Nahaufnahme. Der Film läuft an derselben Stelle
weiter. Bei laufendem Film zeigen die Sprungtasten auch den Anflug der Klinge.
Pausiere für das genaue Kontaktbild und gehe mit den Pfeiltasten am Regler
einzelne Bilder weiter. Bei reduzierter Bewegung beginnt die Galerie pausiert.

## Kämpfe im Vergleich

Links läuft der Stand `fde9280`, rechts die Umsetzung von
[#144](https://github.com/tokenanvil/mourntoll/issues/144). Alle vier
stummen Clips zeigen das Spiel mit Seed 1873 und denselben Eingaben
bei 1280 × 800. Für die beiden Nahaufnahmen ist das Bild zugeschnitten.

| Clip | Worauf du achten kannst |
| --- | --- |
| [Vorkrypta](Vorkrypta.mp4) | Der Pilger greift die erste Wache mit der Startklinge an und hält die Maustaste. Die hinteren Reihen rücken über die Seiten nach. |
| [Mäusegänge](Maeusegaenge.mp4) | Der Pilger läuft von Osten auf das Revier bei (36, 15) zu und beginnt nach 2,5 s zu schlagen. Die Zahl der aktiven Gegner steigt von 18 auf 24. |
| [Wandtreffer](Wandtreffer.mp4) | Der vierte Hieb der Doppelaxt schleudert Gnome und eine Knochenwache zurück. Der Film läuft mit halbem Tempo. Am Stein bleiben Blutspritzer, von der Wache fliegen Knochensplitter. |
| [Feuerkette](Feuerkette.mp4) | Nur Fass 0 wird gezündet. Bei 1,0 und 3,5 s breitet sich je eine Druckwelle aus. Die vier Gegner neben den Fässern werden für die Aufnahme bis zur jeweiligen Zündung an Ort und Stelle gehalten. |

Der Stand vor der Umsetzung enthielt bereits 38 aufgestellte und 16
nachrückende Gegner in der Eingangshalle sowie 84 Gegner im Revier der
Mäusegänge auf Ebene 6. Die früheren Angaben im Issue stammen von einem
älteren Raumplan. Die Gesamtzahlen bleiben erhalten.

### Zählung in den ersten vier Sekunden nach Alarm

Die Spalten zeigen einzelne Höchstwerte des Pilgers. Die Sichtprüfung
verwendet Figur, freie Sichtlinie, die Position des Oberkörpers im Bild
und die belegten Flächen der Bedienung. Wartende Posten und Reserven
zählen nicht mit. Die Reichweite bezieht sich auf sichtbare Gegner.

| Szene | Aktiv | Sichtbar | In Reichweite | Ausholend | Bis 4 m |
| --- | ---: | ---: | ---: | ---: | ---: |
| Vorkrypta vorher und nachher | 53 | 41 | 3 | 1 | 19 |
| Mäusegänge vorher | 18 | 18 | 9 | 1 | 18 |
| Mäusegänge nachher | 24 | 24 | 8 | 1 | 24 |
| Wandtreffer vorher und nachher | 4 | 3 | 3 | 1 | 3 |
| Feuerkette vorher und nachher | 5 | 5 | 0 | 1 | 5 |

In der Vorkrypta waren bei mindestens zwölf sichtbaren Gegnern und
mindestens fünf im Viermeterradius alle vier Quadranten besetzt. Die
zweite Reihe der Ratten rückt seitlich nach. Trotz des größeren Rudels
stand in der Spitze ein Gegner weniger in Klingenreichweite. Zwei
versetzte Angriffe traten in der [Verfolgungsprobe](../../ebenen.md#rudel-an-der-wegscheide)
und im [Test mit zwei Speeren](../../../tests/test_hunt.gd) auf.

Zusätzlich wurden Pilger, Eisenwacht und Dornläufer mit ihrer jeweiligen
Startwaffe bei 960 × 540 und 1280 × 800 mit stummem Ton, gedämpftem Licht,
ohne Beben, Blut und Zahlen geprüft. Die Nahansicht und die Übersicht
wurden auch als Graustufenbilder kontrolliert.

### Kampfprobe wiederholen

Nach dem Import im Projektstamm mit Godot 4.8 ausführen. Ohne
`-- bilder` protokolliert die [Probe](../../../tools/kampfprobe.gd)
auch die beiden weiteren Klassen. Mit `-- bilder` schreibt sie die
vier Bildfolgen des Pilgers in den ausgegebenen Ordner. Ein erneuter
Lauf überschreibt gleichnamige Bilder.

```sh
"$GODOT" --path . --windowed --resolution 1280x800 --audio-driver Dummy \
  --fixed-fps 30 --script tools/kampfprobe.gd -- bilder
```

## Aufnahmen der ursprünglichen Galerie erneuern

Nach dem [Godot-Import](../../../README.md#lokal-starten-und-testen) im Projektstamm
mit Grafikbeschleunigung ausführen. Für einzelne Kontrollbilder am Ende
`-- probe` ergänzen. Das Werkzeug gibt den Zielordner der Bildfolgen aus.
Für den folgenden Schritt wird FFmpeg mit libx264 gebraucht.

```sh
"$GODOT" --path . --windowed --resolution 320x200 --audio-driver Dummy \
  --fixed-fps 60 --script tools/trefferprobe.gd
frames="$HOME/Library/Application Support/Godot/app_userdata/Mourntoll/Treffer"
cd docs/galerien/Treffer
ffmpeg -framerate 60 -i "$frames/hero/%04d.jpg" \
  -framerate 60 -i "$frames/skeleton_sword/%04d.jpg" \
  -framerate 60 -i "$frames/hound/%04d.jpg" \
  -framerate 60 -i "$frames/troll/%04d.jpg" \
  -filter_complex "[0:v][1:v]hstack[top];[2:v][3:v]hstack[bottom];[top][bottom]vstack,scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p" \
  -c:v libx264 -preset slow -crf 18 -g 30 -movflags +faststart \
  -colorspace bt709 -color_trc bt709 -color_primaries bt709 -an Treffer.mp4
ffmpeg -ss 2.0333 -i Treffer.mp4 -frames:v 1 -q:v 3 Einschlag.jpg
```

## Prüfung

Der [Galerietest](../../../tests/test_hit_preview.gd) scheiterte zuerst am
fehlenden Vorschauwerkzeug. Mit den neuen Bewegungen prüft er über 336
Bilder pro Figur den Rückstoß, die Fußhöhe, die Kopfdrehung, den Gegenangriff
und die Rückkehr zur Ausgangshaltung. Beide Treffer der Knochenwache werfen
helle Splitter ab. Alle anderen Figuren zeigen Blut. Die 37 Prüfungen im
Einzellauf bestanden. Der Test läuft auch mit `--headless --path . --script tests/run.gd`.

Die Lichtreflexe, Flugbahnen und Bodenspuren wurden in den Metal-Aufnahmen
geprüft. WebKit und Chromium spielten den Film lokal ab. Geprüft wurden
auch die vier Bildausschnitte, Zeitlupe, Einzelbild und der pausierte Start.
Für den Grenztest den Regler mit der Ende-Taste ans Filmende setzen und
ein Bild weiterschalten. Beide Browser bleiben im letzten Bild. Erst
„Abspielen“ startet die Schleife wieder.
Die vielen einzelnen Tropfen sind für Nahaufnahmen gedacht. Die Leistung
in großen Gegnergruppen wurde nicht gemessen.

Es gelten die Hinweise zu [Schriften](../../../art/fonts/README.md) und
[Skelettmodell](../../skelett.md).
