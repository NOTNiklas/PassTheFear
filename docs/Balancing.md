# Balancing — Project Eclipse

## Waffen-Rarity (ab v0.3)

`WeaponData.get_damage()` skaliert Basisschaden ueber zwei unabhaengige
Faktoren (`resources/weapon_data.gd`):

- **Level:** `+10% Basisschaden pro Level ueber 1` (linear,
  `LEVEL_DAMAGE_STEP = 0.1`)
- **Rarity:** fester Multiplikator pro Stufe

| Rarity      | Multiplikator |
|-------------|----------------|
| Common      | x1.00          |
| Uncommon    | x1.15          |
| Rare        | x1.35          |
| Epic        | x1.60          |
| Legendary   | x2.00          |

Fire-Rate skaliert aktuell nicht mit Level/Rarity (`get_fire_rate()` gibt
`base_fire_rate` unveraendert zurueck) - bewusst einfach gehalten, bis ein
zweiter skalierender Stat tatsaechlich gebraucht wird.

Aktuelle Startwaffen-Basiswerte:

| Waffe    | Rarity   | Schaden/Pellet | Feuerrate | Pellets | Streuung |
|----------|----------|----------------|-----------|---------|----------|
| Pistol   | Common   | 8.0            | 0.18s     | 1       | 0 Grad   |
| Shotgun  | Uncommon | 5.0            | 0.60s     | 4       | 30 Grad  |

## Noch offen

Dieser Abschnitt wird weiter befuellt mit:

- XP-Kurve / Level-Schwellen
- Gegner-Skalierung pro Wave/Biom-Tier
- Elite-/Boss-Multiplikatoren

Bewusst leer gehalten statt mit Platzhalter-Zahlen gefuellt, die spaeter
verwirren wuerden.
