# Roadmap — Project Eclipse

Regel: Jeder Meilenstein haelt das Projekt vollstaendig spielbar. Kein
Meilenstein beginnt, bevor der vorherige getestet, dokumentiert und gemergt
ist.

- [x] **v0.1 — Spielbarer Kern**: Projektgerüst, Autoloads (EventBus,
      GameManager, ObjectPool), Basis-Komponenten (Health/Hitbox/Hurtbox),
      Spieler mit 8-Richtungs-Movement + Dash, Kamera, Testraum.
- [x] **v0.2 — Combat + erste Arena**: Gepooltes Projektil-System, Startwaffe
      (Pistol, ohne Rarity/Evolution), Chaser-Testgegner mit Kontaktschaden,
      Enemy-Spawner, HUD (HP-Balken), TileMapLayer-Arena mit Deckungs-Objekten
      (ueber Bake-Tool erzeugt statt handkodiertem Tile-Format).
- [ ] **v0.3 — Weapons**: Datengetriebenes Waffensystem (`WeaponData`
      Resource: Level, Seltenheit, Mods, Synergie-Tags), mehrere Startwaffen.
- [ ] **v0.4 — Enemies**: KI-Basisklassen (Nahkampf, Fernkampf, Fliegend,
      Panzer, Beschwoerer), Spawner, erstes richtiges Biom-Setting (Forest).
- [ ] **v0.5 — Bosses**: Mehrphasiger Boss mit Telegraph-System, Schwachpunkte,
      Belohnungslogik.
- [ ] **v0.6 — Characters**: Mehrere Helden mit Passiv/Startwaffe/Faehigkeit,
      Freischaltbedingungen.
- [ ] **v0.7 — Abilities**: Dash ist bereits in v0.1 gelandet; hier folgen
      Teleport, Turm, Drohne, Blitz, Meteor, Feuer/Gift/Eis, Zeitlupe,
      Orbitalwaffen, Beschwoerungen — unabhaengig skalierbar.
- [ ] **v0.8 — Items**: Passiv/Aktiv/Legendaer/Relikte/Artefakte/verfluchte
      Items, erste Synergien.
- [ ] **v0.9 — Progression**: Permanente Meta-Freischaltungen (Waffen, Helden,
      Biome, Faehigkeiten, Schwierigkeitsgrade), Save-System.
- [ ] **v1.0 — Steam Ready Alpha**: Alle Kernsysteme vorhanden, Balancing-Pass,
      Options-Menu, Input-Rebinding, Controller-Support-Check.
- [ ] **v1.1 — Biome-Expansion I**: Factory, Laboratory.
- [ ] **v1.2 — Biome-Expansion II**: Snow, Desert.
- [ ] **v1.3 — Biome-Expansion III**: Void, Hell.
- [ ] **v1.4 — Elite- & Event-System**: Elite-Gegner-Varianten, Raum-Events,
      Umgebungsgefahren pro Biom.
- [ ] **v1.5 — Audio-Pass**: Musik/SFX pro Biom, adaptive Layer.
- [ ] **v1.6 — VFX/Juice-Pass**: Hit-Feedback, Screen-Shake-Budget,
      Partikel-Grenzen (Performance-Review Pflicht vor Merge).
- [ ] **v1.7 — Accessibility & UX**: Farbenblind-Modi, Schriftgroesse,
      Tastatur-/Controller-Remapping-UI.
- [ ] **v1.8 — Performance-Haerte-Test**: Stresstest mit hunderten Gegnern +
      Projektilen auf Zielhardware, Profiling-Pass.
- [ ] **v1.9 — Content-Vollstaendigkeit**: Alle geplanten Waffen/Gegner/Items
      final, Balancing-Pass ueber das Gesamtspiel.
- [ ] **v2.0 — Expansion**: Neuer Biom-Zyklus / New-Game-Plus-Modifikatoren,
      je nach Spielerfeedback aus v1.0-Playtests.

## Namenskonvention Feature-Branches

`feature/vX.Y-kurzbeschreibung`, ein PR pro Meilenstein (Ausnahme: der
einmalige Bootstrap-Commit, der `main` ueberhaupt erst erzeugt hat).
