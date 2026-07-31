# Changelog

## [v0.1] — Spielbarer Kern

### Added

- Godot-4.7-Projektgrundgerüst (Compatibility-Renderer, Pixel-Art-Viewport
  480x270 mit Integer-Scaling)
- Autoloads: `EventBus`, `GameManager`, `ObjectPool`
- Basis-Komponenten: `HealthComponent`, `HitboxComponent`, `HurtboxComponent`
- Spieler: 8-Richtungs-Movement, Dash (Cooldown + kurze FSM: Idle/Move/Dash)
- Kamera (Kind des Spielers, Smoothing, raumgebundene Limits)
- Testraum (Boden/Waende als Primitiven, kein Combat)
- Vollstaendige lebende Dokumentation (dieses Verzeichnis)
