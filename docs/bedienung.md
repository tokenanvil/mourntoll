# Bedienung der Demo

## Fenster und Fokus

Das [Glockensiegel](../art/tracery.gd) kennzeichnet die Dialoge von der
Spielauswahl bis zur Niederlage. Eine zweite Linie und größere Rauten
markieren die fokussierte Aktion. **Tab** wechselt zwischen den Aktionen,
**Eingabe** führt sie aus und **Esc** kehrt zurück. Vor dem Überschreiben
liegt der Fokus auf „Zurück“. Bei Odo führt **Eingabe** direkt zu den
Erzählungen. **Esc** bringt den Fokus dorthin zurück.

### Nebelsilber prüfen

Die [Galerie](galerien/Nebelsilber/README.md) enthält den Vergleich mit
dem Konzeptbild, die Aufnahmen der Dialoge und eine Anleitung zum Wiederholen.
[Nachtdorn und Glockenguss](../art/fonts/README.md) gehören zum Spiel.
Die Titelformen von Nachtdorn erscheinen nur in MOURNTOLL. Inschriften
und Namen besonderer Gegenstände verwenden die Grundformen. Die Zahlen,
Dialoge, Werte und Beschreibungen stehen in Glockenguss.

Drücke im frischen Spiel **2**. Der Hinweis zum Belegen erscheint über der
Aktionsleiste. Bleibe mit dem Mauszeiger über einem Zauber, um die Erklärung
zu lesen. Der [Dialogtest](../tests/test_dialogs.gd) prüft die Schriftformen,
die Kontraste und den Fokuswechsel.

Öffne mit **I** das Inventar. Der doppelte Rahmen markiert die Auswahl,
die Krone kennzeichnet seltene Stücke. Im Spitzbogenfenster trägt die Figur
zunächst ihre aktuelle Ausrüstung. Wähle eine Rüstung und drücke **Anprobe**.
Bei einem Umhang oder einem Schild auf dem Rücken dreht sich die Figur um.
Bei Waffen und Tränken wechselt **3D-Modell** zur Spielansicht des Stücks.
**Detailbild** führt zum Bild mit der Lupe zurück. Ein Klick auf dieses Bild
oder **Tab** bis zur Lupe und **Eingabe** öffnet die Großansicht.
**Esc**, **Eingabe** oder ein Klick schließt sie. Das geht auch beim Händler.
Beim Belegen bleibt die Schnellauswahl hell. In der Pause wird sie mit dem
Hintergrund abgedunkelt.

Unter Metal wurden Dorf, Inventar und Kampf bei 1280 × 800, 960 × 540,
720 × 1080 und 1728 × 800 mit simulierten Eingaben verglichen. Die
[Anzeigeprüfung](../tests/test_hud_layout.gd) deckte im Breitbild eine
Überlagerung mit Glockenklang auf. Lange Hinweise
lassen Glockenklang frei. Alle 19.089 Prüfungen
mit Godot 4.8 bestanden.

