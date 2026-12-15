extends Node3D

## Battle scene controller (Stage 3: Timeline + activaciones reguladas por GameState).
## - Renderiza el tablero táctico (203 hexes)
## - Gestiona varias unidades (Array[Unit]) con owner_player_id (Jugador 1 / Jugador 2)
## - Solo se activa la unidad que le toca según GameState (Timeline 2 Phases x 10 espacios)
## - Despliegue desde Base en la primera activación
## - Al terminar el movimiento (Advance), la activación termina y avanza 1 espacio de Timeline

@onready var board_manager: BoardManager = %BoardManager
@onready var hex_grid: HexGrid = %HexGrid
@onready var tactical_camera: TacticalCamera = %TacticalCamera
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

# --- Estado de unidades ---
var units: Array[Unit] = []          # Todas las unidades instanciadas
var active_unit: Unit = null         # Unidad que está activando ahora (según GameState)
var current_player_id: int = 1       # Sincronizado con GameState

# --- Bases de despliegue (placeholder hasta escenarios reales) ---
var base_tile_p1: HexTile = null
var base_tile_p2: HexTile = null

# --- Estado de movimiento (animación) ---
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
	_update_turn_ui()

func _connect_signals() -> void:
	back_button.pressed.connect(_on_back_pressed)
	reset_camera_button.pressed.connect(_on_reset_camera_pressed)
	toggle_coords_button.pressed.connect(_on_toggle_coords_pressed)

	# Señales del grid
	hex_grid.tile_selected.connect(_on_tile_selected)
	hex_grid.tile_hovered.connect(_on_tile_hovered)

	# Señales de GameState
	GameState.unit_activated.connect(_on_game_state_unit_activated)
	GameState.activation_ended.connect(_on_game_state_activation_ended)
	GameState.timeline_space_changed.connect(_on_timeline_space_changed)
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.game_ended_signal.connect(_on_game_ended)

func _setup_ui() -> void:
	controls_label.text = "LMB: Seleccionar / mover unidad activa  |  RMB drag: Orbitar  |  MMB drag: Pan  |  WASD: Pan  |  Q/E: Rotar  |  Wheel/R/F: Zoom"
	status_label.text = ""
	mode_label.text = "Esperando activación..."
	_update_unit_info()

func _initialize_board_state() -> void:
	# Validar grid
	var report: Dictionary = hex_grid.validate_grid()
	print("[BattleScene] Grid validation: ", report)
	status_label.text = "Grid: %d/%d tiles" % [int(report.get("tile_count", 0)), int(report.get("expected", 203))]

	# Terreno de demostración
	_apply_demo_terrain()

	# Bases de despliegue (placeholder)
	var base_tile_p1: HexTile = hex_grid.get_tile("A01")
	var base_tile_p2: HexTile = hex_grid.get_tile("O14")

	# --- Crear unidades en RESERVA (no desplegadas aún) ---
	var data_p1 := UnitData.new()
	data_p1.unit_id = "P1_SCOUT_01"
	data_p1.display_name = "Autobot Scout"
	data_p1.faction = 0  # Autobots
	data_p1.hp_max = 10
	data_p1.vp_value = 5
	data_p1.timeline_start = 1

	var data_p2 := UnitData.new()
	data_p2.unit_id = "P2_SCOUT_01"
	data_p2.display_name = "Decepticon Scout"
	data_p2.faction = 1  # Decepticons
	data_p2.hp_max = 10
	data_p2.vp_value = 5
	data_p2.timeline_start = 1

	_spawn_unit(data_p1, 1, null)  # null = en reserva
	_spawn_unit(data_p2, 2, null)  # null = en reserva

	# No seleccionar unidad automáticamente; GameState decide quién activa
	_update_turn_ui()
	_update_unit_info()

func _spawn_unit(p_data: UnitData, p_owner: int, p_start_tile: HexTile) -> void:
	var unit_scene: PackedScene = load("res://scenes/units/unit.tscn")
	var unit_instance: Unit = unit_scene.instantiate() as Unit
	add_child(unit_instance)

	# Crear en reserva si no hay tile de inicio
	if p_start_tile == null:
		unit_instance.setup(p_data, p_owner, null)
		unit_instance.is_deployed = false
	else:
		unit_instance.setup(p_data, p_owner, p_start_tile)
		unit_instance.is_deployed = true

	units.append(unit_instance)
	GameState.register_unit(unit_instance)

	# Conectar señales
	unit_instance.unit_selected.connect(_select_unit)
	unit_instance.unit_moved.connect(_on_unit_moved)
	unit_instance.unit_defeated.connect(_on_unit_defeated)
	unit_instance.unit_damaged.connect(_on_unit_damaged)

