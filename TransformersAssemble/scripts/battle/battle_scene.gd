extends Node3D

## Battle scene controller (prototype).
## - Renders the 3D tactical board (203 hexes)
## - Allows tile selection/inspection
## - Places a placeholder 3D unit and shows reachable movement range
## - Animates unit movement along a path

@onready var board_manager: BoardManager = %BoardManager
@onready var hex_grid: HexGrid = %HexGrid
@onready var tactical_camera: TacticalCamera = %TacticalCamera
@onready var unit: Node3D = %PrototypeUnit
@onready var selection_marker: MeshInstance3D = %SelectionMarker

# UI
@onready var tile_info_label: RichTextLabel = %TileInfoLabel
@onready var unit_info_label: RichTextLabel = %UnitInfoLabel
@onready var controls_label: Label = %ControlsLabel
@onready var status_label: Label = %StatusLabel
@onready var back_button: Button = %BackButton
@onready var reset_camera_button: Button = %ResetCameraButton
@onready var toggle_coords_button: Button = %ToggleCoordsButton
@onready var mode_label: Label = %ModeLabel

# Prototype unit state (simple for Stage 1-4 foundation)
var unit_tile: HexTile = null
var is_moving: bool = false
var move_path: Array[HexTile] = []
var move_speed: float = 6.0
var selected_mode: String = "inspect" # inspect / move

func _ready() -> void:
	_connect_signals()
	_setup_ui()
	_initialize_board_state()
	_apply_faction_theme_to_ui()
	_configure_ui_mouse_filters()

func _connect_signals() -> void:
	back_button.pressed.connect(_on_back_pressed)
	reset_camera_button.pressed.connect(_on_reset_camera_pressed)
	toggle_coords_button.pressed.connect(_on_toggle_coords_pressed)

func _unhandled_input(event: InputEvent) -> void:
	if is_moving:
		return
	if event is InputEventMouseMotion:
		var hover_tile := _pick_tile_from_mouse(event.position)
		# If hovering the unit, treat as hovering its tile
		if _pick_unit_from_mouse(event.position) and unit_tile:
			hover_tile = unit_tile
		_update_hover(hover_tile)
		if hover_tile:
			_show_tile_info(hover_tile, true)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			# If clicking the unit, select its tile directly
			if _pick_unit_from_mouse(mb.position) and unit_tile:
				hex_grid.select_tile(unit_tile)
				_on_tile_selected(unit_tile)
				return

			var clicked_tile := _pick_tile_from_mouse(mb.position)
			if clicked_tile:
				hex_grid.select_tile(clicked_tile)
				_on_tile_selected(clicked_tile)

func _update_hover(new_tile: HexTile) -> void:
	var prev := hex_grid.hovered_tile
	if prev == new_tile:
		return
	# Clear previous hover visual
	if prev and is_instance_valid(prev) and prev != hex_grid.selected_tile:
		if prev.current_state == HexTile.TileState.HOVER:
			prev.set_tile_state(prev.base_state)
	hex_grid.hovered_tile = new_tile
	# Apply new hover visual
	if new_tile and is_instance_valid(new_tile) and new_tile != hex_grid.selected_tile:
		new_tile.set_tile_state(HexTile.TileState.HOVER)

func _pick_unit_from_mouse(mouse_pos: Vector2) -> Node:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var from := cam.project_ray_origin(mouse_pos)
	var dir := cam.project_ray_normal(mouse_pos)
	var to := from + dir * 500.0
	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var result := space_state.intersect_ray(query)
	if result.is_empty():
		return null
	var collider: Object = result.get("collider")
	if collider is Node:
		var node := collider as Node
		if node == unit or node.get_parent() == unit:
			return unit
		# StaticBody3D under PrototypeUnit
		if unit != null and unit.is_ancestor_of(node):
			return unit
	return null

func _pick_tile_from_mouse(mouse_pos: Vector2) -> HexTile:
	# Robust tile picking: intersect mouse ray with board plane (y=0) then convert to axial.
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var from := cam.project_ray_origin(mouse_pos)
	var dir := cam.project_ray_normal(mouse_pos)
	if absf(dir.y) < 0.0001:
		return null
	var t := (0.0 - from.y) / dir.y
	if t < 0.0:
		return null
	var hit: Vector3 = from + dir * t
	# Convert world point to grid-local point
	var local := hex_grid.to_local(hit)
	return hex_grid.get_tile_at_world_local(local)

func _pick_object_from_mouse(mouse_pos: Vector2) -> Object:
	# Kept for compatibility if needed later
	var tile := _pick_tile_from_mouse(mouse_pos)
	return tile

func _setup_ui() -> void:
	controls_label.text = "LMB: Select tile / move unit  |  RMB drag: Orbit camera  |  MMB drag: Pan  |  WASD: Pan  |  Q/E: Rotate  |  Wheel/R/F: Zoom"
	status_label.text = ""
	mode_label.text = "Mode: Select a tile. Click the unit tile to show movement range."
	_update_unit_info()