Beim [Offline-Test](../tests/release_check.gd) traf ein Ausweichklick einen
Fund und öffnete das Inventar. Die Testfigur prüft jetzt vor dem Ausweichen,
ob der Mauszeiger auf einem Ziel liegt. Bei Seed 13 blieben nach Sieg,
Neuladen und Heimkehr mit den [gemischten Horden](gegner.md#das-bestiarium)
500 EP und 160 Gold erhalten, davon 26 Gold aus
Kisten und Fässern. Seed 42 erreichte im zweiten Profil den ersten Sieg.

## Erkunden

Klicke direkt auf Türen, Treppen, Werkstücke und Funde. Mit dem Mausrad
kannst du dir einen Überblick verschaffen. Die Hand am Mauszeiger zeigt,
was sich anklicken lässt. Liegt etwas in einem Durchgang, erreichst du das
Tor mit einem Klick über dem Gegenstand.

Bei der Sichtprobe mit Godot 4.8 und Metal in 1280 × 800 blieben die Ziele
an der Wegscheide unbeschriftet. Nach zwei Kämpfen mit Seed 1873 und
erneutem Laden zeigte die Leseansicht zuerst das Feuerballbuch. Die
Spur im Raum stand als zweite Seite zur Auswahl.

## Lesen und nachfragen

Klicke auf die Laterne am Mühlweg. Sobald deine Figur am Pfosten steht,
öffnet sich die Beobachtung. Bei Jara und am Pfosten erreichst du sie auch
über **Lesen [L]** oben links. Bei Ivo öffnet **L** die Seite
**Bei den Gräbern**, sonst im Dorf die Seite zum Brunnen. In einem Gespräch mit Odo, Jara oder Ivo
öffnet sie **Erzählungen**.

| Wo | Wie du liest |
| --- | --- |
| Bei Raban und Enna | Im Handel **Gespräch** wählen. Es genügt, am Stand zu sein. |
| Inventar, Fundvergleich, Kauf, Verkauf und Griffe | Stück auswählen und **Herkunft** öffnen. **Esc** führt zur Auswahl zurück. |
| Gelernte Magie | **K → Kampfzauber → Randnotizen**. Auch Heilung, Tor und Zauber ohne Platz auf der Leiste sind dabei. |
| Steinplatten im Gewölbe | Nach dem Kampf das Zeichen anklicken oder **E** drücken. Die Figur geht zur Platte. |
| Geräumte Eingänge und Ausgänge | Über **Lesen [L]** den Ort untersuchen. Für die Platte bleibt **E** frei. |
| Buch am Boden | Mit **Lesen [L]** nach dem Kampf zuerst die Buchseite öffnen. Klicke auf das Buch, um den Zauber zu lernen. |
| Nach der Heimkehr mit der Tafel | Die Namen auf der Bronze anklicken oder **L** am Dorfplatz drücken. Die Stufen führen weiterhin zum Abstieg. |

Die [Leseansicht](../art/reading_panel.gd) hält den Kampf an. Klicke
auf den Seitentitel oder blättere mit den Pfeilen links und rechts.
Auch **Bild auf** und **Bild ab** funktionieren. **Tab** wechselt zwischen
den Schaltflächen, **Eingabe** wählt aus. **Esc** schließt jeweils nur die
oberste Ansicht. Beim Lesen ändern Zifferntasten die Schnellauswahl nicht.

Der [Szenentest](../tests/test_reading.gd) prüft den Fokus, die
Vorlesetexte und den Platz auf dem Papier. Die
[Spielprobe](spielprobe-116.md) beschreibt beide Wege bis zum Brunnen
und verrät die Auflösung.

## Inventar und Schnellauswahl prüfen

Die [Schnellauswahl](beute.md#schnellauswahl) zeigt zehn Ziffern von **1**
bis **0**. Ein heller Doppelring mit Raute markiert die Auswahl.
Ein Innenring und ein gestrichelter Strich unter der Ziffer zeigen den
Tastaturfokus. Unter dem Mauszeiger erscheinen seitliche Rauten.
Ein Häkchen zeigt, was die Figur trägt. Während eines Gesprächs bleiben
die zehn Symbole und ihre Tasten sichtbar. Erst danach erscheinen die
kleinen Zusatzangaben zum Vorrat, zur Ausrüstung und zu den Manakosten wieder.

1. Kaufe bei Raban den Grabdolch für 14 Gold. Öffne mit **I** das Inventar,
   wähle den Dolch und drücke **0**. Schließe das Inventar. **0** legt ihn
   an, **1** wechselt zur Startklinge zurück. Nach dem Laden bleiben
   16 Gold und die Zuordnung auf **0** erhalten.
2. Wähle im Inventar einen Heiltrank und drücke **3**. Schließe das
   Inventar. Drücke bei einer Verwundung **3**. Der Vorrat sinkt um eins.
   Bei vollem Leben oder leerem Vorrat darf sich die Zahl nicht ändern.
3. Wähle im Inventar **Leeren** und dann **3**. Die Ziffer bleibt sichtbar.
   Die übrigen Flaschen bleiben im Rucksack. Über **Grundwaffe** kannst du
   die Startwaffe auf jeden Platz legen.

[Das Blender-Skript](../tools/quick_bar.py) erzeugt eine runde Fassung
(480 × 480) und den Doppelring mit Raute (600 × 740). Die Option
`-- --icons` rendert zusätzlich die acht Zaubersymbole (2400 × 300).
Die Zuordnung der [gemalten Symbole](../art/nebelsilber/README.md) und
[Inventarbilder](beute.md#eisen-und-rost) folgt der Belegung.
Zum Neurendern mit Blender 5.3.1 aus dem Projektordner ausführen und
anschließend mit Godot importieren.

```sh
/Applications/Blender.app/Contents/MacOS/Blender -b -t 6 --python-exit-code 1 -P tools/quick_bar.py
```

Godot zeichnet Ziffern, Vorrat und Manakosten über die Renderbilder.
Die [Referenzaufnahme](galerien/Nebelsilber/Odo-1586x992.png) zeigt das
Schwert auf Platz 1, den Heiltrank auf Platz 5 und den Feuerball auf Platz 7.

| Prüfung | Beobachtung |
| --- | --- |
| [Inventar](../tests/test_inventory.gd) | Ein Doppelklick auf ein beliebiges belegtes Feld legt die Ausrüstung einmal an. Ein blockierter Tausch lässt die alte Waffe in der Hand. |
| [Schnellauswahl](../tests/test_quick_bar.gd) | Maus und Zifferntasten wechseln die Waffe. Tränke heilen im Kampf. Pause und volles Leben verhindern den Verbrauch. Zwei gleiche Dolche behalten beim Laden ihre Zuordnung. |
| [Anzeige](../tests/test_hud_layout.gd) | Lebens- und Manawerte, Kampfhinweise und Schaltflächen haben auch bei unterschiedlichen Seitenverhältnissen Platz. |

Die Sichtprüfung unter Metal bei 1280 × 800 zeigte zunächst Überlagerungen
am unteren Rand. Nach der Korrektur blieben die Plätze auch bei Odo und
in der Klassenwahl frei. Geprüft wurden außerdem die Waffenansicht bei
960 × 540 und die Kampfanzeige bei 720 × 1080.

## Magie prüfen

Betritt das Gewölbe. Wähle vor dem ersten Angriff das Tor (anfangs **4**)
und klicke mit der rechten Maustaste auf den Boden. Kaufe bei
Enna einen kleinen Manatrank und lade die Reise neu. Klicke auf die Treppe
am Brunnen. Am Ausgangspunkt im Gewölbe hast du 20 Gold und
85 Mana. **6** füllt den Vorrat auf 100 Mana und verbraucht einen Trank.

Der [Szenentest](../tests/test_magic_scene.gd) prüft den Rückweg auch
bei leerem Manavorrat, das Lesen per Mausklick sowie alle vier
Angriffszauber in der Schnellauswahl. Die [Regeltests](../tests/test_magic.gd)
prüfen unter anderem die Treffer hinter Deckung, die Wirkung über Zeit,
die Bahnen der Eisblitze und beschädigte Spielstände. Unter Metal wurden
die vier Buchzauber, Heilung und Tor bei 1280 × 800 geprüft, der Flammenring zusätzlich bei
960 × 540 und der Frostschuss bei 720 × 1080.

### Zauber wechseln und Frostformen prüfen

1. Öffne mit **K** die Fähigkeiten und wähle **Kampfzauber**. Setze die
   Flammenwand per Klick auf **7**, den Feuerball mit **Tab**, **Eingabe**
   und **0** auf die letzte Taste. Bei der Flammenwand muss jetzt
   **7** die Zielvorschau öffnen. Ein Rechtsklick setzt die Wand.
   Ein Linksklick auf den Boden bewegt die Figur.
2. Kehre regulär mit beiden Hütern ins Dorf zurück. Lerne bei Jara das
   [Lockgeläut](gegner.md#lockgeläut) und bei Ivo den
   [Reifanker](faehigkeiten.md#reifanker). Ersetze bei voller Leiste
   Feuerball und Frostschuss. Beide Bücher müssen gelernt bleiben.
3. Wähle **Frostformen → Dampfschlag**. Der Hinweis **Leiste belegen**
   führt zuerst zum Frostschuss. Lege ihn auf **0**. Öffne die Formen
   erneut und lege so auch den Feuerball auf **7**. Wechsle die Klasse
   und lade das Spiel. Form und Belegung müssen erhalten bleiben.
4. Triff den Vampir mit Frost und dann mit Feuer. Prüfe, ob die Raute
   verschwindet und ein Hetzer außerhalb der Explosion zurückweicht.
   Vergleiche nach der Heimkehr mit einem direkten Waffentreffer bei
   [Kaltem Stahl](faehigkeiten.md#frostformen).

## Die Aktionsleiste im Kampf

Die rote Kugel links zeigt das Leben, die blaue rechts das Mana. Beide
nennen auch den aktuellen und den maximalen Wert. Dazwischen liegen die
zehn Plätze. Der helle Balken links darüber zeigt die Kraft.
Die zusätzlichen Tasten stehen in einer eigenen Zeile darunter.

Klicke auf die gewünschte Fähigkeit. Ab Stufe 2 kannst du den zweiten Platz belegen.
Über der Reihe stehen die Namen und die Kraftkosten. Während der Wartezeit
siehst du einen wachsenden Ring und die verbleibenden Sekunden. Ein
Minuszeichen vor der Zahl zeigt an, wie viel Kraft noch fehlt. Ein Häkchen
bedeutet, dass auch das Ziel und der Zeitpunkt passen.

Halte den Zeiger über eine Fähigkeit für Kosten, Reichweite, Wirkung
und die passende Waffeneigenschaft. Mit **Tab** kannst du die Taste
auswählen. **K** öffnet die Übersicht beim gewählten Platz und **Esc**
gibt ihm den Fokus zurück. **Eingabe** setzt die fokussierte Aktion ein.
Im Kampf löst die **Leertaste** auch nach einem Klick auf eine Fähigkeit
nur die Heilung aus.

Bei einer [Spezialisierung](faehigkeiten.md#spezialisierungen) stehen
neben dem Kraftvorrat der Folgeangriff und die verbleibende Zeit.
Die Anzeige prüft dazu dieselben Bedingungen wie der
[Einsatz der Fähigkeit](../game/skills.gd). Die Anzeige zum normalen
Angriff wechselt mit der zweiten Fähigkeit nach oben links. Aufgaben
wie der Schmelzkanal haben dort Vorrang.

Für den [Szenentest](../tests/test_atmosphere.gd) und die Sichtprüfung
unter Metal wurden die Füllstände unabhängig verändert. Bei 960 × 540,
1280 × 800 und 1440 × 810 blieben Zahlen und Tasten sichtbar. In der
Anprobe verdeckte die Eisenpike zunächst den Helm. Die Kamera blickt
jetzt von der anderen Seite auf Zweihänder und zeigt auch die Spitze.
Geprüft wurde mit vorbereiteten Szenen und simulierten Eingaben.

Ein Klick auf **Heilung** oder die **Leertaste** heilt für 18 Mana, auch wenn ein anderer Zauber
ausgewählt ist. Mit einem Druck auf das Mausrad oder **F** parierst du.
Ein Rechtsklick wirkt den gewählten Zauber auch außerhalb eines Kampfs.
Ein Doppelklick rechts löst ausschließlich den geladenen Glockenklang aus. Die Pause hält Bewegung und Abklingzeit an.

Der [Layouttest](../tests/test_hud_layout.gd) prüft unter anderem die
Reichweitengrenze, fehlende Kraft, den letzten Augenblick der Abklingzeit
und das passende Zeitfenster für Bannschlag und Urteil. Die Anzeige darf
weder Kraft verbrauchen noch das Ziel verletzen. Im Nahkampf rücken die
Lebensbalken nach oben, damit du deinen Kopf und das **F** zum Parieren
auch zwischen zwei Gegnern sehen kannst. Der Test stellt die zuvor
verdeckte Stelle in drei Fensterformaten bei jeweils zwei Zoomstufen nach.

## Bewegung auf schnellen Bildschirmen

Figuren, Standring und Kamera verwenden in Godot Zwischenbilder. Bei
einem Raumwechsel beginnt die Bewegung direkt am neuen Standort. Die
Kämpfe laufen weiterhin mit 60 Physikschritten pro Sekunde. Das Mühlrad,
der Nebel und die große Glocke werden mit jedem Bild animiert.

Der [Szenentest](../tests/test_motion.gd) prüft den Takt und die Ankunft
in allen drei Gebieten. Für die frühere Sichtprüfung unter Metal ging der Pilger
vom Mühlensteg zum Totengarten. In zwei Durchläufen bei 1280 × 800 und
einer Obergrenze von 120 Bildern pro Sekunde dauerte der Weg jeweils
rund sieben Sekunden. Vor der Änderung war die Position der Figur in
422 von 844 Bildern identisch zum vorigen Bild, danach in einem von 844.

## Erster Besuch eines Gebiets

Kurz nach dem ersten Titelbild meldet das Spiel die Shader für die
Räume beim Renderer an. So kann er sie schon vor der ersten Überfahrt
vorbereiten. Der [Landschaftstest](../tests/test_landscapes.gd) prüft
die Registrierung im Startmenü vor der Wahl von **Neues Spiel**.

Für den Vergleich unter Metal die macOS-App in einem frischen Testprofil
starten und nacheinander Erlenbruch, Frostchor und Nachtwald besuchen.
Den längsten Bildabstand beim ersten Betreten getrennt vom laufenden
Kampf messen. Beim zweiten Besuch profitiert auch der frühere Stand
von den bereits vorbereiteten Shadern. Wie lange der erste Start dauert,
hängt unter anderem vom Grafikcache ab.

## Geprüfte Hürden

| Beobachtung und Ursache | Änderung und Nachprüfung |
| --- | --- |
| Ein direkter Pausenbefehl fehlte. Bisher musste man zum Anhalten ein anderes Fenster öffnen. | **Pause** und **Esc** halten die Reise an. Im [Szenentest](../tests/test_pause.gd) bleiben Position, Kraft und der bereits angekündigte Angriff unverändert. **Fortsetzen** lässt den Schlag zu Ende laufen. |
| Bei der Rückkehr aus dem Tonmenü ging der vorherige Tastaturfokus verloren. Erneutes Einschalten konnte die Raumgeräusche vorzeitig starten. | Die Pause merkt sich die zuvor gewählte Schaltfläche. Die Geräusche warten bis zum Fortsetzen. Beide Übergänge sind im Szenentest abgedeckt. |
| Die Belohnungszeile und die Fundnamen nutzten denselben Platz. Am vorderen Rand verschwand die Lebensanzeige des Hetzers unter der Bedienleiste. | Die Anzeigen halten Platz für Meldungen, Lebensbalken und Schaltflächen frei. Der [Layouttest](../tests/test_hud_layout.gd) vergleicht die tatsächlich verwendeten Textmaße und Rechtecke. |

Mit frischem Testprofil, Seed 13 und stummem Ton wurden die Fenstergrößen
960 × 540, 720 × 1080 und 1280 × 800 unter Metal geprüft. Der gesteuerte
Durchlauf öffnete die Pause und das Tonmenü, führte ins Gewölbe und legte den
Glockenbrecher an. In den zwei kleineren Fenstern ging es direkt zurück ins
Dorf, im großen über alle drei Ebenen bis zum Erzgießer, nach einer Niederlage
zum Sieg und zurück ins Dorf. Der [Kampftest](../tests/pilgrim.gd) nutzt auch
beim Boss nur die Aktionen Angreifen und Ausweichen. Beim Rundumschlag
erscheint ein Warnkreis. Beim geraden Schlag rät der Hinweis rechts unten,
seitlich auszuweichen.

## Stumme Bedienprobe für Fähigkeiten und Beute

Geprüft mit Godot 4.8, Metal und simulierten Maus- und Tastatureingaben
in der Spielszene. In allen drei Fenstergrößen standen beim ersten
Kampf mit Seed 1873 der normale Angriff und Wuchtstoß bereit. Am
Glockentor mit Seed 2 waren die beiden Warnbahnen des zweiten Trupps,
der markierte Gratspieß und die Bereitschaft der zweiten Fähigkeit gleichzeitig erkennbar. Ein
Klick auf Bannschlag stoppte den Spieß.

| Fenster | Geprüfte Schritte | Falsche Ziele bei drei Funden und Tür |
| --- | ---: | ---: |
| 960 × 540 | 18 von 18 | 0 von 4 |
| 720 × 1080 | 18 von 18 | 0 von 4 |
| 1280 × 800 | 18 von 18 | 0 von 4 |

Am Ausgang der Vorkrypta lagen Glockenbrecher, Brustpanzer und Heiltrank
dicht beisammen. Jeder Klick setzte das gewünschte Ziel, der letzte
führte zur Wegscheide. Beim Vergleich im vollen Rucksack hätte die
Bronzeklinge die Eisenpike ersetzt. Der Schlagabstand sank von 0,95 auf
0,80 Sekunden, die Reichweite von 2,85 auf 1,65 Meter. Der Tausch blieb
wegen Platzmangels gesperrt.

Im ersten Durchlauf ragte ein Reichweitenhinweis in die nächste
Schaltfläche. Die Leertaste konnte bei Fokus auf der zweiten Fähigkeit
einen zweiten Einsatz anfordern. Nach der Korrektur prüfen der
[Layouttest](../tests/test_hud_layout.gd) die Breiten aller acht Zeichen
und der [Pausentest](../tests/test_pause.gd) den Rückweg per Tastatur.
Die Eingaben folgten einem vorgegebenen Ablauf. Ob eine neue Testperson
Hilfe braucht, bleibt für #33 offen.

## Spieltest ohne Anleitung

Der Projektverantwortliche hat den Spieltest ohne Anleitung für #21
als bestanden bestätigt. Aus diesem Test wurden keine weiteren Hürden
gemeldet.

### Ablauf für eine Wiederholung

Für den Test mit einer Person, die das Spiel noch nicht kennt, ein leeres
Testprofil verwenden und das Spiel stumm starten. Den folgenden Ablauf nur
für die Beobachtung verwenden. Keine Lösung vorab erklären.

1. Festhalten, welche Auswahl die Testperson trifft und wie sie die Treppe findet.
2. Beim ersten Kampf beobachten, woran sie eine bereite Fähigkeit und
   einen drohenden Angriff erkennt und wie sie ausweicht.
3. Vor dem Anlegen fragen, welchen Fund sie für selten hält und welche
   Verbesserung und welchen Nachteil sie beim Wechsel erwartet. Festhalten,
   wie sie den Fund aufnimmt, anlegt und den Rückweg findet.
4. Bei jedem Stocken den sichtbaren Hinweis, unnötige Klicks, Irrwege und
   benötigte Hilfe festhalten. Die Ursache eingrenzen und nach einer
   Korrektur denselben Schritt erneut prüfen.

## Mit der Maus durch die Horde steuern

Klicke zum Laufen kurz auf den Boden. Hältst du die linke Taste dort
0,18 Sekunden, folgt die Figur dem Zeiger und greift Wachen vor sich an.
Steuere zum Ausweichen aus der Gruppe. Loslassen, ein neuer Klick, ein
Menü und der Wechsel aus dem Fenster beenden die Führung. Du kannst an Funden
und Türen vorbeilaufen, ohne sie zu aktivieren. Wartende Posten greifen erst bei Alarm an.
Für ein bestimmtes Ziel kannst du weiterhin direkt auf den Gegner klicken.
