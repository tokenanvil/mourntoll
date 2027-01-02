# Entwicklung von Mourntoll

## Änderungen planen

- Beschreibe das gewünschte Verhalten so, dass es sich im Spiel oder mit einem
  Test überprüfen lässt. Gib bei Fehlern die Schritte zur Reproduktion an.
- Halte Änderungen auf eine Aufgabe begrenzt. Trenne funktionale Änderungen
  von umfangreichen Umbenennungen oder Formatierungen.
- Schreibe Projektdokumentation auf Deutsch und technische Bezeichner auf
  Englisch. Halte Start-, Build- und Testanweisungen mit dem Code aktuell.

## Code und Daten

- Bevorzuge kleine, klar benannte Funktionen, explizite Abhängigkeiten und
  typisierte Schnittstellen. Kommentiere Gründe und fachliche Annahmen.
- Trenne Spielregeln von Darstellung, Audio und Eingabe. Schaden, Beute und
  Fortschritt sollen sich unabhängig von einer Szene testen lassen.
- Halte Werte für Gegenstände und Gegner an einer eindeutigen Stelle. Gib
  Zufallsquellen einen reproduzierbaren Startwert (Seed), damit sich Fehler
  in einem Dungeon oder einer Beutetabelle wiederholen lassen.
- Verwende stabile IDs für gespeicherte Inhalte. Versioniere das Speicherformat
  und teste Änderungen mit alten und beschädigten Spielständen. Erhalte bei
  einem fehlgeschlagenen Schreibvorgang den letzten gültigen Stand.
- Prüfe externe Daten an der Systemgrenze. Mache Fehler verständlich und
  vermeide sensible Informationen in Logs. Halte Zugangsdaten, Signierschlüssel
  und persönliche Einstellungen aus dem Repository heraus.

## Spielinhalte

- Verwende eigene oder nachweislich lizenzierte Grafiken, Musik, Sounds und
  Schriften. Dokumentiere für fremde Inhalte Quelle, Urheber, Lizenz und
  nötige Namensnennung zusammen mit dem jeweiligen Inhalt.
- Kodiere alle Soundtracks als **AAC-LC in M4A mit 256 kbit/s** aus
  **44,1 kHz, Stereo, 16-Bit-PCM**. Das entspricht dem Eingabeformat einer
  Audio-CD. AAC komprimiert verlustbehaftet. Erzeuge die
  [Spielkopie](docs/klang.md#projekte-und-export) ohne weitere verlustbehaftete
  Kodierung. Höre die Wiederholung im Spiel auf Pausen und Knackser ab.
- Verwende portable relative Pfade und beachte Groß- und Kleinschreibung.
  Versioniere Quelldateien und nötige Importvorgaben. Lasse generierte Caches,
  temporäre Exporte und lokale Spielstände weg.
- Halte übersetzbare Texte von der Spiellogik getrennt. Vermittle wichtige
  Hinweise auch ohne Farberkennung oder Ton.

## Lokal prüfen

Alle Prüfungen laufen lokal. Es gibt keine CI-Pipeline. Wähle die Prüfungen
passend zur Änderung und halte bei manuellen Tests das Ergebnis fest.

| Änderung | Geeignete Prüfung |
| --- | --- |
| Dokumentation und Konfiguration | Links und Syntax prüfen, Git-Diff kontrollieren |
| Spiellogik oder Fehlerkorrektur | Normalfall und Grenzfälle testen, behobenen Fehler mit einem Regressionstest absichern |
| Levelgenerierung | Mehrere Seeds prüfen, Erreichbarkeit von Start, Zielen und Ausgang nachweisen |
| Grafik, Audio oder Steuerung | Betroffene Szene im Spiel testen, bei Bedarf Auflösung und Eingabegerät variieren |
| Speicherformat | Speichern und Laden, Migration und Verhalten bei fehlerhaften Daten testen |
| Engine, Abhängigkeiten oder Export | Versionen dokumentieren, sauberen Import und Start des betroffenen Builds prüfen |

Die [README](README.md) beschreibt den Start und den Build. Mit
`sh tests/check_build.sh` prüfst du Bereinigung und Wiederherstellung
in einem temporären Projekt. Prüfe außerdem den Git-Stand.

```sh
git status --short --branch
git diff --check
git diff --cached --check
```

## Abschluss jeder Änderung

Dieser Ablauf ist für jede abgeschlossene Änderung verbindlich, auch für
kleine Aufgaben, Dokumentation und Änderungen ohne Issue. Jedes Issue eines
Meilensteins wird einzeln abgeschlossen.

1. **Eigenen Branch anlegen.** Aktualisiere `main` und erstelle davon einen
   eigenen Arbeitsbranch, etwa `codex/issue-17-gegner`.
2. **Implementieren und prüfen.** Halte die Änderungen auf diese Aufgabe
   begrenzt. Führe die passenden [lokalen Prüfungen](#lokal-prüfen) aus.
   Prüfe vor jedem Commit die vorgemerkten Dateien mit `git diff --cached`
   und wähle eine aussagekräftige Commit-Nachricht.
3. **Review durchführen.** Prüfe nach der Umsetzung den vollständigen Diff
   gegen `main` einschließlich neuer Dateien. Vergleiche das Ergebnis mit den
   Abnahmekriterien und prüfe mögliche Regressionen und die Testabdeckung.
   Behebe blockierende Befunde und prüfe die Korrekturen erneut.
4. **In `main` mergen.** Wechsle nach erfolgreichem Review auf `main`,
   aktualisiere ihn und merge den Arbeitsbranch. Prüfe den zusammengeführten
   Stand lokal. Überschreibe keine fremde Arbeit.
5. **Neu bauen und prüfen.** Führe auf dem zusammengeführten Stand
   [`./build.sh`](build.sh) ohne Parameter aus. Das Skript entfernt vor dem
   [macOS-Build](README.md#lokale-macos-demo) alte Exporte und temporäre
   Build-Dateien. Es sichert die letzte App samt ZIP, importiert die Quellen
   neu und prüft Spiel, Signatur, App-Start und ZIP. Bei einem Fehler behebe
   die Ursache und wiederhole den Build vor dem Push.
6. **Pushen und bestätigen.** Übertrage den geprüften Stand mit
   `git push origin main`. Prüfe mit `git fetch origin main` und
   `git rev-parse main origin/main`, dass beide Commit-IDs übereinstimmen.
   Bei einem Fehler behalte den Branch und kläre die Ursache. Vermeide
   erzwungene Pushes. Ändert sich `main` dabei, wiederhole Prüfung und Build.
7. **Ausgabe kontrollieren.** Unter `build/` müssen genau eine startfähige
   `Mourntoll.app` und das zugehörige `Mourntoll-macOS-arm64.zip` liegen.
   Bewahre Galerien, Blender-Dateien, Berichte und andere Arbeitsdateien.
8. **Lokalen Branch löschen.** Lösche auf `main` nur den vollständig
   gemergten Arbeitsbranch mit `git branch -d <branch>`.

Berichte bei der Übergabe über Review, Prüfungen, gepushten Commit, neuen
Build, gelöschte Altbuilds und offene Punkte.
