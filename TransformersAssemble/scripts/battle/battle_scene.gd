extends Node3D

## Battle scene controller (único archivo: input, picking, movimiento, UI, Timeline).
## - Renderiza el tablero táctico (203 hexes)
## - Gestiona dos unidades (Autobot en A01, Decepticon en O14)
## - Solo se activa la unidad que le toca según GameState (Timeline)
## - Despliegue desde Base en la primera activación

@onready var board_manager: BoardManager = %BoardManager
@onready var hex_grid: HexGrid = %HexGrid
@onready var tactical_camera: TacticalCamera = %TacticalCamera
@onready var selection_marker: MeshInstance3D = %SelectionMarker

# UI
@onready var tile_info_label: RichTextLabel = %TileInfoLabel
@onready var unit_info_label: RichTextLabel = %UnitInfoLabel
@onready var controls_label: Label = %ControlsLabel
@onready var status_label: Label = %StatusLabel
@onready var mode_label: Label = %ModeLabel
@onready var back_button: Button = %BackButton
@onready var reset_camera_button: Button = %ResetCameraButton
@onready var toggle_coords_button: Button = %ToggleCoordsButton

# Estado de unidades
var units: Array[Unit] = []
var active_unit: Unit = null
var current_player_id: int = 1

# Bases de despliegue
var base_tile_p1: HexTile = null
var base_tile_p2: HexTile = null

# Estado de movimiento (animación)
var is_moving: bool = false
var move_path: Array[HexTile] = []
var move_speed: float = 6.0

# Sistema de combate
var combat_system: CombatSystem

# Rango de ataque (placeholder hasta cartas de armas reales)
var attack_range: int = 1

func _ready() -> void:
	_connect_signals()
	_setup_ui()
	_init_combat_system()
	_initialize_board_state()
	_apply_faction_theme_to_ui()
	_configure_ui_mouse_filters()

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

func _init_combat_system() -> void:
	combat_system = CombatSystem.new()
	add_child(combat_system)
	combat_system.combat_started.connect(_on_combat_started)
	combat_system.combat_finished.connect(_on_combat_finished)
	combat_system.damage_applied.connect(_on_damage_applied)
	combat_system.unit_defeated.connect(_on_unit_defeated_from_combat)

func _setup_ui() -> void:
	controls_label.text = "LMB: select/move/attack | Enter: pass/end activation | RMB drag: orbit | MMB drag: pan | WASD: pan | Q/E: rotate | Wheel/R/F: zoom"
	status_label.text = "Prototipo: mueve (1 casilla/rango) y luego ataca o pulsa Enter para pasar."
	mode_label.text = "Esperando activacion..."
	_update_unit_info()

func _initialize_board_state() -> void:
	# Validar grid
	var report: Dictionary = hex_grid.validate_grid()
	print("[BattleScene] Grid validation: ", report)
	status_label.text = "Grid: %d/%d tiles" % [int(report.get("tile_count", 0)), int(report.get("expected", 203))]

	# Limpiar estado de GameState al iniciar nueva batalla
	GameState.reset_for_new_battle()

	# Limpiar unidades locales
	units = []
	active_unit = null

	# Terreno de demostración
	_apply_demo_terrain()

	# Bases de despliegue (como ajedrez: cada jugador en su zona)
	base_tile_p1 = hex_grid.get_tile("A01")
	base_tile_p2 = hex_grid.get_tile("O14")

	# Crear unidades DESPLEGADAS en sus bases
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

	_spawn_unit(data_p1, 1, base_tile_p1)
	_spawn_unit(data_p2, 2, base_tile_p2)

	# Enfocar cámara en el centro del tablero
	tactical_camera.focus_on(Vector3.ZERO, true)
	tactical_camera.set_zoom(24.0)

	_update_turn_ui()
	_update_unit_info()

	# Auto-start first activation so the player can act immediately.
	var first_unit := GameState.get_next_activating_unit()
	if first_unit:
		_select_unit(first_unit)

