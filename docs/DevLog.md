# Dev Log

## Bootstrap-Session

Repo `NOTNiklas/PassTheFear` war leer (kein main-Branch). Lokal
initialisiert, Godot-4.7-Projektgerüst inkl. Ordnerstruktur, Autoloads,
Basis-Komponenten, Doku-Suite angelegt und als einmaliger Direct-Push auf
`main` gebracht (Ausnahme: fuer den allerersten Commit gibt es noch keinen
Base-Branch, gegen den ein PR moeglich waere — ab jetzt laeuft alles ueber
Branch/PR/Merge).

Entscheidung dokumentiert in TechnicalDesign.md: Testraum nutzt bewusst
keine TileMap ohne echtes Tile-Art (Bruchrisiko durch von Hand geschriebenes
TileSet), sondern simple Primitiven bis zum Biom-Meilenstein.

## v0.1-Implementierung

Player (8-Richtungs-Movement + Dash + einfache FSM), Kamera (Kind des
Spielers, raumgebundene Limits ueber `test_room.gd`), Testraum, alle drei
Autoloads. Headless mit der lokal gefundenen
`Godot_v4.7.1-stable_win64_console.exe` verifiziert:
`--headless --path . --quit-after 20` laeuft ohne SCRIPT ERROR/ERROR, Exit
Code 0. (Hinweis: der allererste headless-Lauf eines frischen Projekts
meldet faelschlich fehlende `class_name`-Typen, bis einmal der globale
Klassen-Cache aufgebaut wurde — siehe KnownIssues.md. Kein echter Bug, tritt
beim normalen Editor-Oeffnen ebenfalls automatisch auf und loest sich dort
genauso.)

Naechster Schritt: manueller Spieltest im Godot-Editor durch den Nutzer,
dann PR-Merge, danach v0.2 (Combat) in neuer Session.
