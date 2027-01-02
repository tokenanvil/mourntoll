# Gegnergruppen

- Die Gesamtbesetzung eines Raums und die Größe eines kämpfenden Trupps sind getrennt. `Menagerie.reinforced` bestimmt die Gesamtzahl. `Menagerie.group_size` bestimmt, wie viele Gegner zugleich kämpfen.
- In großen Hallen zählt `Encounter.deploy` die erste Reihe mit. `_reinforce` wartet auf Platz für den nächsten Trupp. Auch in der Pause nach einem Flächentreffer zählt die Reserve für `Descent.guarded`.
- Auf der Wegscheide bleiben Reihenfolge und Kennungen der Rudel beim Verteilen der Posten erhalten. `Hunt.advance` zählt lebende Gegner je Rudel und gemeinsam mit anderen Begegnungen. `art/road.gd` löst die wartenden Figuren über die laufenden Kennungen ab.
- Mit `tools/kampfprobe.gd` lassen sich bei Seed 1873 aktive und sichtbare Gegner sowie die Zahl im Vier-Meter-Umkreis getrennt vergleichen.
