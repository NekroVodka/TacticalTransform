extends RefCounted

## Movement/path helper for battle scene (incremental extraction).

var scene
var hex_grid
var is_moving := false
var move_path: Array[HexTile] = []
var move_speed := 6.0

## Registro LÓGICO de tiles de movimiento (tile_id -> HexTile).
## Separado del estado visual: sobrevive a HOVER/SELECTED y a select_tile().
var movement_range_tiles := {}
## Registro LÓGICO de tiles de Dash (tile_id -> HexTile).
var movement_dash_tiles := {}

func setup(p_scene: Node3D, p_hex_grid) -> void:
	scene = p_scene
	hex_grid = p_hex_grid

## Consulta lógica: ¿este tile es un destino de movimiento válido ahora?
func is_movement_tile(tile) -> bool:
	if tile == null:
		return false
	return movement_range_tiles.has(tile.tile_id)

## Consulta lógica: ¿este tile es un destino de Dash válido ahora?
func is_dash_tile(tile) -> bool:
	if tile == null:
		return false
	return movement_dash_tiles.has(tile.tile_id)

## Limpia un registro de rango: restaura solo lo que este control pintó (quirúrgico).
func _clear_registry(registry, state) -> void:
	for key in registry:
		var t = registry[key]
		if is_instance_valid(t):
			if t.current_state == state:
				t.set_tile_state(HexTile.TileState.NORMAL)
			if t.base_state == state:
				t.base_state = HexTile.TileState.NORMAL
	registry.clear()

func clear_movement_range() -> void:
	_clear_registry(movement_range_tiles, HexTile.TileState.MOVEMENT)

func clear_dash_range() -> void:
	_clear_registry(movement_dash_tiles, HexTile.TileState.DASH)

func clear_all_ranges() -> void:
	clear_movement_range()
	clear_dash_range()

## Pinta un rango genérico y lo registra (lógico + visual).
func _show_range(active_unit, max_range, state, registry) -> void:
	# Limpieza quirúrgica: solo los tiles que este control pintó antes.
	# No usamos clear_highlights() (borra HOVER/SELECTED y causa parpadeo).
	_clear_registry(registry, state)
	if active_unit == null or active_unit.current_tile == null:
		return
	var origin = active_unit.current_tile
	# Regla GA (Jumping): una unidad que EMPIEZA a moverse en terreno elevado
	# salta: puede pasar sobre enemigos a menor elevacion y solo paga movimiento
	# extra al SUBIR por encima de su elevacion de inicio. En nivel 0 no se salta.
	var jumping: bool = origin.elevation > 0
	# Contexto de jugador: los Garrisons ALIADOS no bloquean (regla GA 14.3).
	var owner_id: int = active_unit.owner_player_id
	for t in hex_grid.get_tiles_in_range(origin, max_range):
		if t == origin:
			continue
		if t.is_occupied:
			# Un Garrison ALIADO no bloquea: su tile sí es destino valido.
			if not (t.occupying_unit is Garrison and t.occupying_unit.owner_player_id == owner_id):
				continue
		if not t.is_passable:
			continue
		var path = build_simple_path(origin, t, max_range, jumping, owner_id)
		if path.is_empty():
			continue
		# Registro lógico + estado visual.
		registry[t.tile_id] = t
		t.set_tile_state(state)
	if hex_grid.selected_tile and is_instance_valid(hex_grid.selected_tile):
		hex_grid.selected_tile.set_selected(true)

func show_movement_range(active_unit) -> void:
	# Advance opcional: 3 hex base + Speed Upgrades de la unidad (regla GA).
	var adv_range: int = 3 + active_unit.speed_upgrades
	_show_range(active_unit, adv_range, HexTile.TileState.MOVEMENT, movement_range_tiles)

func show_dash_range(active_unit) -> void:
	# Dash: acción principal, 2 hex, coste TL 2.
	_show_range(active_unit, 2, HexTile.TileState.DASH, movement_dash_tiles)