# --- Selección de unidad (inspección y activación) ---

func _select_unit(p_unit: Unit) -> void:
	if p_unit == null:
		return

	# Solo la unidad activa según GameState puede ser seleccionada para movimiento
	var next_unit := GameState.get_next_activating_unit()
	if next_unit != null and p_unit != next_unit:
		status_label.text = "No es el turno de %s. Le toca a %s (Jugador %d)." % [
			p_unit.unit_data.display_name if p_unit.unit_data else "?",
			next_unit.unit_data.display_name if next_unit.unit_data else "?",
			next_unit.owner_player_id
		]
		# Aún así mostrar su info para inspección
		_show_unit_info(p_unit)
		return

	# Esta es la unidad activa: notificar a GameState para iniciar activación oficial
	if active_unit == p_unit and p_unit.is_deployed:
		return
	GameState.start_activation(p_unit)
	# La señal unit_activated se encarga de configurar active_unit, cámara y rango
	selection_marker.visible = true
	selection_marker.global_position = active_unit.current_tile.global_position + Vector3(0, 0.06, 0)
	_show_movement_range()
	mode_label.text = "Mode: Unidad activa: %s (Jugador %d). Mueve a un hex verde o espera a terminar activación." % [active_unit.unit_data.display_name, active_unit.owner_player_id]
	status_label.text = "Activando: %s en %s" % [active_unit.unit_data.display_name, active_unit.current_tile.tile_id]
	_show_unit_info(active_unit)

func _deploy_unit_from_base(p_unit: Unit) -> void:
	var base: HexTile = base_tile_p1 if p_unit.owner_player_id == 1 else base_tile_p2
	if base == null:
		status_label.text = "No se encontró base para despliegue del Jugador %d." % p_unit.owner_player_id
		return
	# Desplegar en la base
	p_unit.place_on_tile(base)
	p_unit.is_deployed = true
	hex_grid.select_tile(base)
	selection_marker.visible = true
	selection_marker.global_position = base.global_position + Vector3(0, 0.06, 0)
	_show_movement_range()
	mode_label.text = "%s desplegado en %s. Mueve a un hex verde." % [p_unit.unit_data.display_name, base.tile_id]
	status_label.text = "Desplegado: %s en %s" % [p_unit.unit_data.display_name, base.tile_id]
	_show_unit_info(p_unit)

func _deselect_unit() -> void:
	active_unit = null
	hex_grid.deselect()
	hex_grid.clear_highlights()
	selection_marker.visible = false
	mode_label.text = "Esperando activación..."
	status_label.text = ""
	_show_unit_info(null)

# --- Señales de GameState ---

func _on_game_state_unit_activated(p_unit: Unit) -> void:
	if p_unit == null:
		return
	active_unit = p_unit
	current_player_id = p_unit.owner_player_id
	_update_turn_ui()

	# Si no está desplegada, desplegar automáticamente en su base (primera activación)
	if not p_unit.is_deployed:
		_deploy_unit_from_base(p_unit)
		return

	if p_unit.current_tile:
		tactical_camera.focus_on(p_unit.current_tile.global_position, false)
		hex_grid.select_tile(p_unit.current_tile)
		selection_marker.visible = true
		selection_marker.global_position = p_unit.current_tile.global_position + Vector3(0, 0.06, 0)
		_show_movement_range()
		_show_unit_info(p_unit)

func _on_game_state_activation_ended(p_unit: Unit) -> void:
	if active_unit == p_unit:
		_deselect_unit()
	# Siguiente unidad según Timeline
	var next_unit := GameState.get_next_activating_unit()
	if next_unit != null:
		_select_unit(next_unit)
	else:
		_update_turn_ui()

func _on_timeline_space_changed(space: int, phase: int) -> void:
	status_label.text = "Timeline: Phase %d, espacio %d" % [phase, space]
	_update_turn_ui()

func _on_phase_changed(phase: int) -> void:
	status_label.text = "Phase %d iniciada" % phase

func _on_game_ended(winner_player_id: int) -> void:
	mode_label.text = "Partida terminada. Ganador: Jugador %d" % winner_player_id
	status_label.text = "VP P1: %d | VP P2: %d" % [GameState.get_vp(1), GameState.get_vp(2)]

# --- Movimiento ---

