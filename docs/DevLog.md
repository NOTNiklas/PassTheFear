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

## v0.2-Implementierung

Nutzer wollte kombiniert mit Combat direkt eine "coole Map" - bewusste
Scope-Erweiterung gegenueber der urspruenglichen Roadmap-Formulierung (dort
war die erste richtige Arena Teil von v0.4/Biom). Sinnvoll kombiniert, weil
Combat-Testing ohne Deckung/Sichtlinien wenig aussagt.

Tileset per Pillow (Python) prozedural generiert (`assets/sprites/placeholder/generate_tiles.py`)
statt externer Quelle - vollstaendig reproduzierbar, keine Lizenzfragen.

Kritische Entscheidung: TileMapLayer-Zelldaten NICHT von Hand ins .tscn-
Textformat kodiert (Bruchrisiko, binaeres Format). Stattdessen
`utilities/arena_bake.gd` geschrieben - ein per Godot-CLI ausfuehrbares Tool,
das die echte `TileMapLayer.set_cell()`-API nutzt und die Szene danach neu
speichert. Beim ersten Versuch schlug das fehl, weil das neu generierte PNG
noch nicht importiert war (`--headless --editor --quit-after N` importiert
Texturen nicht zuverlaessig headless) - geloest mit dem dedizierten
`--headless --import`-Flag, das den Import synchron abschliesst. Nach dem
Fix: sauberer Bake-Lauf, TileSet-ext_resource korrekt erhalten.

Vollstaendige Verifikation: `--headless --path . --quit-after 300` (5s
simulierte Physik, genug damit ein Chaser den Spieler erreicht und
Kontaktschaden/Hurtbox-Kollision tatsaechlich durchlaeuft) - 0 SCRIPT ERROR,
Exit Code 0. Die gemeldeten RID-/ObjectDB-Leaks beim Shutdown kommen vom
warmgelaufenen ObjectPool (Instanzen ausserhalb des Baums werden beim
Prozessende nicht explizit freigegeben) - kosmetisch, siehe KnownIssues.md.

Naechster Schritt: manueller Spieltest im Editor durch den Nutzer, dann
Merge des PRs, danach v0.3 (datengetriebenes Waffensystem) in neuer Session.
