# TODO — Kurzfristig

## Erledigt (v0.3 Weapons, Kern-Implementierung)

- [x] `WeaponData`-Resource-Basisklasse (Level, Seltenheit, Mods,
      Synergie-Tags) - `resources/weapon_data.gd`
- [x] Pistol auf `WeaponData` umstellen (Verhalten jetzt generisch in
      `weapons/_shared/ranged_weapon.gd`, `pistol.gd` entfernt)
- [x] Zweite Startwaffe zum Testen der Datenschicht - `weapons/shotgun/`
      (4 Pellets, 30 Grad Streuung, testet den Multi-Pellet-Pfad, den Pistol
      nicht beruehrt)
- [x] Erste Rarity-Stufen + einfache Stat-Skalierung (`WeaponData.get_damage()`,
      siehe Balancing.md fuer die Werte)

## Offen (naechste Session, v0.3 Weapons - Rest)

- [ ] Branch/PR-Hygiene nachholen: Weapons-Arbeit lief auf
      `feature/v0.2-combat-arena` weiter (v0.2 ist noch nicht gemerged) -
      vor v0.4 klaeren, ob rueckwirkend aufgeteilt wird oder beide
      Meilensteine gemeinsam in einem PR landen
- [ ] Waffenwechsel/Equip-System (Shotgun liegt bislang nur als eigene Szene
      vor, ist noch nicht in Player/Arena eingebunden)
- [ ] `mods`/`synergy_tags` sind reine Daten-Slots ohne Wirkung - Anwendung
      folgt mit dem Item-/Synergie-System (v0.8)

## Nicht vergessen

- [ ] Sobald echtes Pixel-Art vorhanden ist: Platzhalter-Visuals (Chaser,
      Tileset, Waffen) ersetzen, `Assets.md` aktualisieren (Player/Aster
      bereits erledigt, siehe Assets.md)
- [ ] GUT-Testframework einbinden - `WeaponData`-Stat-Skalierung
      (`get_damage()`) ist jetzt ein fertiger erster Testkandidat
- [ ] `EnemySpawner` reagiert aktuell auf JEDES `EventBus.enemy_died`-Signal;
      sobald mehrere Spawner/Gegnertypen existieren (v0.4), braucht es eine
      spawner-eigene Zaehlung
