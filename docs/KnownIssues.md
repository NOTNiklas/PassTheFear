# Known Issues

Keine bekannten Probleme in v0.1.

## Beobachtungspunkt (kein Bug, aber im Auge behalten)

Beim allerersten headless-Start eines frisch geklonten Projekts (bevor der
Godot-Editor je geoeffnet wurde) meldet die Engine faelschlicherweise
`Could not find type "HealthComponent"/"HitboxComponent" in the current
scope`, weil der globale `class_name`-Cache noch nicht existiert. Verschwindet
nach dem ersten normalen Oeffnen im Editor automatisch (siehe
TechnicalDesign.md, Abschnitt Verifikation). Kein Handlungsbedarf.

## Beobachtungspunkt (kein Bug): Leak-Warnungen beim Shutdown

Beim Beenden meldet die Engine `RID allocations ... were leaked at exit`
und aehnliche Warnungen. Ursache: `ObjectPool` haelt vorinstanzierte
Bullets/Chaser ausserhalb des Szenenbaums; diese werden beim Prozessende
nicht explizit ueber `queue_free()` freigegeben, weil der Pool selbst kein
Autoload-Cleanup dafuer hat. Kein Gameplay-Bug (tritt nur beim Beenden auf,
keine Auswirkung waehrend des Spielens) - wird nicht behoben, solange es
kosmetisch bleibt. Falls es spaeter stoert (z.B. Editor-Warnungen beim
Stoppen des Testlaufs), liesse sich ein `ObjectPool._exit_tree()` ergaenzen,
das alle gepoolten Instanzen freigibt.
