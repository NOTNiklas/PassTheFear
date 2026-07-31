# TODO — Kurzfristig

## Offen (naechste Session, v0.3 Weapons)

- [ ] `WeaponData`-Resource-Basisklasse (Level, Seltenheit, Mods,
      Synergie-Tags) - `resources/weapon_data.gd`
- [ ] Pistol auf `WeaponData` umstellen (aktuell noch hart codierte
      `@export`-Werte in `pistol.gd`)
- [ ] Mindestens eine zweite Startwaffe zum Testen der Datenschicht
- [ ] Erste Rarity-Stufen + einfache Stat-Skalierung

## Nicht vergessen

- [ ] Sobald echtes Pixel-Art vorhanden ist: Platzhalter-Visuals (Player,
      Chaser, Tileset) ersetzen, `Assets.md` aktualisieren
- [ ] GUT-Testframework einbinden, sobald v0.3 testbare Logik liefert
      (Stat-Skalierung waere ein guter erster Kandidat)
- [ ] `EnemySpawner` reagiert aktuell auf JEDES `EventBus.enemy_died`-Signal;
      sobald mehrere Spawner/Gegnertypen existieren (v0.4), braucht es eine
      spawner-eigene Zaehlung