func _spawn_unit(p_data: UnitData, p_owner: int, p_start_tile: HexTile) -> void:
	var unit_scene: PackedScene = load("res://scenes/units/unit.tscn")
	var unit_instance: Unit = unit_scene.instantiate() as Unit
	add_child(unit_instance)

	unit_instance.setup(p_data, p_owner, p_start_tile)
	unit_instance.is_deployed = true

	units.append(unit_instance)
	GameState.register_unit(unit_instance)

	# Conectar señales de la unidad
	unit_instance.unit_selected.connect(_select_unit)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
			if active_unit and not is_moving:
				status_label.text = "Activacion terminada manualmente (Pass)."
				GameState.end_activation(active_unit)
				get_viewport().set_input_as_handled()
				return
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
			# Si hacemos clic en una unidad
			var clicked_unit := _pick_unit_from_mouse(mb.position)
			if clicked_unit:
				# Si hay unidad activa desplegada y clickeamos enemiga en rango, atacar
				if active_unit and active_unit.is_deployed and clicked_unit.owner_player_id != active_unit.owner_player_id:
					var dist := combat_system.hex_distance(active_unit.current_tile, clicked_unit.current_tile)
					if dist <= attack_range:
						combat_system.resolve_attack(active_unit, clicked_unit)
						# Terminar activación después de atacar (cambia turno)
						GameState.end_activation(active_unit)
						return
				_select_unit(clicked_unit)
				return

			# Si hacemos clic en un tile
			var clicked_tile := _pick_tile_from_mouse(mb.position)
			if clicked_tile:
				# Fallback: if unit raycast missed but tile is occupied, treat as unit click.
				if clicked_tile.occupying_unit is Unit:
					var tile_unit := clicked_tile.occupying_unit as Unit
					if active_unit and active_unit.is_deployed and tile_unit.owner_player_id != active_unit.owner_player_id:
						var dist := combat_system.hex_distance(active_unit.current_tile, clicked_tile)
						if dist <= attack_range:
							combat_system.resolve_attack(active_unit, tile_unit)
							GameState.end_activation(active_unit)
							return
					_select_unit(tile_unit)
					return
				hex_grid.select_tile(clicked_tile)
				_on_tile_selected(clicked_tile)

func _pick_unit_from_mouse(mouse_pos: Vector2) -> Unit:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var from := cam.project_ray_origin(mouse_pos)
	var dir := cam.project_ray_normal(mouse_pos)
	var space_state := get_world_3d().direct_space_state
	if space_state == null:
		return null
	var exclude: Array[RID] = []
	for i in range(8):
		var query := PhysicsRayQueryParameters3D.create(from, from + dir * 500.0)
		query.collide_with_areas = true
		query.collide_with_bodies = true
		query.exclude = exclude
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
		if collider is CollisionObject3D:
			exclude.append((collider as CollisionObject3D).get_rid())
		else:
			break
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

# --- Selección de unidad ---

func _select_unit(p_unit: Unit) -> void:
	if p_unit == null:
		return

	# Click on currently active unit: refresh selection/range UI (do not re-activate).
	if active_unit == p_unit:
		if p_unit.is_deployed and p_unit.current_tile:
			hex_grid.select_tile(p_unit.current_tile)
			selection_marker.visible = true
			selection_marker.global_position = p_unit.current_tile.global_position + Vector3(0, 0.06, 0)
			_show_movement_range()
		_update_unit_info(p_unit)
		status_label.text = "Unidad activa: %s" % (p_unit.unit_data.display_name if p_unit.unit_data else "?")
		return

	# If another unit is already active, block switching.
	if active_unit != null and active_unit != p_unit:
		status_label.text = "Ya hay una unidad activa: %s. No es el turno de %s." % [
			active_unit.unit_data.display_name if active_unit.unit_data else "?",
			p_unit.unit_data.display_name if p_unit.unit_data else "?"
		]
		_update_unit_info(p_unit)
		return

	# Only the Timeline-selected unit may activate.
	var next_unit := GameState.get_next_activating_unit()
	if next_unit and p_unit != next_unit:
		status_label.text = "No es el turno de %s. Le toca a %s (Jugador %d)." % [
			p_unit.unit_data.display_name if p_unit.unit_data else "?",
			next_unit.unit_data.display_name if next_unit.unit_data else "?",
			next_unit.owner_player_id
		]
		_update_unit_info(p_unit)
		return

	# Reset per-activation action flags (prototype rule).
	p_unit.has_moved = false
	GameState.start_activation(p_unit)
	# La se��al unit_activated se encarga de configurar active_unit, cǭmara y rango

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
		_update_unit_info(p_unit)

