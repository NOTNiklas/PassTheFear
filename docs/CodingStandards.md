# Coding Standards — GDScript

## Typisierung

Statische Typisierung ist **Pflicht** fuer alle neuen Skripte: Funktions-
parameter, Rueckgabewerte und deklarierte Variablen bekommen einen Typ
(`var health: float = 100.0`, `func take_damage(amount: float) -> void`).
Ausnahme: generische Container, wo der Typ trivial variiert (z.B. `Dictionary`
in `ObjectPool`).

## Naming

- Dateien/Ordner: `snake_case.gd`, `snake_case/`
- Klassen (`class_name`): `PascalCase`
- Funktionen/Variablen: `snake_case`
- Private/interne Members: fuehrender Unterstrich (`_dash_timer`)
- Signale: Vergangenheitsform fuer "ist passiert" (`enemy_died`), keine
  `on_`-Praefixe bei Signal-Deklarationen (die sind fuer Handler-Funktionen:
  `_on_area_entered`)

## Dateigroesse & Struktur

Kein Skript soll unnoetig gross werden. Faustregel: wenn ein Skript ueber
~150 Zeilen waechst oder mehr als eine klare Verantwortung hat, in kleinere
Komponenten aufteilen (Composition, siehe TechnicalDesign.md). Verhalten in
kleine, wiederverwendbare Node-Komponenten auslagern statt in
Vererbungsketten zu giessen.

## Kommunikation zwischen Systemen

- Bevorzugt: Signale ueber `EventBus` fuer alles, was mehr als ein System
  interessiert (UI, Audio, Progression).
- Direkte Node-Referenzen (`@onready var x = $Path`) nur innerhalb einer
  Szene/eines eng gekoppelten Feature-Ordners, nie quer durch das Projekt.
- Kein Polling in `_process`/`_physics_process` fuer Zustandsaenderungen, die
  auch als Signal ausgeloest werden koennen.

## Content als Daten

Waffen/Gegner/Items/Faehigkeiten werden als `Resource`-Subklassen mit
`@export`-Feldern modelliert, konkrete Instanzen als `.tres` im jeweiligen
Feature-Ordner. Kein Hardcoding von Stat-Werten in Verhaltens-Skripten.

## Kommentare

Keine Kommentare, die erklaeren, WAS Code tut (das leisten gute Namen).
Kommentare nur fuer nicht-offensichtliches WARUM (Workarounds, Bruchgefahren,
Godot-Eigenheiten wie den Global-Class-Cache-Fallstrick in
TechnicalDesign.md).
