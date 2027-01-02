# Arbeitsanweisungen für Mourntoll

Vor Änderungen [CONTRIBUTING.md](CONTRIBUTING.md) und die betroffenen Stellen
lesen. Mit `git status --short --branch` den Stand prüfen, fremde Änderungen
bewahren und ein beobachtbares Erfolgskriterium festlegen. Pro Aufgabe einen
Branch vom aktuellen `main` anlegen. Neue Abhängigkeiten nach Nutzen und
Folgekosten bewerten. Lokal prüfen, keine CI einrichten, keine globale Konfiguration
setzen und keine pauschalen Hook-Freigaben erteilen.

## Gezielt mit Serena arbeiten

- Serena-Projekt prüfen, ggf. mit `activate_project` das Repository aktivieren. Symbole und Referenzen suchen, nur relevante Funktionen lesen. Ohne Serena oder Sprachserver `rg -n` mit dem Symbolnamen nutzen.
- Für die Arena `boss()` in `game/arena.gd` und Aufrufe in `game/duel.gd` prüfen. Dynamische Signale und Szenenpfade auch in `.gd` und `.tscn` suchen. Assets nur gezielt öffnen.
- Nur passende Memories lesen und am Code prüfen. Projektwissen in `.serena/memories/` pflegen, unter `global/` nur projektübergreifendes, nicht vertrauliches Wissen. Keine Geheimnisse, Rohlogs oder Codekopien. Pflichtregeln im Repository halten.
- Unveränderte Dateien nur einmal lesen. Kleine Patches und vorhandene Formatter nutzen. Diffs und Logs eingrenzen, alle Pflichtprüfungen und das vollständige Review durchführen. Routinekommentare, Code- und Logwiederholungen vermeiden. Änderungen, Tests und Risiken meist in weniger als 100 Wörtern nennen.

## Ausführbare App

Auch für Dokumentation den [vollständigen Abschluss](CONTRIBUTING.md#abschluss-jeder-änderung)
befolgen. Alle Änderungen einschließlich neuer Dateien prüfen, nach Review
in `main` integrieren, im Projektstamm [`./build.sh`](build.sh) ohne Parameter
ausführen und vor dem Push App und ZIP prüfen. `build/Mourntoll.app` muss
startfähig sein und `main` entsprechen. Letzte startfähige App bis zur
erfolgreichen Prüfung sowie [Galerien und Blender-Quellen](docs/galerien/)
bewahren. Aufgabenbranch erst nach geprüftem Buildwechsel und bestätigtem
Push löschen. Auf Deutsch auch Review, Build, Push und Gründe für ausgelassene
Prüfungen nennen.

## Soundtracks

Alle Soundtracks als AAC-LC in M4A mit 256 kbit/s, 44,1 kHz und Stereo
kodieren. Vor dem Kodieren auf 16-Bit-PCM bringen. Für Godot die
[Spielkopie und Schleife](docs/klang.md#projekte-und-export) prüfen.

## ECC in Codex

Nutze passende Skills aus `ecc@ecc`.

| Aufgabe | ECC-Skill |
| --- | --- |
| Code strukturieren oder vereinfachen | `ecc:coding-standards` |
| Tests entwerfen und Fehler reproduzieren | `ecc:tdd-workflow` |
| Spielstände, Ladefehler und ungültige Daten behandeln | `ecc:error-handling` |
| Bedienbarkeit und Barrierefreiheit prüfen | `ecc:accessibility` |
| Neue Dateiformate oder externe Eingaben überprüfen | `ecc:security-review` |
| Ergebnis und Testabdeckung zum Abschluss prüfen | `ecc:verification-loop` |

Übertrage Beispiele auf den Projektstack ohne neue Abhängigkeiten. Fehlt ein
Skill, nutze lokale Regeln und nenne relevante Grenzen.
