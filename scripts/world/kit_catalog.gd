class_name KitCatalog
extends RefCounted
## VS-01k: default collision and camera-fade settings for the Ashmark kit pieces
## (blender/environment/build_ashmark_kit.py). `LayoutProp.collider = AUTO` and `AreaBase.kit_prop`
## read them, so every placed house, wall or cliff blocks the same way without per-instance tuning.
##
## Godot space: metres, pivot on the ground, the piece's front faces +Z. A collider is the dictionary
## AreaBase.prop takes: {"box": size, "y": centre height} or {"r": radius, "h": height}, optionally
## {"shapes": [ {..., "at": centre, "ry": yaw}, ... ]} for pieces that block only in parts (the gatehouse
## passage, the mine entrance, the timber support, the chapel nave). An empty dictionary means walk-through
## decoration.
## Sizes come from the measured bounds of each piece (KIT_REFERENCE.md lists them).

const PIECES := {
	# ---------------------------------------------------------------- village
	"Village_Wall": {"col": {"box": Vector3(4.0, 3.2, 0.45)}, "occluder": true},
	"Village_Wall_Window": {"col": {"box": Vector3(4.0, 3.2, 0.45)}, "occluder": true},
	"Village_Wall_Door": {"col": {"box": Vector3(4.0, 3.2, 0.45)}, "occluder": true},
	"Village_Wall_Burned": {"col": {"box": Vector3(4.0, 3.2, 0.45)}, "occluder": true},
	"Village_Gable": {"col": {}, "occluder": true},
	"Village_Roof": {"col": {}, "occluder": true},
	"Village_Chimney": {"col": {"box": Vector3(1.0, 7.0, 1.0)}, "occluder": true},
	"Village_House_Small": {"col": {"box": Vector3(6.2, 7.0, 5.2)}, "occluder": true},
	"Village_House_Long": {"col": {"shapes": [
		{"box": Vector3(10.2, 7.4, 5.7), "at": Vector3(0, 3.7, 0)},
		{"box": Vector3(1.2, 2.2, 3.8), "at": Vector3(5.65, 1.1, 0)}]}, "occluder": true},
	"Village_House_Burned": {"col": {"box": Vector3(6.2, 4.0, 5.2)}, "occluder": true},
	"Village_Palisade": {"col": {"box": Vector3(4.1, 3.6, 0.5)}, "occluder": true},
	"Village_Watchtower": {"col": {"box": Vector3(3.0, 4.6, 3.0)}, "occluder": true},
	"Village_BellTower": {"col": {"box": Vector3(3.9, 13.0, 3.9)}, "occluder": true},
	"Village_Well": {"col": {"r": 1.25, "h": 1.1}, "occluder": false},
	"Village_Fence_Broken": {"col": {"box": Vector3(2.2, 1.0, 0.3)}, "occluder": false},
	"Village_Haystack": {"col": {"r": 1.3, "h": 2.2}, "occluder": false},
	"Village_Cart": {"col": {"box": Vector3(1.7, 1.5, 2.7)}, "occluder": false},
	"Village_Cart_Broken": {"col": {"box": Vector3(2.0, 1.5, 2.7)}, "occluder": false},
	"Village_Woodpile": {"col": {"box": Vector3(3.0, 1.5, 1.3)}, "occluder": false},
	"Village_Stall": {"col": {"box": Vector3(2.7, 1.0, 1.2)}, "occluder": false},
	"Village_Signpost": {"col": {"r": 0.2, "h": 2.6}, "occluder": false},
	# ---------------------------------------------------------------- hub additions (VS-01c)
	"Village_Chapel_Ruin": {"col": {"shapes": [
		{"box": Vector3(0.8, 6.0, 11.4), "at": Vector3(3.9, 3.0, 0.7)},
		{"box": Vector3(0.8, 4.0, 11.4), "at": Vector3(-3.9, 2.0, 0.7)},
		{"box": Vector3(3.2, 7.0, 0.9), "at": Vector3(-2.7, 3.5, 6.4)},
		{"box": Vector3(3.2, 8.0, 0.9), "at": Vector3(2.7, 4.0, 6.4)},
		{"box": Vector3(1.1, 4.7, 0.75), "at": Vector3(4.85, 2.35, 4.3)},
		{"box": Vector3(1.1, 4.7, 0.75), "at": Vector3(4.85, 2.35, 0.95)},
		{"box": Vector3(1.1, 4.7, 0.75), "at": Vector3(4.85, 2.35, -2.4)},
		{"box": Vector3(1.1, 3.0, 0.75), "at": Vector3(-4.85, 1.5, 4.3)},
		{"box": Vector3(1.1, 3.0, 0.75), "at": Vector3(-4.85, 1.5, 0.95)},
		{"box": Vector3(1.1, 3.0, 0.75), "at": Vector3(-4.85, 1.5, -2.4)},
		{"box": Vector3(1.0, 5.0, 1.0), "at": Vector3(4.6, 2.5, 7.1)},
		{"box": Vector3(1.0, 3.6, 1.0), "at": Vector3(-4.6, 1.8, 7.1)},
		{"box": Vector3(2.0, 2.4, 0.8), "at": Vector3(3.80, 1.20, -5.87), "ry": 1.795},
		{"box": Vector3(2.0, 4.2, 0.8), "at": Vector3(3.05, 2.09, -7.43), "ry": 2.244},
		{"box": Vector3(2.0, 2.9, 0.8), "at": Vector3(1.69, 1.43, -8.51), "ry": 2.693},
		{"box": Vector3(2.0, 4.9, 0.8), "at": Vector3(0.00, 2.45, -8.90), "ry": 3.142},
		{"box": Vector3(2.0, 3.3, 0.8), "at": Vector3(-1.69, 1.64, -8.51), "ry": 3.590},
		{"box": Vector3(2.0, 3.8, 0.8), "at": Vector3(-3.05, 1.92, -7.43), "ry": 4.039},
		{"box": Vector3(2.0, 3.7, 0.8), "at": Vector3(-3.80, 1.83, -5.87), "ry": 4.488},
		]}, "occluder": true},
	"Village_Shrine_Altar": {"col": {"box": Vector3(2.4, 1.3, 1.4), "at": Vector3(0, 0.65, -0.1)}, "occluder": false},
	"Village_Smithy": {"col": {"shapes": [
		{"box": Vector3(6.4, 3.0, 0.45), "at": Vector3(0, 1.5, -2.15)},
		{"box": Vector3(0.2, 3.0, 4.4), "at": Vector3(-3.18, 1.5, 0)},
		{"box": Vector3(2.1, 1.0, 1.5), "at": Vector3(1.45, 0.5, -1.25)},
		{"box": Vector3(1.0, 1.0, 0.6), "at": Vector3(-0.05, 0.5, -1.35)},
		{"box": Vector3(1.45, 0.5, 0.7), "at": Vector3(-1.75, 0.25, -1.0)},
		{"box": Vector3(0.9, 1.0, 0.6), "at": Vector3(-2.35, 0.5, 1.25)},
		{"r": 0.35, "h": 1.0, "at": Vector3(0.25, 0.5, 0.55)},
		{"box": Vector3(0.3, 3.0, 0.3), "at": Vector3(-3.1, 1.5, 2.1)},
		{"box": Vector3(0.3, 3.0, 0.3), "at": Vector3(0.0, 1.5, 2.1)},
		{"box": Vector3(0.3, 3.0, 0.3), "at": Vector3(3.1, 1.5, 2.1)}]}, "occluder": true},
	"Village_Tent_Command": {"col": {"shapes": [
		{"box": Vector3(4.8, 3.6, 6.6)},
		{"box": Vector3(0.4, 1.3, 1.5), "at": Vector3(3.0, 0.65, 2.4)}]}, "occluder": true},
	"Village_Tent": {"col": {"box": Vector3(2.4, 1.8, 2.9)}, "occluder": false},
	"Village_Wagon_Trader": {"col": {"shapes": [
		{"box": Vector3(1.9, 2.6, 2.8)},
		{"box": Vector3(2.6, 1.0, 1.2), "at": Vector3(0, 0.5, -1.9)}]}, "occluder": true},
	"Village_Palisade_Gate": {"col": {"shapes": [
		{"box": Vector3(1.4, 6.5, 1.4), "at": Vector3(-3.75, 3.25, 0)},
		{"box": Vector3(1.4, 6.5, 1.4), "at": Vector3(3.75, 3.25, 0)},
		{"box": Vector3(1.0, 5.1, 1.2), "at": Vector3(-2.55, 2.55, 0)},
		{"box": Vector3(1.0, 5.1, 1.2), "at": Vector3(2.55, 2.55, 0)},
		{"box": Vector3(1.6, 3.5, 0.5), "at": Vector3(-5.3, 1.75, 0)},
		{"box": Vector3(1.6, 3.5, 0.5), "at": Vector3(5.3, 1.75, 0)}]}, "occluder": true},
	"Village_Campfire": {"col": {"r": 0.8, "h": 0.6}, "occluder": false},
	"Village_Barrel": {"col": {"r": 0.33, "h": 1.0}, "occluder": false},
	"Village_Crate": {"col": {"box": Vector3(0.8, 0.8, 0.8)}, "occluder": false},
	"Village_Sacks": {"col": {"r": 0.45, "h": 0.9}, "occluder": false},
	"Village_Grave": {"col": {"box": Vector3(1.2, 0.5, 2.2)}, "occluder": false},
	# ---------------------------------------------------------------- fortress
	"Fort_Wall": {"col": {"box": Vector3(8.0, 6.1, 3.6), "at": Vector3(0, 3.05, 0.3)}, "occluder": true},
	"Fort_Wall_Breach": {"col": {"shapes": [
		{"box": Vector3(2.8, 6.1, 3.6), "at": Vector3(-2.6, 3.05, 0.3)},
		{"box": Vector3(2.8, 6.1, 3.6), "at": Vector3(2.6, 3.05, 0.3)}]}, "occluder": true},
	"Fort_Tower": {"col": {"r": 3.4, "h": 14.0}, "occluder": true},
	"Fort_Gatehouse": {"col": {"shapes": [
		{"box": Vector3(4.6, 12.0, 5.2), "at": Vector3(-4.9, 6.0, -0.5)},
		{"box": Vector3(4.6, 12.0, 5.2), "at": Vector3(4.9, 6.0, -0.5)},
		# VS-01f: the arch over the passage – walkable below, but the camera's fade rays find it
		{"box": Vector3(5.2, 7.0, 5.2), "at": Vector3(0.0, 8.5, -0.5)}]}, "occluder": true},
	"Fort_Stairs": {"col": {"box": Vector3(3.4, 3.3, 3.4)}, "occluder": false},
	"Fort_Banner": {"col": {}, "occluder": false},
	# ---------------------------------------------------------------- mine
	"Mine_Wall": {"col": {"box": Vector3(4.4, 5.0, 1.6)}, "occluder": true},
	"Mine_Support": {"col": {"shapes": [
		{"box": Vector3(0.4, 3.6, 0.4), "at": Vector3(-1.85, 1.8, 0)},
		{"box": Vector3(0.4, 3.6, 0.4), "at": Vector3(1.85, 1.8, 0)}]}, "occluder": false},
	"Mine_Rails": {"col": {}, "occluder": false},
	"Mine_Cart": {"col": {"box": Vector3(1.3, 1.5, 1.8)}, "occluder": false},
	"Mine_Lantern": {"col": {"r": 0.15, "h": 2.5}, "occluder": false},
	"Mine_Crystal": {"col": {"r": 0.6, "h": 1.5}, "occluder": false},
	"Mine_Ore": {"col": {"r": 0.9, "h": 0.8}, "occluder": false},
	"Mine_Entrance": {"col": {"shapes": [
		{"box": Vector3(4.6, 7.0, 4.0), "at": Vector3(-4.2, 3.5, -1.0)},
		{"box": Vector3(4.6, 7.0, 4.0), "at": Vector3(4.2, 3.5, -1.0)},
		{"box": Vector3(4.0, 4.4, 0.4), "at": Vector3(0, 2.2, -2.6)}]}, "occluder": true},
	# ---------------------------------------------------------------- nature
	"Nature_Cliff_A": {"col": {"box": Vector3(10.2, 8.0, 4.2)}, "occluder": true},
	"Nature_Cliff_B": {"col": {"box": Vector3(12.2, 6.0, 4.2)}, "occluder": true},
	"Nature_Tree_Charred_A": {"col": {"r": 0.45, "h": 4.0}, "occluder": false},
	"Nature_Tree_Charred_B": {"col": {"r": 0.45, "h": 4.0}, "occluder": false},
	"Nature_Stump": {"col": {"r": 0.5, "h": 0.8}, "occluder": false},
	"Nature_Shrub_Dead": {"col": {}, "occluder": false},
	"Nature_Log": {"col": {"box": Vector3(3.2, 0.6, 0.6)}, "occluder": false},
	"Nature_Rock_Ash": {"col": {"r": 1.2, "h": 1.5}, "occluder": false},
	# ---------------------------------------------------------------- Bloodwood (FP-09b, build_bloodwood_kit.py)
	"Blood_Tree_A": {"col": {"r": 0.45, "h": 4.0}, "occluder": false},
	"Blood_Tree_B": {"col": {"r": 0.55, "h": 4.0}, "occluder": false},
	"Blood_Tree_Giant": {"col": {"r": 2.6, "h": 8.0}, "occluder": true},
	"Blood_Tree_Hollow": {"col": {"shapes": [
		{"box": Vector3(12.0, 9.0, 4.0), "at": Vector3(0, 4.5, -4.6)},
		{"box": Vector3(3.2, 9.0, 9.0), "at": Vector3(-5.2, 4.5, 0.6)},
		{"box": Vector3(3.2, 9.0, 9.0), "at": Vector3(5.2, 4.5, 0.6)}]}, "occluder": true},
	"Blood_Thicket": {"col": {"box": Vector3(4.6, 2.4, 2.2)}, "occluder": false},
	"Blood_Thorn_Wall": {"col": {"box": Vector3(6.2, 4.0, 1.2)}, "occluder": true},
	"Blood_Roots": {"col": {}, "occluder": false},
	"Blood_Bloom": {"col": {"r": 1.6, "h": 4.5}, "occluder": false},
	"Blood_Fungus_A": {"col": {}, "occluder": false},
	"Blood_Fungus_B": {"col": {"r": 0.5, "h": 1.0}, "occluder": false},
	"Blood_Reeds": {"col": {}, "occluder": false},
	"Blood_Log": {"col": {"box": Vector3(3.6, 0.7, 0.7)}, "occluder": false},
	"Blood_Stump": {"col": {"r": 0.55, "h": 0.9}, "occluder": false},
	"Blood_Rock_Moss": {"col": {"r": 1.2, "h": 1.6}, "occluder": false},
	"Blood_Boardwalk": {"col": {}, "occluder": false},
	"Blood_Lantern": {"col": {"r": 0.35, "h": 2.6}, "occluder": false},
	"Blood_Standing_Stone": {"col": {"box": Vector3(1.4, 3.2, 1.0)}, "occluder": false},
	"Root_Wall": {"col": {"box": Vector3(4.4, 5.0, 1.6)}, "occluder": true},
	"Root_Pillar": {"col": {"r": 0.9, "h": 5.5}, "occluder": true},
	"Root_Arch": {"col": {"shapes": [
		{"box": Vector3(1.4, 5.0, 1.2), "at": Vector3(-3.6, 2.5, 0)},
		{"box": Vector3(1.4, 5.0, 1.2), "at": Vector3(3.6, 2.5, 0)}]}, "occluder": false},
	"Root_Heart_Sac": {"col": {"r": 0.85, "h": 2.0}, "occluder": false},
	"Root_Sphincter": {"col": {"shapes": [
		{"box": Vector3(1.6, 5.5, 1.2), "at": Vector3(-3.3, 2.75, 0)},
		{"box": Vector3(1.6, 5.5, 1.2), "at": Vector3(3.3, 2.75, 0)}]}, "occluder": true},
	# ---------------------------------------------------------------- Sunken Crown (FP-10b, build_sunken_kit.py)
	"Sunk_Column": {"col": {"r": 0.9, "h": 6.4}, "occluder": true},
	"Sunk_Column_Broken": {"col": {"shapes": [
		{"r": 0.9, "h": 2.8, "at": Vector3(0, 1.4, 0)},
		{"box": Vector3(1.2, 1.25, 1.25), "at": Vector3(1.6, 0.62, 0.4)}]}, "occluder": false},
	"Sunk_Column_Fallen": {"col": {"box": Vector3(6.0, 1.25, 1.3)}, "occluder": false},
	"Sunk_Arch": {"col": {"shapes": [
		{"box": Vector3(1.9, 4.6, 1.7), "at": Vector3(-3.9, 2.3, 0)},
		{"box": Vector3(1.9, 4.6, 1.7), "at": Vector3(3.9, 2.3, 0)}]}, "occluder": false},
	"Sunk_Wall": {"col": {"box": Vector3(6.0, 4.5, 1.2)}, "occluder": true},
	"Sunk_Wall_Ruin": {"col": {"shapes": [
		{"box": Vector3(2.4, 3.4, 1.2), "at": Vector3(-1.8, 1.7, 0)},
		{"box": Vector3(1.8, 1.6, 1.2), "at": Vector3(2.1, 0.8, 0)}]}, "occluder": true},
	"Sunk_Floor_Slab": {"col": {}, "occluder": false},
	"Sunk_Stairs": {"col": {"box": Vector3(4.3, 1.6, 3.0)}, "occluder": false},
	"Sunk_Statue_King": {"col": {"box": Vector3(2.4, 6.0, 2.4)}, "occluder": true},
	"Sunk_Statue_Fallen": {"col": {"r": 1.4, "h": 2.6}, "occluder": false},
	"Sunk_Obelisk": {"col": {"box": Vector3(1.5, 4.6, 1.5)}, "occluder": false},
	"Sunk_Brazier": {"col": {"r": 0.55, "h": 1.6}, "occluder": false},
	"Sunk_Pearl_Altar": {"col": {"box": Vector3(2.6, 1.8, 2.0)}, "occluder": false},
	"Sunk_Sluice": {"col": {"box": Vector3(1.2, 2.4, 1.0), "at": Vector3(0, 1.2, -0.1)}, "occluder": false},
	"Sunk_Vault_Door": {"col": {"shapes": [
		{"box": Vector3(1.8, 5.4, 1.6), "at": Vector3(-2.7, 2.7, 0)},
		{"box": Vector3(1.8, 5.4, 1.6), "at": Vector3(2.7, 2.7, 0)}]}, "occluder": true},
	"Sunk_Treasure": {"col": {"r": 1.1, "h": 0.8}, "occluder": false},
	"Sunk_Boat_Wreck": {"col": {"box": Vector3(7.0, 2.4, 1.6), "at": Vector3(0, 1.2, -1.0)}, "occluder": false},
	"Sunk_Kelp_A": {"col": {}, "occluder": false},
	"Sunk_Kelp_B": {"col": {}, "occluder": false},
	"Sunk_Coral_A": {"col": {"r": 0.6, "h": 1.4}, "occluder": false},
	"Sunk_Coral_Fan": {"col": {"r": 0.5, "h": 1.0}, "occluder": false},
	"Sunk_Shells": {"col": {}, "occluder": false},
	"Sunk_Rock_Barnacle": {"col": {"r": 1.1, "h": 1.4}, "occluder": false},
	# ---------------------------------------------------------------- Ember Waste (FP-11b, build_ember_kit.py)
	"Waste_Dune": {"col": {}, "occluder": false},
	"Waste_Rock_Spire": {"col": {"r": 1.3, "h": 6.4}, "occluder": true},
	"Waste_Basalt_Columns": {"col": {"r": 1.4, "h": 4.0}, "occluder": false},
	"Waste_Obsidian_Shards": {"col": {"r": 1.0, "h": 2.4}, "occluder": false},
	"Waste_Temple_Wall": {"col": {"box": Vector3(6.0, 4.2, 1.2)}, "occluder": true},
	"Waste_Temple_Wall_Ruin": {"col": {"shapes": [
		{"box": Vector3(2.2, 3.2, 1.2), "at": Vector3(-1.9, 1.6, 0)},
		{"box": Vector3(1.6, 1.4, 1.2), "at": Vector3(2.2, 0.7, 0)}]}, "occluder": true},
	"Waste_Temple_Column": {"col": {"r": 0.8, "h": 5.6}, "occluder": true},
	"Waste_Temple_Column_Fallen": {"col": {"box": Vector3(6.0, 1.0, 1.2)}, "occluder": false},
	"Waste_Gate_Arch": {"col": {"shapes": [
		{"box": Vector3(2.2, 5.0, 1.8), "at": Vector3(-3.6, 2.5, 0)},
		{"box": Vector3(2.2, 5.0, 1.8), "at": Vector3(3.6, 2.5, 0)}]}, "occluder": false},
	"Waste_Temple_Stairs": {"col": {"box": Vector3(5.4, 1.6, 3.0)}, "occluder": false},
	"Waste_Sun_Pillar": {"col": {"box": Vector3(1.6, 5.4, 1.6)}, "occluder": false},
	"Waste_Brass_Wreck": {"col": {"box": Vector3(4.2, 2.4, 2.6), "at": Vector3(0.1, 1.2, 0)}, "occluder": false},
	"Waste_Gear_Giant": {"col": {"box": Vector3(4.4, 3.8, 0.9), "at": Vector3(0, 1.9, 0)}, "occluder": false},
	"Waste_Gears_Scatter": {"col": {}, "occluder": false},
	"Waste_Pipes": {"col": {"box": Vector3(6.2, 1.6, 1.4), "at": Vector3(0, 0.8, -0.05)}, "occluder": false},
	"Waste_Valve": {"col": {"box": Vector3(1.2, 2.2, 1.0), "at": Vector3(0, 1.1, 0)}, "occluder": false},
	"Waste_Forge_Anvil": {"col": {"box": Vector3(1.6, 1.5, 1.2), "at": Vector3(0, 0.75, 0)}, "occluder": false},
	"Waste_Forge_Furnace": {"col": {"r": 1.3, "h": 3.2}, "occluder": false},
	"Waste_Lava_Channel": {"col": {}, "occluder": false},
	"Waste_Lava_Pool": {"col": {}, "occluder": false},
	"Waste_Heat_Vent": {"col": {}, "occluder": false},
	"Waste_Wyrm_Ribs": {"col": {}, "occluder": false},
	"Waste_Wyrm_Skull": {"col": {"r": 1.4, "h": 2.0}, "occluder": false},
	# FP-12b, the City of Echoes (REGION_CITY_OF_ECHOES.md §8.1): facades, the colonnade, the clock tower and the
	# archive shelves block and fade; the arch and the bridge block only at their piers and parapets
	"Echo_Facade": {"col": {"box": Vector3(6.2, 8.6, 1.2)}, "occluder": true},
	"Echo_Facade_Ruin": {"col": {"shapes": [
		{"box": Vector3(2.3, 5.6, 1.2), "at": Vector3(-1.9, 2.8, 0)},
		{"box": Vector3(1.7, 2.0, 1.2), "at": Vector3(2.2, 1.0, 0)}]}, "occluder": true},
	"Echo_Colonnade": {"col": {"shapes": [
		{"box": Vector3(1.2, 6.2, 1.2), "at": Vector3(-2.6, 3.1, 0)},
		{"box": Vector3(1.2, 6.2, 1.2), "at": Vector3(0, 3.1, 0)},
		{"box": Vector3(1.2, 6.2, 1.2), "at": Vector3(2.6, 3.1, 0)}]}, "occluder": true},
	"Echo_Column_Broken": {"col": {"r": 0.65, "h": 2.6}, "occluder": false},
	"Echo_Arch": {"col": {"shapes": [
		{"box": Vector3(2.3, 7.2, 2.6), "at": Vector3(-3.2, 3.6, 0)},
		{"box": Vector3(2.3, 7.2, 2.6), "at": Vector3(3.2, 3.6, 0)}]}, "occluder": false},
	"Echo_Stairs": {"col": {"box": Vector3(5.8, 1.6, 3.0)}, "occluder": false},
	"Echo_Balustrade": {"col": {"box": Vector3(4.4, 1.2, 0.5)}, "occluder": false},
	"Echo_Bridge": {"col": {"shapes": [
		{"box": Vector3(0.6, 1.3, 9.2), "at": Vector3(-2.05, 0.65, 0)},
		{"box": Vector3(0.6, 1.3, 9.2), "at": Vector3(2.05, 0.65, 0)}]}, "occluder": false},
	"Echo_Clock_Tower": {"col": {"box": Vector3(3.2, 12.0, 3.2)}, "occluder": true},
	"Echo_Clock_Gears": {"col": {"box": Vector3(3.4, 2.9, 1.3), "at": Vector3(0, 1.45, 0)}, "occluder": false},
	"Echo_Archive_Shelf": {"col": {"box": Vector3(3.4, 4.3, 0.9)}, "occluder": true},
	"Echo_Lectern": {"col": {"r": 0.45, "h": 1.3}, "occluder": false},
	"Echo_Statue": {"col": {"box": Vector3(1.9, 5.4, 1.9)}, "occluder": false},
	"Echo_Statue_Fallen": {"col": {"r": 1.0, "h": 1.2}, "occluder": false},
	"Echo_Street_Lamp": {"col": {"r": 0.3, "h": 4.0}, "occluder": false},
	"Echo_Mirror": {"col": {"box": Vector3(2.2, 2.9, 0.9), "at": Vector3(0, 1.45, 0)}, "occluder": false},
	"Echo_Mirror_Shards": {"col": {}, "occluder": false},
	"Echo_Memory_Crystal": {"col": {"r": 0.9, "h": 2.4}, "occluder": false},
	"Echo_Fountain": {"col": {"r": 2.4, "h": 1.0}, "occluder": false},
	"Echo_Rubble": {"col": {}, "occluder": false},
	"Echo_Time_Rift": {"col": {}, "occluder": false},
	# FP-13b, the Rift (REGION_THE_RIFT.md §8.1): the large island, the wall and the alien spire block and fade; the
	# bridges, the impossible arch and the portal block only at their parapets, piers and side stones; floating
	# things above head height, the fractured platform and the gravity well are walk-through
	"Rift_Island_Large": {"col": {"r": 1.2, "h": 3.0}, "occluder": true},
	"Rift_Island_Small": {"col": {}, "occluder": false},
	"Rift_Rock": {"col": {"r": 1.3, "h": 2.0}, "occluder": false},
	"Rift_Wall": {"col": {"box": Vector3(6.0, 5.0, 1.8)}, "occluder": true},
	"Rift_Debris": {"col": {}, "occluder": false},
	"Rift_Crystal_Cluster": {"col": {"r": 0.9, "h": 2.0}, "occluder": false},
	"Rift_Crystal_Spire": {"col": {"r": 0.85, "h": 5.0}, "occluder": false},
	"Rift_Obelisk": {"col": {"box": Vector3(2.2, 4.2, 2.2)}, "occluder": false},
	"Rift_Spire_Alien": {"col": {"r": 1.1, "h": 7.4}, "occluder": true},
	"Rift_Tendrils": {"col": {"r": 0.9, "h": 2.4}, "occluder": false},
	"Rift_Bridge": {"col": {"shapes": [
		{"box": Vector3(0.5, 1.3, 9.0), "at": Vector3(-1.7, 0.65, 0)},
		{"box": Vector3(0.5, 1.3, 9.0), "at": Vector3(1.7, 0.65, 0)}]}, "occluder": false},
	"Rift_Bridge_Broken": {"col": {"shapes": [
		{"box": Vector3(0.5, 1.3, 9.0), "at": Vector3(-1.7, 0.65, 0)},
		{"box": Vector3(0.5, 1.3, 9.0), "at": Vector3(1.7, 0.65, 0)},
		{"box": Vector3(2.9, 2.0, 2.4), "at": Vector3(0, 1.0, 0)}]}, "occluder": false},
	"Rift_Arch_Impossible": {"col": {"shapes": [
		{"box": Vector3(1.6, 5.2, 1.6), "at": Vector3(-2.8, 2.6, 0)},
		{"box": Vector3(1.6, 5.2, 1.6), "at": Vector3(2.8, 2.6, 0)}]}, "occluder": false},
	"Rift_Stairs": {"col": {"box": Vector3(3.2, 1.5, 3.0)}, "occluder": false},
	"Rift_Platform_Fractured": {"col": {}, "occluder": false},
	"Rift_Portal": {"col": {"shapes": [
		{"box": Vector3(0.8, 4.6, 1.2), "at": Vector3(-2.0, 2.3, 0)},
		{"box": Vector3(0.8, 4.6, 1.2), "at": Vector3(2.0, 2.3, 0)}]}, "occluder": false},
	"Rift_Anchor": {"col": {"r": 0.7, "h": 3.4}, "occluder": false},
	"Rift_Orrery": {"col": {"r": 1.4, "h": 4.6}, "occluder": false},
	"Rift_Beacon": {"col": {"r": 0.45, "h": 3.6}, "occluder": false},
	"Rift_Gravity_Well": {"col": {}, "occluder": false},
	"Rift_Column_Ruin": {"col": {"r": 0.6, "h": 2.0}, "occluder": false},
	# FP-14b, the Heart Beneath the World (REGION_HEART_BENEATH.md §8.1): the wall, the chamber wall, the skull and the
	# heart block and fade; the single rib blocks only at its root, the rib cage at its four feet and the Heart Gate
	# at its piers (the passages stay open); the vein roots, the ash mound and the inversion ring are walk-through
	"Heart_Rock": {"col": {"r": 1.3, "h": 2.0}, "occluder": false},
	"Heart_Wall": {"col": {"box": Vector3(6.0, 5.0, 1.8)}, "occluder": true},
	"Heart_Chamber_Wall": {"col": {"box": Vector3(6.0, 6.0, 1.8)}, "occluder": true},
	"Heart_Rib": {"col": {"shapes": [{"box": Vector3(1.3, 3.0, 1.1), "at": Vector3(-2.5, 1.5, 0)}]}, "occluder": false},
	"Heart_Ribcage": {"col": {"shapes": [
		{"box": Vector3(0.9, 2.6, 0.9), "at": Vector3(-2.55, 1.3, -1.3)},
		{"box": Vector3(0.9, 2.6, 0.9), "at": Vector3(2.55, 1.3, -1.3)},
		{"box": Vector3(0.9, 2.6, 0.9), "at": Vector3(-2.55, 1.3, 1.3)},
		{"box": Vector3(0.9, 2.6, 0.9), "at": Vector3(2.55, 1.3, 1.3)}]}, "occluder": false},
	"Heart_Spine": {"col": {"box": Vector3(7.0, 1.4, 1.4)}, "occluder": false},
	"Heart_Skull": {"col": {"shapes": [
		{"box": Vector3(3.2, 3.2, 3.4), "at": Vector3(0, 1.6, -0.6)},
		{"box": Vector3(1.9, 1.5, 2.1), "at": Vector3(0, 0.75, 1.8)}]}, "occluder": true},
	"Heart_Fossil_Shell": {"col": {"box": Vector3(3.2, 3.0, 1.4)}, "occluder": false},
	"Heart_Vein_Pillar": {"col": {"r": 0.95, "h": 6.6}, "occluder": false},
	"Heart_Vein_Root": {"col": {}, "occluder": false},
	"Heart_Vein_Clamp": {"col": {"box": Vector3(2.8, 2.4, 1.2)}, "occluder": false},
	"Heart_Ember_Crystal": {"col": {"r": 0.9, "h": 2.0}, "occluder": false},
	"Heart_Ash_Mound": {"col": {}, "occluder": false},
	"Heart_Obelisk": {"col": {"box": Vector3(2.0, 4.6, 1.4)}, "occluder": false},
	"Heart_Altar": {"col": {"r": 1.3, "h": 1.6}, "occluder": false},
	"Heart_Gate": {"col": {"shapes": [
		{"box": Vector3(1.3, 2.6, 1.5), "at": Vector3(-2.45, 1.3, 0)},
		{"box": Vector3(1.3, 2.6, 1.5), "at": Vector3(2.45, 1.3, 0)}]}, "occluder": false},
	"Heart_Stairs": {"col": {"box": Vector3(3.2, 1.5, 3.0)}, "occluder": false},
	"Heart_Inversion": {"col": {}, "occluder": false},
	"Heart_Pod": {"col": {"r": 1.0, "h": 1.8}, "occluder": false},
	"Heart_Core": {"col": {"r": 2.2, "h": 5.6}, "occluder": true},
}


static func has(piece: String) -> bool:
	return PIECES.has(piece)


## The default collider of a kit piece ({} for decoration or an unknown piece).
static func collider(piece: String) -> Dictionary:
	return PIECES.get(piece, {}).get("col", {})


## Whether the camera fades the piece when it stands between the camera and the player.
static func occluder(piece: String) -> bool:
	return bool(PIECES.get(piece, {}).get("occluder", false))
