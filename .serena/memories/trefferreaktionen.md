# Trefferreaktionen

- In `game/duel.gd` führen `_hit` und `_react` zum Effekt in `art/battle_effects.gd`. `_enter_room` richtet die Bodenhöhe ein. `_clear_remains` räumt die Spuren beim Ortswechsel auf.
- `art/hit_particles.gd` bündelt Flugbahnen und Blutspuren getrennt. Beide Shader verwenden `art/hit_trajectory.gdshaderinc` für übereinstimmende Auftrefforte. Die Spielzeit steuert die Trocknung. Beim Unterqueren der Brücke verschwinden die Spuren mit dem Deck.
- `Fighter.health_lost` meldet den begrenzten Lebensverlust vor `damaged`. Die Zahlen im HUD zählen Teiltreffer zusammen. Die Figur reagiert einmal je Takt. Bei Rückstoß ist die Spiellogik dem sichtbaren Wandkontakt voraus.
- `tests/test_hit_response.gd` prüft auch Wandspuren und den Flug nach dem Tod. Instanzdaten lassen sich nur mit Grafikgerät zurücklesen. `tools/kampfprobe.gd` erfasst Sichtbarkeit und Reichweite. `tests/measure.gd` misst im Export die Bildzeiten mit Skeletten und zusätzlich mit Blut und Explosionen.