func _on_game_state_activation_ended(p_unit: Unit) -> void:
	if active_unit == p_unit:
		_deselect_unit()

	# Pick next unit; do not re-activate the same unit if another is alive.
	var next_unit := GameState.get_next_activating_unit(p_unit)
	if next_unit == null or next_unit == p_unit:
		next_unit = null
		for u in units:
			if is_instance_valid(u) and u != p_unit and u.is_alive():
				next_unit = u
				break

	if next_unit and is_instance_valid(next_unit):
		next_unit.has_moved = false
		# Start next activation directly (bypass manual-selection guard).
		GameState.start_activation(next_unit)
	else:
		_update_turn_ui()
		mode_label.text = "No hay unidad siguiente."

func _on_timeline_space_changed(space: int, phase: int) -> void:
	status_label.text = "Timeline: Phase %d, espacio %d" % [phase, space]
	_update_turn_ui()

func _on_phase_changed(phase: int) -> void:
	status_label.text = "Phase %d iniciada" % phase

# --- Selección de tile ---

func _on_tile_selected(tile: HexTile) -> void:
	if is_moving:
		return

	_show_tile_info(tile, false)

	# Move selection marker
	selection_marker.visible = true
	selection_marker.global_position = tile.global_position + Vector3(0, 0.06, 0)

	# Si hay unidad activa desplegada, intentar ataque primero
	if active_unit and active_unit.is_deployed:
		var unit_on_tile := tile.occupying_unit
		if unit_on_tile is Unit:
			var enemy := unit_on_tile as Unit
			if enemy.owner_player_id != active_unit.owner_player_id:
				# Unidad enemiga en este tile
				var dist := combat_system.hex_distance(active_unit.current_tile, tile)
				if dist <= attack_range:
					# Ataque válido
					combat_system.resolve_attack(active_unit, enemy)
					return
				else:
					status_label.text = "Fuera de rango de ataque (%d > %d)." % [dist, attack_range]
					return
			else:
				# Unidad aliada: seleccionarla
				_select_unit(enemy)
				return

	# Si hay unidad activa y el tile es de movimiento, moverla (prototipo: 1 avance por activacion)
	if active_unit and active_unit.is_deployed and tile.base_state == HexTile.TileState.MOVEMENT:
		if active_unit.has_moved:
			status_label.text = "%s ya se movio esta activacion. Ataca o pulsa Enter para terminar." % (active_unit.unit_data.display_name if active_unit.unit_data else "Unidad")
			return
		var path := _build_simple_path(active_unit.current_tile, tile, 3)
		if path.is_empty():
			status_label.text = "No hay camino vǭlido a %s." % tile.tile_id
			return
		active_unit.has_moved = true
		_start_move(path)
		return

	# Solo inspección
	hex_grid.clear_highlights()
	if active_unit:
		hex_grid.select_tile(active_unit.current_tile)
		_show_movement_range()
	mode_label.text = "Mode: Inspección. Unidad activa: %s." % (active_unit.unit_data.display_name if active_unit else "Ninguna")
	status_label.text = "Selected tile: %s" % tile.tile_id

func _on_tile_hovered(tile: HexTile) -> void:
	if is_moving:
		return
	_show_tile_info(tile, true)

# --- Movimiento ---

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
	# Resaltar tiles con unidades enemigas en rango de ataque (estado ATTACK)
	var attack_tiles: Array[HexTile] = []
	for u in units:
		if u.is_deployed and u.owner_player_id != active_unit.owner_player_id and u.current_tile:
			var dist := combat_system.hex_distance(active_unit.current_tile, u.current_tile)
			if dist <= attack_range:
				attack_tiles.append(u.current_tile)
	hex_grid.highlight_tiles(attack_tiles, HexTile.TileState.ATTACK)
	# Keep selected marker on unit
	hex_grid.select_tile(active_unit.current_tile)

