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

## Erledigt (v0.3 Weapons, Equip-System)

- [x] Branch/PR-Hygiene: v0.2 sauber als eigener PR (#1) gegen main gemerged,
      Weapons-/Character-Arbeit laeuft auf `feature/v0.3-weapons` weiter
- [x] Waffenwechsel/Equip-System: `WeaponSlot`-Component
      (`scripts/components/weapon_slot.gd`) haelt/tauscht die aktive
      Waffen-Instanz; `Player.starting_weapon` (Default Pistol) waehlt die
      Startwaffe per Szenen-Property statt hartcodiertem Kind-Node

## Offen (naechste Session, v0.3 Weapons - Rest)

- [ ] `mods`/`synergy_tags` sind reine Daten-Slots ohne Wirkung - Anwendung
      folgt mit dem Item-/Synergie-System (v0.8)
- [ ] Kein Runtime-Waffenwechsel/Pickup waehrend eines Runs - `WeaponSlot`
      unterstuetzt es technisch (`equip()` jederzeit aufrufbar), aber es gibt
      noch keinen Trigger dafuer (Pickup-Item, Levelup-Auswahl etc.)

## Nicht vergessen

- [ ] Sobald echtes Pixel-Art vorhanden ist: Platzhalter-Visuals (Chaser,
      Tileset, Waffen) ersetzen, `Assets.md` aktualisieren (Player/Aster
      bereits erledigt, siehe Assets.md)
- [ ] GUT-Testframework einbinden - `WeaponData`-Stat-Skalierung
      (`get_damage()`) ist jetzt ein fertiger erster Testkandidat
- [ ] `EnemySpawner` reagiert aktuell auf JEDES `EventBus.enemy_died`-Signal;
      sobald mehrere Spawner/Gegnertypen existieren (v0.4), braucht es eine
      spawner-eigene Zaehlung
