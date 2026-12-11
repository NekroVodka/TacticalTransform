extends Node3D
class_name BoardManager

## High-level board manager: owns grid and exposes board-level queries.

signal tile_selected(tile: HexTile)
signal tile_hovered(tile: HexTile)

@export var hex_grid: HexGrid

func _ready() -> void:
	if hex_grid == null:
		hex_grid = get_node_or_null("HexGrid") as HexGrid
	if hex_grid:
		hex_grid.tile_selected.connect(_on_tile_selected)
		hex_grid.tile_hovered.connect(_on_tile_hovered)

func _on_tile_selected(tile: HexTile) -> void:
	tile_selected.emit(tile)

func _on_tile_hovered(tile: HexTile) -> void:
	tile_hovered.emit(tile)

func get_tile(tile_id: String) -> HexTile:
	return hex_grid.get_tile(tile_id) if hex_grid else null

func get_grid() -> HexGrid:
	return hex_grid
