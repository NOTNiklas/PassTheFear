# Game Design Document — Project Eclipse (Arbeitstitel)

## Vision

Ein Bullet-Hell-Roguelite, in dem jeder Run sich anders anfuehlt, weil jede
Build-Kombination aus Waffen, Faehigkeiten und Items das Gameplay spuerbar
veraendert. Inspiration: Brotato (Build-Vielfalt, Tempo), Enter the Gungeon
(Bullet-Hell-Praezision, Telegraphing), Vampire Survivors (Power-Fantasie im
Late-Game), Hades (Boss-Choreografie, Meta-Progression), Nuclear Throne
(Brutalitaet, Tempo). Wir kopieren keines davon 1:1 — eigene Welt, eigene
Regeln, eigenes Zahlensystem.

## Design-Pillars (Prioritaetsreihenfolge, siehe CLAUDE-Vorgabe)

1. **Spielgefuehl** — Bewegung (inkl. Dash) muss sich ab dem ersten Prototyp
   gut anfuehlen, bevor irgendein Content draufkommt.
2. **Performance** — 60 FPS auf Intel-Onboard-Grafik, auch mit hunderten
   Gegnern/Projektilen. Nicht verhandelbar.
3. **Saubere Architektur** — kleine Komponenten statt Monolith-Skripte.
4. **Modularitaet** — neue Waffen/Gegner/Items sind Daten (Resources), kein
   Copy-Paste-Code.
5. **Erweiterbarkeit** — Ordnerstruktur und Autoloads sind auf Wochen/Monate
   Weiterentwicklung ausgelegt.
6. **Content** — kommt erst, wenn die Systeme darunter stabil sind.
7. **Polish** — VFX/Audio/Juice zum Schluss pro Feature, nicht vorher.

## Gameplay-Loop

Start Run -> Kaempfen -> XP sammeln -> Level Up -> Upgrade waehlen ->
Elite-Gegner -> Boss -> Neues Biom -> Meta-Progression -> Naechster Run

(Aktueller Implementierungsstand: siehe Roadmap.md — v0.1 deckt nur
Bewegung/Testraum ab, der Rest folgt Meilenstein fuer Meilenstein.)

## Charaktere, Waffen, Gegner, Bosse, Faehigkeiten, Items, Biome

Diese Systeme werden jeweils erst dokumentiert, sobald ihr Meilenstein
begonnen wird (v0.3 Waffen, v0.4 Gegner, v0.5 Bosse, v0.6 Charaktere, v0.7
Faehigkeiten, v0.8 Items, Biome laufend ab v0.4). Platzhalter-Kapitel ohne
Inhalt sind schlechter als gar keine — deshalb bleibt dieser Abschnitt bis
dahin bewusst kurz.

## Arbeitstitel & Namensfindung

"Project Eclipse" ist ein Arbeitstitel. Kandidaten fuer einen finalen Namen
werden gesammelt, sobald genug Identitaet (Biome, Antagonist, visueller Stil)
feststeht — vermutlich ab v0.5/v0.6. Vorschlaege werden hier ergaenzt.
