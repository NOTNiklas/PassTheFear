# Known Issues

Keine bekannten Probleme in v0.1.

## Beobachtungspunkt (kein Bug, aber im Auge behalten)

Beim allerersten headless-Start eines frisch geklonten Projekts (bevor der
Godot-Editor je geoeffnet wurde) meldet die Engine faelschlicherweise
`Could not find type "HealthComponent"/"HitboxComponent" in the current
scope`, weil der globale `class_name`-Cache noch nicht existiert. Verschwindet
nach dem ersten normalen Oeffnen im Editor automatisch (siehe
TechnicalDesign.md, Abschnitt Verifikation). Kein Handlungsbedarf.
