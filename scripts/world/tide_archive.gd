extends AreaBase
## The Tide Archive (FP-10f): the tide-mages' flooded library under the Causeway, six chambers joined by
## corridors. Two rune obelisks (the Stacks, the Scriptorium) wake the rune lock of the Sealed Stair, the
## way down to the Pearl Vaults; the Reading Pool's whirlpools hide an ambush; a rune vault holds the
## archive's share of S3. Authored in scenes/world/tide_archive.tscn, composed by
## tools/layout/areas/tide_archive.gd. documentation/gameplay/REGION_SUNKEN_CROWN.md §4.4

const OBELISKS: Array[String] = ["archive_obelisk_a", "archive_obelisk_b"]
const VAULT_FLAG := "archive_vault"


func _init() -> void:
	area_id = "tide_archive"


func populate() -> void:
	EventBus.world_flag_changed.connect(_on_flag)


static func woken_obelisks() -> int:
	var n := 0
	for f in OBELISKS:
		if GameState.has_flag(f):
			n += 1
	return n


func _on_flag(flag: String, on: bool) -> void:
	if not on or not OBELISKS.has(flag) or not is_inside_tree():
		return
	var n := woken_obelisks()
	if n == OBELISKS.size():
		EventBus.message.emit("Both rune locks burn. Below the archive, the Sealed Stair's vault door rolls aside.",
			Color(0.6, 0.95, 0.9))
	else:
		EventBus.message.emit("Rune locks woken: %d / %d" % [n, OBELISKS.size()], Color(0.6, 0.95, 0.9))
