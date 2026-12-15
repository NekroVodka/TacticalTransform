extends Node
class_name BattleUI

## Actualización de paneles de UI separados.
## Responsabilidad única: escribir texto y colores en los controles de la escena.

@onready var tile_info_label: RichTextLabel = null
@onready var unit_info_label: RichTextLabel = null
@onready var controls_label: Label = null
@onready var status_label: Label = null
@onready var mode_label: Label = null

func set_controls(controls_label_in: Label, tile_info_in: RichTextLabel, unit_info_in: RichTextLabel,
                  status_in: Label, mode_in: Label) -> void:
	controls_label = controls_label_in
	tile_info_label = tile_info_in
	unit_info_label = unit_info_in
	status_label = status_in
	mode_label = mode_in

func show_tile_info(tile: HexTile, hover: bool, hex_grid: HexGrid) -> void:
	if tile_info_label == null:
		return
	var prefix := "[b]Hovered Tile[/b]\n" if hover else "[b]Selected Tile[/b]\n"
	var neighbors := hex_grid.get_neighbor_ids(tile.tile_id)
	var neighbors_text := ", ".join(neighbors) if neighbors.size() > 0 else "None"
	var unit_hint := ""
	if tile.occupying_unit is Unit:
		var u := tile.occupying_unit as Unit
		unit_hint = "\nUnit on tile: %s (Player %d)" % [u.unit_data.display_name, u.owner_player_id]
	var info := ""
	info += prefix
	info += "ID: %s\n" % tile.tile_id
	info += "Column: %s  Row: %d\n" % [String.chr(65 + tile.column_index), tile.row_index + 1]
	info += "Axial: (q=%d, r=%d)\n" % [tile.axial_coordinates.x, tile.axial_coordinates.y]
	info += "World: (%.2f, %.2f, %.2f)\n" % [tile.global_position.x, tile.global_position.y, tile.global_position.z]
	info += "Terrain: %s\n" % TerrainTypes.get_terrain_name(tile.terrain_type)
	info += "Elevation: %d\n" % tile.elevation
	info += "Passable: %s\n" % ("Yes" if tile.is_passable else "No")
	info += "Occupied: %s\n" % ("Yes" if tile.is_occupied else "No")
	info += "Neighbors (%d): %s" % [neighbors.size(), neighbors_text]
	info += unit_hint
	tile_info_label.text = info

func show_unit_info(unit: Unit) -> void:
	if unit_info_label == null:
		return
	if unit == null:
		unit_info_label.text = "[b]Ninguna unidad activa[/b]"
		return
	var tile_text := unit.current_tile.tile_id if unit.current_tile else "Reserva"
	var deployed := "Desplegado" if unit.is_deployed else "En reserva"
	unit_info_label.text = "[b]%s[/b]\nJugador: %d\nEstado: %s\nHP: %d / %d\nTimeline: %d\nTile: %s" % [
		unit.unit_data.display_name if unit.unit_data else "Unknown",
		unit.owner_player_id,
		deployed,
		unit.hp,
		unit.unit_data.hp_max if unit.unit_data else 0,
		unit.timeline_position,
		tile_text
	]

func set_mode(text: String) -> void:
	if mode_label:
		mode_label.text = text

func set_status(text: String) -> void:
	if status_label:
		status_label.text = text

func set_controls_help(text: String) -> void:
	if controls_label:
		controls_label.text = text