func _initialize_board_state() -> void:
	# Validate grid
	var report: Dictionary = hex_grid.validate_grid()
	print("[BattleScene] Grid validation: ", report)
	status_label.text = "Grid: %d/%d tiles" % [int(report.get("tile_count", 0)), int(report.get("expected", 203))]

	# Mark a few terrain examples to demonstrate data-driven tiles (non-destructive)
	_apply_demo_terrain()

	# Place prototype unit on H07 (center-ish) if exists, else A01
	var start_tile := hex_grid.get_tile("H07")
	if start_tile == null:
		start_tile = hex_grid.get_tile("A01")
	_place_unit_on_tile(start_tile, true)

	# Focus camera on unit
	if unit_tile:
		tactical_camera.focus_on(unit_tile.global_position, true)

func _apply_demo_terrain() -> void:
	# Small sample layout to show terrain system (visual + data). Does not affect grid geometry.
	var water_ids := ["G06", "G07", "H06", "I06", "I07"]
	for id in water_ids:
		var t := hex_grid.get_tile(id)
		if t:
			t.set_terrain(TerrainTypes.TerrainType.WATER)

	var debris_ids := ["F08", "F09", "G09"]
	for id in debris_ids:
		var t := hex_grid.get_tile(id)
		if t:
			t.set_terrain(TerrainTypes.TerrainType.DEBRIS)

	var impassable_ids := ["D07", "D08", "E07"]
	for id in impassable_ids:
		var t := hex_grid.get_tile(id)
		if t:
			t.set_terrain(TerrainTypes.TerrainType.IMPASSABLE)
			t.set_base_state(HexTile.TileState.BLOCKED)
			t.set_tile_state(HexTile.TileState.BLOCKED)

	var minovsky_ids := ["J06", "J07", "K06"]
	for id in minovsky_ids:
		var t := hex_grid.get_tile(id)
		if t:
			t.set_terrain(TerrainTypes.TerrainType.MINOVSKY)

	# Mark an objective tile example
	var objective := hex_grid.get_tile("I08")
	if objective:
		objective.is_target = true
		objective.set_base_state(HexTile.TileState.OBJECTIVE)
		objective.set_tile_state(HexTile.TileState.OBJECTIVE)

func _place_unit_on_tile(tile: HexTile, instant: bool) -> void:
	if tile == null:
		return
	# Clear old occupancy
	if unit_tile:
		unit_tile.set_occupant(null)
	unit_tile = tile
	unit_tile.set_occupant(unit)
	var target_pos := tile.global_position + Vector3(0, 0.25, 0)
	if instant:
		unit.global_position = target_pos
	else:
		unit.global_position = target_pos
	_update_unit_info()

func _on_tile_hovered(tile: HexTile) -> void:
	if is_moving:
		return
	_show_tile_info(tile, true)

func _on_tile_selected(tile: HexTile) -> void:
	if is_moving:
		return

	_show_tile_info(tile, false)

	# Move selection marker
	selection_marker.visible = true
	selection_marker.global_position = tile.global_position + Vector3(0, 0.06, 0)

	# If clicking on the unit tile: show movement range (Advance = 3 as prototype)
	if tile == unit_tile:
		_show_movement_range()
		mode_label.text = "Mode: Movement range shown (Advance 3). Click a green tile to move."
		status_label.text = "Unit selected on %s" % tile.tile_id
		return

	# If a movement tile is selected and reachable, move
	if tile.base_state == HexTile.TileState.MOVEMENT and unit_tile != null:
		var path := _build_simple_path(unit_tile, tile, 3)
		if path.is_empty():
			status_label.text = "No valid path to %s." % tile.tile_id
			return
		_start_move(path)
		return

	# Otherwise just inspect
	hex_grid.clear_highlights()
	mode_label.text = "Mode: Inspect. Click the unit tile to show movement range."
	status_label.text = "Selected tile: %s" % tile.tile_id

func _show_movement_range() -> void:
	hex_grid.clear_highlights()
	var reachable := hex_grid.get_reachable_tiles(unit_tile, 3, false, true)
	# Filter out occupied tiles (already done) and keep passable
	var filtered: Array[HexTile] = []
	for t in reachable:
		if t.is_passable and not t.is_occupied:
			filtered.append(t)
	hex_grid.highlight_tiles(filtered, HexTile.TileState.MOVEMENT)
	# Keep selected marker on unit
	hex_grid.select_tile(unit_tile)