func _on_tile_selected(tile: HexTile) -> void:
	if is_moving:
		return

	_show_tile_info(tile, false)

	# Mover selection marker
	selection_marker.visible = true
	selection_marker.global_position = tile.global_position + Vector3(0, 0.06, 0)

	# ¿Hay una unidad en este tile?
	var unit_on_tile := tile.occupying_unit
	if unit_on_tile is Unit:
		_select_unit(unit_on_tile as Unit)
		return

	# Si hay unidad activa y el tile es de movimiento, moverla
	if active_unit != null and active_unit.is_deployed and tile.base_state == HexTile.TileState.MOVEMENT:
		var path := _build_simple_path(active_unit.current_tile, tile, 3)
		if path.is_empty():
			status_label.text = "No hay camino válido a %s." % tile.tile_id
			return
		_start_move(path)
		return

	# Solo inspección
	hex_grid.clear_highlights()
	if active_unit != null:
		hex_grid.select_tile(active_unit.current_tile)
		_show_movement_range()
	mode_label.text = "Mode: Inspección. Unidad activa: %s." % (active_unit.unit_data.display_name if active_unit else "Ninguna")
	status_label.text = "Selected tile: %s" % tile.tile_id

func _show_movement_range() -> void:
	if active_unit == null or not active_unit.is_deployed:
		return
	hex_grid.clear_highlights()
	var reachable := hex_grid.get_reachable_tiles(active_unit.current_tile, 3, false, true)
	var filtered: Array[HexTile] = []
	for t in reachable:
		if t.is_passable and not t.is_occupied:
			filtered.append(t)
	hex_grid.highlight_tiles(filtered, HexTile.TileState.MOVEMENT)
	hex_grid.select_tile(active_unit.current_tile)

func _build_simple_path(start: HexTile, goal: HexTile, max_cost: int) -> Array[HexTile]:
	var queue: Array[HexTile] = [start]
	var came_from: Dictionary = {}
	var cost_so_far: Dictionary = {}
	var start_key := _key(start)
	came_from[start_key] = null
	cost_so_far[start_key] = 0

	while not queue.is_empty():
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

	var path: Array[HexTile] = []
	var cur: Variant = goal
	while cur != null:
		var cur_tile := cur as HexTile
		path.insert(0, cur_tile)
		cur = came_from.get(_key(cur_tile), null)

	if not path.is_empty() and path[0] == start:
		path.remove_at(0)
	return path

func _key(tile: HexTile) -> String:
	return tile.tile_id

func _start_move(path: Array[HexTile]) -> void:
	if active_unit == null:
		return
	move_path = path
	is_moving = true
	hex_grid.clear_highlights()
	mode_label.text = "Mode: Moviendo..."
	status_label.text = "Moviendo %s a %s" % [active_unit.unit_data.display_name, path[path.size() - 1].tile_id]

func _process(delta: float) -> void:
	if not is_moving:
		return
	if move_path.is_empty():
		_finish_move()
		return
	if active_unit == null:
		_finish_move()
		return

	var next_tile := move_path[0]
	var target_pos := next_tile.global_position + Vector3(0, 0.25, 0)
	var step := move_speed * delta
	var dist := active_unit.global_position.distance_to(target_pos)
	if dist <= step:
		active_unit.global_position = target_pos
		if active_unit.current_tile:
			active_unit.current_tile.set_occupant(null)
		active_unit.current_tile = next_tile
		next_tile.set_occupant(active_unit)
		move_path.remove_at(0)
		_update_unit_info()
	else:
		var dir := (target_pos - active_unit.global_position).normalized()
		active_unit.global_position += dir * step
		if dir.length() > 0.001:
			var look_target := active_unit.global_position + Vector3(dir.x, 0, dir.z)
			if look_target.distance_to(active_unit.global_position) > 0.01:
				active_unit.look_at(look_target, Vector3.UP)
				active_unit.rotate_y(PI)

func _finish_move() -> void:
	is_moving = false
	move_path.clear()
	if active_unit != null:
		mode_label.text = "Move completo. %s en %s." % [active_unit.unit_data.display_name, active_unit.current_tile.tile_id]
		status_label.text = "Move completo. %s en %s." % [active_unit.unit_data.display_name, active_unit.current_tile.tile_id]
		_update_unit_info()
		hex_grid.select_tile(active_unit.current_tile)
		# Terminar activación: avanza 1 en Timeline
		GameState.end_activation(active_unit)
	else:
		mode_label.text = "Move completo."

# --- Unit signals ---

func _on_unit_moved(p_unit: Unit, p_from: HexTile, p_to: HexTile) -> void:
	status_label.text = "%s se movió de %s a %s" % [p_unit.unit_data.display_name, p_from.tile_id, p_to.tile_id]
	_update_unit_info()

func _on_unit_defeated(p_unit: Unit) -> void:
	status_label.text = "%s ha sido derrotada y vuelve a reserva." % [p_unit.unit_data.display_name]
	if p_unit == active_unit:
		_deselect_unit()
	units.erase(p_unit)
	GameState.unregister_unit(p_unit)