func build_simple_path(start, goal, max_cost, jumping: bool = false, owner_player_id: int = 0) -> Array[HexTile]:
	# Cadena tipada: todo lo que se construya aquí es Array[HexTile],
	# así los consumidores (_build_simple_path, _start_move) no coercen en runtime.
	var queue: Array[HexTile] = [start]
	var came_from = {}
	var cost_so_far = {}
	var start_key: String = start.tile_id
	came_from[start_key] = null
	cost_so_far[start_key] = 0
	# Regla GA Jumping: la elevacion de INICIO es la referencia de coste.
	var start_elevation: int = start.elevation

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
			# Ocupado bloquea... salvo: saltando sobre enemigos a menor elevacion, o un
			# Garrison ALIADO (los enemigos bloquean movimiento, regla GA 14.3).
			if next.is_occupied and next != goal:
				var can_jump_over: bool = false
				if jumping and next.elevation < start_elevation:
					can_jump_over = true
				elif next.occupying_unit is Garrison and next.occupying_unit.owner_player_id == owner_player_id:
					can_jump_over = true
				if not can_jump_over:
					continue
			var step_cost := maxi(1, next.movement_cost)
			if jumping:
				# Saltando: +1 solo por superar la elevacion de inicio.
				if next.elevation > start_elevation:
					step_cost += (next.elevation - start_elevation)
			else:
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

	var goal_key: String = goal.tile_id
	if not came_from.has(goal_key):
		return []

	var path: Array[HexTile] = []
	var cur = goal
	while cur != null:
		var cur_tile := cur as HexTile
		path.insert(0, cur_tile)
		cur = came_from.get(_key(cur_tile), null)

	if not path.is_empty() and path[0] == start:
		path.remove_at(0)
	return path

func _key(tile: HexTile) -> String:
	return tile.tile_id

func start_move(active_unit, path: Array[HexTile]) -> void:
	if active_unit == null:
		return
	move_path = path
	is_moving = true
	hex_grid.clear_highlights()
	scene.mode_label.text = "Mode: Moviendo..."
	scene.status_label.text = "Moviendo %s a %s" % [active_unit.unit_data.display_name, path[path.size() - 1].tile_id]

func process_move(delta: float, active_unit) -> void:
	if not is_moving:
		return
	if move_path.is_empty():
		finish_move(active_unit)
		return
	if active_unit == null:
		finish_move(active_unit)
		return

	var next_tile: HexTile = move_path[0]
	var target_pos: Vector3 = HexTile.surface_position(next_tile) + Vector3(0, 0.25, 0)
	var step = move_speed * delta
	var dist = active_unit.global_position.distance_to(target_pos)
	if dist <= step:
		active_unit.global_position = target_pos
		if active_unit.current_tile:
			active_unit.current_tile.set_occupant(null)
		active_unit.current_tile = next_tile
		next_tile.set_occupant(active_unit)
		move_path.remove_at(0)
		scene._update_unit_info(active_unit)
	else:
		var dir = (target_pos - active_unit.global_position).normalized()
		active_unit.global_position += dir * step
		if dir.length() > 0.001:
			var look_target = active_unit.global_position + Vector3(dir.x, 0, dir.z)
			if look_target.distance_to(active_unit.global_position) > 0.01:
				active_unit.look_at(look_target, Vector3.UP)
				active_unit.rotate_y(PI)

func finish_move(active_unit) -> void:
	is_moving = false
	move_path.clear()
	if active_unit:
		# Regla GA: al TERMINAR el movimiento en un hex con ficha, se recoge.
		var pickup_text := ""
		if active_unit.current_tile:
			var token = GameState.get_token_on_tile(active_unit.current_tile)
			if token != null:
				var result = token.collect()
				active_unit.collect_token(result)
				pickup_text = " Recoge: %s." % ("Energía" if result == "energy" else "mejora " + result.capitalize())
		scene.mode_label.text = "Movimiento listo. %s puede atacar o pasar (Enter).%s" % [
			active_unit.unit_data.display_name if active_unit.unit_data else "Unidad",
			pickup_text
		]
		scene.status_label.text = "Movimiento completado. Clic en enemigo en rango para atacar, o Enter para terminar activacion."
		scene._update_unit_info(active_unit)
		hex_grid.select_tile(active_unit.current_tile)
		show_movement_range(active_unit)