func _build_simple_path(start: HexTile, goal: HexTile, max_cost: int) -> Array[HexTile]:
	# Simple BFS path reconstruction on hex grid.
	var queue: Array[HexTile] = [start]
	var came_from: Dictionary = {}
	var cost_so_far: Dictionary = {}
	var start_key := start.tile_id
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

	var goal_key := goal.tile_id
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
		# Update occupancy as we step
		if active_unit.current_tile:
			active_unit.current_tile.set_occupant(null)
		active_unit.current_tile = next_tile
		next_tile.set_occupant(active_unit)
		move_path.remove_at(0)
		_update_unit_info(active_unit)
	else:
		var dir := (target_pos - active_unit.global_position).normalized()
		active_unit.global_position += dir * step
		# Face movement direction (simple yaw)
		if dir.length() > 0.001:
			var look_target := active_unit.global_position + Vector3(dir.x, 0, dir.z)
			if look_target.distance_to(active_unit.global_position) > 0.01:
				active_unit.look_at(look_target, Vector3.UP)
				active_unit.rotate_y(PI)

func _finish_move() -> void:
	is_moving = false
	move_path.clear()
	if active_unit:
		mode_label.text = "Movimiento listo. %s puede atacar o pasar (Enter)." % (active_unit.unit_data.display_name if active_unit.unit_data else "Unidad")
		status_label.text = "Movimiento completado. Clic en enemigo en rango para atacar, o Enter para terminar activacion."
		_update_unit_info(active_unit)
		hex_grid.select_tile(active_unit.current_tile)
		_show_movement_range()
		# Prototype rule: Advance done; primary action (Attack) or Pass ends activation.

func _deploy_unit_from_base(p_unit: Unit) -> void:
	var base := base_tile_p1 if p_unit.owner_player_id == 1 else base_tile_p2
	if base == null:
		status_label.text = "No se encontró base para despliegue del Jugador %d." % p_unit.owner_player_id
		return
	p_unit.place_on_tile(base)
	p_unit.is_deployed = true
	hex_grid.select_tile(base)
	selection_marker.visible = true
	selection_marker.global_position = base.global_position + Vector3(0, 0.06, 0)
	_show_movement_range()
	mode_label.text = "%s desplegado en %s. Mueve a un hex verde." % [p_unit.unit_data.display_name, base.tile_id]
	status_label.text = "Desplegado: %s en %s" % [p_unit.unit_data.display_name, base.tile_id]
	_update_unit_info(p_unit)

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

func _update_unit_info(p_unit: Unit = null) -> void:
	var u := p_unit if p_unit else active_unit
	if u == null:
		unit_info_label.text = "[b]Ninguna unidad activa[/b]"
		return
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

func _update_turn_ui() -> void:
	var next_unit := GameState.get_next_activating_unit()
	if next_unit:
		mode_label.text = "Turno: %s (Jugador %d, Timeline %d)" % [
			next_unit.unit_data.display_name if next_unit.unit_data else "?",
			next_unit.owner_player_id,
			next_unit.timeline_position
		]
	else:
		mode_label.text = "Turno: Esperando unidades..."

func _deselect_unit() -> void:
	active_unit = null
	hex_grid.deselect()
	hex_grid.clear_highlights()
	selection_marker.visible = false
	mode_label.text = "Esperando activación..."
	status_label.text = ""
	_update_unit_info()

# --- Señales de unidad ---

func _on_unit_selected_signal(p_unit: Unit) -> void:
	_select_unit(p_unit)

func _on_combat_started(attacker: Unit, target: Unit) -> void:
	status_label.text = "%s ataca a %s" % [attacker.unit_data.display_name, target.unit_data.display_name]

func _on_combat_finished(attacker: Unit, target: Unit, damage_dealt: int, target_defeated: bool) -> void:
	if target_defeated:
		status_label.text = "%s derrota a %s (%d daño)" % [attacker.unit_data.display_name, target.unit_data.display_name, damage_dealt]
	else:
		status_label.text = "%s inflige %d daño a %s" % [attacker.unit_data.display_name, damage_dealt, target.unit_data.display_name]

func _on_damage_applied(unit: Unit, _damage: int, _hp_remaining: int) -> void:
	_update_unit_info(unit)

func _on_unit_defeated_from_combat(unit: Unit) -> void:
	status_label.text = "%s ha sido derrotado" % [unit.unit_data.display_name]
	if unit == active_unit:
		_deselect_unit()
	units.erase(unit)
	GameState.unregister_unit(unit)
	# Eliminar el nodo de la unidad muerta del tablero
	unit.queue_free()

# --- Botones de escena ---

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
	# Let mouse events pass through non-interactive UI so camera orbit and tile picking work.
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
