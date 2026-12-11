class_name TerrainTypes
extends RefCounted

## Static terrain definitions for the tactical board.
## Visuals and gameplay modifiers are data-driven so scenarios can override them.

enum TerrainType {
	NORMAL,
	WATER,
	DEBRIS,
	ELEVATED,
	IMPASSABLE,
	MINOVSKY,
	CUSTOM,
}

const DATA: Dictionary = {
	TerrainType.NORMAL: {
		"name": "Normal",
		"movement_cost": 1,
		"movement_penalty_on_enter": 0,
		"blocks_movement": false,
		"blocks_los": false,
		"accuracy_modifier_attacker": 0,
		"accuracy_modifier_target": 0,
		"elevation_offset": 0,
		"color": Color(0.22, 0.24, 0.28, 0.35),
	},
	TerrainType.WATER: {
		"name": "Water",
		"movement_cost": 1,
		"movement_penalty_on_enter": 0,
		"blocks_movement": false,
		"blocks_los": false,
		# -1 Accuracy when attacking from water, -1 when attacking a unit in water (stacking handled by combat logic)
		"accuracy_modifier_attacker": -1,
		"accuracy_modifier_target": -1,
		"elevation_offset": 0,
		"color": Color(0.12, 0.35, 0.65, 0.35),
	},
	TerrainType.DEBRIS: {
		"name": "Debris Field",
		"movement_cost": 1,
		"movement_penalty_on_enter": 0,
		"blocks_movement": false,
		"blocks_los": false,
		"accuracy_modifier_attacker": -1,
		"accuracy_modifier_target": -1,
		"elevation_offset": 0,
		"color": Color(0.45, 0.35, 0.20, 0.35),
	},
	TerrainType.ELEVATED: {
		"name": "Elevated",
		"movement_cost": 1,
		"movement_penalty_on_enter": 0,
		"blocks_movement": false,
		"blocks_los": false,
		"accuracy_modifier_attacker": 0,
		"accuracy_modifier_target": 0,
		"elevation_offset": 1,
		"color": Color(0.35, 0.40, 0.35, 0.35),
	},
	TerrainType.IMPASSABLE: {
		"name": "Impassable",
		"movement_cost": 999,
		"movement_penalty_on_enter": 0,
		"blocks_movement": true,
		"blocks_los": true,
		"accuracy_modifier_attacker": 0,
		"accuracy_modifier_target": 0,
		"elevation_offset": 0,
		"color": Color(0.55, 0.15, 0.15, 0.45),
	},
	TerrainType.MINOVSKY: {
		"name": "Minovsky Particles",
		"movement_cost": 1,
		"movement_penalty_on_enter": 0,
		"blocks_movement": false,
		"blocks_los": false,
		# -2 Accuracy for non-adjacent attacks if attacker or target is inside; does not stack.
		"accuracy_modifier_attacker": 0,
		"accuracy_modifier_target": 0,
		"minovsky_accuracy_penalty": -2,
		"elevation_offset": 0,
		"color": Color(0.45, 0.20, 0.60, 0.35),
	},
	TerrainType.CUSTOM: {
		"name": "Custom",
		"movement_cost": 1,
		"movement_penalty_on_enter": 0,
		"blocks_movement": false,
		"blocks_los": false,
		"accuracy_modifier_attacker": 0,
		"accuracy_modifier_target": 0,
		"elevation_offset": 0,
		"color": Color(0.30, 0.30, 0.30, 0.35),
	},
}

static func get_data(terrain_type: TerrainType) -> Dictionary:
	return DATA.get(terrain_type, DATA[TerrainType.NORMAL])

static func get_terrain_name(terrain_type: TerrainType) -> String:
	return String(get_data(terrain_type).get("name", "Unknown"))

static func get_movement_cost(terrain_type: TerrainType) -> int:
	return int(get_data(terrain_type).get("movement_cost", 1))

static func blocks_movement(terrain_type: TerrainType) -> bool:
	return bool(get_data(terrain_type).get("blocks_movement", false))

static func blocks_los(terrain_type: TerrainType) -> bool:
	return bool(get_data(terrain_type).get("blocks_los", false))

static func get_color(terrain_type: TerrainType) -> Color:
	return get_data(terrain_type).get("color", Color(0.2, 0.2, 0.2, 0.3))
