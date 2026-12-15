extends RefCounted

## UI helper for battle scene (incremental extraction).

var _scene: Node = null
var _controls_label: Label
var _status_label: Label
var _mode_label: Label
var _tile_info_label: RichTextLabel
var _unit_info_label: RichTextLabel
var _toggle_coords_button: Button
var _left_panel: PanelContainer
var _right_panel: PanelContainer
var _bottom_panel: PanelContainer
var _ui_root: Node

func setup(scene: Node) -> void:
	_scene = scene
	_controls_label = scene.get_node("%ControlsLabel")
	_status_label = scene.get_node("%StatusLabel")
	_mode_label = scene.get_node("%ModeLabel")
	_tile_info_label = scene.get_node("%TileInfoLabel")
	_unit_info_label = scene.get_node("%UnitInfoLabel")
	_toggle_coords_button = scene.get_node("%ToggleCoordsButton")
	_left_panel = scene.get_node("%LeftPanel")
	_right_panel = scene.get_node("%RightPanel")
	_bottom_panel = scene.get_node("%BottomPanel")
	_ui_root = scene.get_node("UI")

func setup_initial_ui() -> void:
	_controls_label.text = "LMB: select/move/attack | Space: Dash (2 TL) | Enter: pass | Esc: cancel Dash | RMB drag: orbit | MMB drag: pan | WASD: pan | Q/E: rotate | Wheel/R/F: zoom"
	_status_label.text = "Prototipo: mueve (1 casilla/rango) y luego ataca o pulsa Enter para pasar."
	_mode_label.text = "Esperando activacion..."
	_unit_info_label.text = "[b]Ninguna unidad activa[/b]"

func apply_faction_theme() -> void:
	var c := GameSettings.get_theme_colors()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(c["panel"]).darkened(0.1)
	panel_style.border_color = Color(c["accent"])
	panel_style.set_border_width_all(1)
	panel_style.set_content_margin_all(8)
	panel_style.corner_radius_top_left = 6
	panel_style.corner_radius_top_right = 6
	panel_style.corner_radius_bottom_left = 6
	panel_style.corner_radius_bottom_right = 6
	for panel in [_left_panel, _right_panel, _bottom_panel]:
		(panel as PanelContainer).add_theme_stylebox_override("panel", panel_style)

	_mode_label.add_theme_color_override("font_color", c["accent"])
	_status_label.add_theme_color_override("font_color", c["text"])
	_controls_label.add_theme_color_override("font_color", c["text_muted"])
	_tile_info_label.add_theme_color_override("default_color", c["text"])
	_unit_info_label.add_theme_color_override("default_color", c["text"])

func configure_mouse_filters() -> void:
	_apply_mouse_filter_recursive(_ui_root)

func _apply_mouse_filter_recursive(node: Node) -> void:
	if node is BaseButton:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_STOP
	elif node is Range:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_STOP
	elif node is LineEdit or node is TextEdit:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_STOP
	elif node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_apply_mouse_filter_recursive(child)

func set_status(text: String) -> void:
	_status_label.text = text

func set_mode(text: String) -> void:
	_mode_label.text = text

func set_toggle_coords_text(show: bool) -> void:
	_toggle_coords_button.text = "Tile IDs: ON" if show else "Tile IDs: OFF"

func set_unit_info_text(text: String) -> void:
	_unit_info_label.text = text

func set_tile_info_text(text: String) -> void:
	_tile_info_label.text = text

func show_tile_info(tile, hover: bool, hex_grid) -> void:
	if tile == null:
		return
	var prefix := "[b]Hovered Tile[/b]\n" if hover else "[b]Selected Tile[/b]\n"
	var neighbors = hex_grid.get_neighbor_ids(tile.tile_id)
	var neighbors_text := ", ".join(neighbors) if neighbors.size() > 0 else "None"
	var unit_hint := ""
	if tile.occupying_unit is Unit:
		var u = tile.occupying_unit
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
	_tile_info_label.text = info

func update_unit_info(active_unit, p_unit = null) -> void:
	var u = p_unit if p_unit else active_unit
	if u == null:
		_unit_info_label.text = "[b]Ninguna unidad activa[/b]"
		return
	var tile_text = u.current_tile.tile_id if u.current_tile else "Reserva"
	var deployed = "Desplegado" if u.is_deployed else "En reserva"
	_unit_info_label.text = "[b]%s[/b]\nJugador: %d\nEstado: %s\nHP: %d / %d\nTimeline: %d\nTile: %s" % [
		u.unit_data.display_name if u.unit_data else "Unknown",
		u.owner_player_id,
		deployed,
		u.hp,
		u.unit_data.hp_max if u.unit_data else 0,
		u.timeline_position,
		tile_text
	]

func update_turn_ui(next_unit) -> void:
	if next_unit:
		_mode_label.text = "Turno: %s (Jugador %d, Timeline %d)" % [
			next_unit.unit_data.display_name if next_unit.unit_data else "?",
			next_unit.owner_player_id,
			next_unit.timeline_position
		]
	else:
		_mode_label.text = "Turno: Esperando unidades..."