func _on_unit_damaged(p_unit: Unit, p_damage: int, p_hp_remaining: int) -> void:
	status_label.text = "%s recibió %d daño. HP: %d/%d" % [p_unit.unit_data.display_name, p_damage, p_hp_remaining, p_unit.unit_data.hp_max]
	_update_unit_info()

# --- Demo terrain ---

func _apply_demo_terrain() -> void:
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

	var objective := hex_grid.get_tile("I08")
	if objective:
		objective.is_target = true
		objective.set_base_state(HexTile.TileState.OBJECTIVE)
		objective.set_tile_state(HexTile.TileState.OBJECTIVE)

# --- Hover / picking ---

func _unhandled_input(event: InputEvent) -> void:
	if is_moving:
		return
	if event is InputEventMouseMotion:
		var hover_tile := _pick_tile_from_mouse(event.position)
		var hovered_unit := _pick_unit_from_mouse(event.position)
		if hovered_unit and hovered_unit.current_tile:
			hover_tile = hovered_unit.current_tile
		_update_hover(hover_tile)
		if hover_tile:
			_show_tile_info(hover_tile, true)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var clicked_unit := _pick_unit_from_mouse(mb.position)
			if clicked_unit:
				_select_unit(clicked_unit)
				return
			var clicked_tile := _pick_tile_from_mouse(mb.position)
			if clicked_tile:
				hex_grid.select_tile(clicked_tile)
				_on_tile_selected(clicked_tile)

func _update_hover(new_tile: HexTile) -> void:
	var prev := hex_grid.hovered_tile
	if prev == new_tile:
		return
	if prev and is_instance_valid(prev) and prev != hex_grid.selected_tile:
		if prev.current_state == HexTile.TileState.HOVER:
			prev.set_tile_state(prev.base_state)
	hex_grid.hovered_tile = new_tile
	if new_tile and is_instance_valid(new_tile) and new_tile != hex_grid.selected_tile:
		new_tile.set_tile_state(HexTile.TileState.HOVER)

func _pick_unit_from_mouse(mouse_pos: Vector2) -> Unit:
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
		if node is Unit:
			return node as Unit
		if node.get_parent() is Unit:
			return node.get_parent() as Unit
		var current: Node = node
		while current:
			if current is Unit:
				return current as Unit
			current = current.get_parent()
	return null

func _pick_tile_from_mouse(mouse_pos: Vector2) -> HexTile:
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
	var local := hex_grid.to_local(hit)
	return hex_grid.get_tile_at_world_local(local)

func _pick_object_from_mouse(mouse_pos: Vector2) -> Object:
	var tile := _pick_tile_from_mouse(mouse_pos)
	return tile

# --- UI info ---

func _show_tile_info(tile: HexTile, hover: bool) -> void:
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

func _show_unit_info(p_unit: Unit) -> void:
	if p_unit == null:
		unit_info_label.text = "[b]Ninguna unidad activa[/b]"
		return
	var u := p_unit
	var tile_text := u.current_tile.tile_id if u.current_tile else "Reserva"
	var deployed := "Desplegado" if u.is_deployed else "En reserva"
	unit_info_label.text = "[b]%s[/b]\nJugador: %d\nEstado: %s\nHP: %d / %d\nTimeline: %d\nTile: %s" % [
		u.unit_data.display_name if u.unit_data else "Unknown",
		u.owner_player_id,
		deployed,
		u.hp,
		u.unit_data.hp_max if u.unit_data else 0,
		u.timeline_position,
		tile_text
	]

func _update_unit_info() -> void:
	_show_unit_info(active_unit)

func _update_turn_ui() -> void:
	var next_unit := GameState.get_next_activating_unit()
	if next_unit != null:
		mode_label.text = "Turno: %s (Jugador %d, Timeline %d)" % [
			next_unit.unit_data.display_name if next_unit.unit_data else "?",
			next_unit.owner_player_id,
			next_unit.timeline_position
		]
	else:
		mode_label.text = "Turno: Esperando unidades..."

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_reset_camera_pressed() -> void:
	if active_unit and active_unit.current_tile:
		tactical_camera.focus_on(active_unit.current_tile.global_position, false)
		tactical_camera.set_zoom(24.0)

func _on_toggle_coords_pressed() -> void:
	hex_grid.show_coordinates = not hex_grid.show_coordinates
	toggle_coords_button.text = "Tile IDs: ON" if hex_grid.show_coordinates else "Tile IDs: OFF"

func _apply_faction_theme_to_ui() -> void:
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
	_apply_mouse_filter_recursive($UI)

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