func _build_simple_path(start: HexTile, goal: HexTile, max_cost: int) -> Array[HexTile]:
	# Simple BFS path reconstruction on hex grid (sufficient for prototype).
	# Respects passability and occupancy for destination; allows traversing empty passable tiles.
	var queue: Array[HexTile] = [start]
	var came_from: Dictionary = {}
	var cost_so_far: Dictionary = {}
	var start_key := _key(start)
	came_from[start_key] = null
	cost_so_far[start_key] = 0

	while not queue.is_empty():
		# pop lowest cost
		var best_i := 0
		for i in range(1, queue.size()):
			if int(cost_so_far[_key(queue[i])]) < int(cost_so_far[_key(queue[best_i])]):
				best_i = i
		var current: HexTile = queue.pop_at(best_i)
		if current == goal:
			break
		for next in hex_grid.get_neighbors(current):
			if not next.is_passable:
				continue
			if next.is_occupied and next != goal:
				continue
			var step_cost := maxi(1, next.movement_cost)
			if next.elevation > current.elevation:
				step_cost += (next.elevation - current.elevation)
			var new_cost := int(cost_so_far[_key(current)]) + step_cost
			if new_cost > max_cost:
				continue
			var nk := _key(next)
			if not cost_so_far.has(nk) or new_cost < int(cost_so_far[nk]):
				cost_so_far[nk] = new_cost
				came_from[nk] = current
				queue.append(next)

	var goal_key := _key(goal)
	if not came_from.has(goal_key):
		return []

	# Reconstruct
	var path: Array[HexTile] = []
	var cur: Variant = goal
	while cur != null:
		var cur_tile := cur as HexTile
		path.insert(0, cur_tile)
		cur = came_from.get(_key(cur_tile), null)

	# Remove start tile
	if not path.is_empty() and path[0] == start:
		path.remove_at(0)
	return path

func _key(tile: HexTile) -> String:
	return tile.tile_id

func _start_move(path: Array[HexTile]) -> void:
	move_path = path
	is_moving = true
	hex_grid.clear_highlights()
	mode_label.text = "Mode: Moving..."
	status_label.text = "Moving to %s" % path[path.size() - 1].tile_id

func _process(delta: float) -> void:
	if not is_moving:
		return
	if move_path.is_empty():
		_finish_move()
		return

	var next_tile := move_path[0]
	var target_pos := next_tile.global_position + Vector3(0, 0.25, 0)
	var step := move_speed * delta
	var dist := unit.global_position.distance_to(target_pos)
	if dist <= step:
		unit.global_position = target_pos
		# Update occupancy as we step (simple)
		if unit_tile:
			unit_tile.set_occupant(null)
		unit_tile = next_tile
		unit_tile.set_occupant(unit)
		move_path.remove_at(0)
		_update_unit_info()
	else:
		var dir := (target_pos - unit.global_position).normalized()
		unit.global_position += dir * step
		# Face movement direction (simple yaw)
		if dir.length() > 0.001:
			var look_target := unit.global_position + Vector3(dir.x, 0, dir.z)
			if look_target.distance_to(unit.global_position) > 0.01:
				unit.look_at(look_target, Vector3.UP)
				unit.rotate_y(PI) # Adjust if model faces opposite direction

func _finish_move() -> void:
	is_moving = false
	move_path.clear()
	mode_label.text = "Mode: Inspect. Click the unit tile to show movement range."
	status_label.text = "Move complete. Unit is on %s." % (unit_tile.tile_id if unit_tile else "?")
	_update_unit_info()

func _show_tile_info(tile: HexTile, hover: bool) -> void:
	var prefix := "[b]Hovered Tile[/b]\n" if hover else "[b]Selected Tile[/b]\n"
	var neighbors := hex_grid.get_neighbor_ids(tile.tile_id)
	var neighbors_text := ", ".join(neighbors) if neighbors.size() > 0 else "None"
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
	tile_info_label.text = info

func _update_unit_info() -> void:
	var tile_text := unit_tile.tile_id if unit_tile else "None"
	unit_info_label.text = "[b]Prototype Unit[/b]\nName: Autobot Scout\nFaction: %s\nHP: 10 / 10\nTimeline: 2\nMove (Advance): 3\nCurrent Tile: %s" % [GameSettings.get_faction_name(), tile_text]

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_reset_camera_pressed() -> void:
	if unit_tile:
		tactical_camera.focus_on(unit_tile.global_position, false)
		tactical_camera.set_zoom(24.0)

func _on_toggle_coords_pressed() -> void:
	hex_grid.show_coordinates = not hex_grid.show_coordinates
	toggle_coords_button.text = "Tile IDs: ON" if hex_grid.show_coordinates else "Tile IDs: OFF"

func _apply_faction_theme_to_ui() -> void:
	# Subtle UI tint to respect faction selection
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
	for panel in [%LeftPanel, %RightPanel, %BottomPanel]:
		(panel as PanelContainer).add_theme_stylebox_override("panel", panel_style)

	mode_label.add_theme_color_override("font_color", c["accent"])
	status_label.add_theme_color_override("font_color", c["text"])
	controls_label.add_theme_color_override("font_color", c["text_muted"])
	tile_info_label.add_theme_color_override("default_color", c["text"])
	unit_info_label.add_theme_color_override("default_color", c["text"])

func _configure_ui_mouse_filters() -> void:
	# Let mouse events pass through non-interactive UI so camera orbit and tile picking work.
	# Buttons remain interactive (STOP). Everything else should ignore mouse so 3D gets it.
	_apply_mouse_filter_recursive($UI)

func _apply_mouse_filter_recursive(node: Node) -> void:
	if node is BaseButton:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_STOP
	elif node is Range:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_STOP
	elif node is LineEdit or node is TextEdit:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_STOP
	elif node is Control:
		# Containers, panels, labels, rich text: do not block board/camera input.
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_apply_mouse_filter_recursive(child)
