extends RefCounted

## Movement/path helper for battle scene (incremental extraction).

var scene: Node3D
var hex_grid
var is_moving: bool = false
var move_path: Array[HexTile] = []
var move_speed: float = 6.0

func setup(p_scene: Node3D, p_hex_grid) -> void:
	scene = p_scene
	hex_grid = p_hex_grid

func show_movement_range(active_unit) -> void:
	# Quitar estado MOVEMENT previo de todos los tiles (solo este tipo de highlight).
	# No usamos clear_highlights() ya que este borra todos los estados (incluyendo HOVER/SELECTED)
	# y causa parpadeo al interactuar con el ratón.
	for t in hex_grid.tiles.values():
		if t.current_state == HexTile.TileState.MOVEMENT:
			t.set_base_state(HexTile.TileState.NORMAL)
	tile_list := []
	if active_unit == null or active_unit.current_tile == null:
		return
	var origin: HexTile = active_unit.current_tile
	var max_range := 3
	for t in hex_grid.get_tiles_in_range(origin, max_range):
		if t == origin:
			continue
		if t.is_occupied:
			continue
		if not t.is_passable:
			continue
		var path := build_simple_path(origin, t, max_range)
		if path.is_empty():
			continue
		tile_list.append(t)
		t.set_tile_state(HexTile.TileState.MOVEMENT)
	# Restablecer tile seleccionado si existe
	if hex_grid.selected_tile and is_instance_valid(hex_grid.selected_tile):
		hex_grid.selected_tile.set_selected(true)

func build_simple_path(start: HexTile, goal: HexTile, max_cost: int) -> Array[HexTile]:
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
	var target_pos: Vector3 = next_tile.global_position + Vector3(0, 0.25, 0)
	var step: float = move_speed * delta
	var dist: float = active_unit.global_position.distance_to(target_pos)
	if dist <= step:
		active_unit.global_position = target_pos
		if active_unit.current_tile:
			active_unit.current_tile.set_occupant(null)
		active_unit.current_tile = next_tile
		next_tile.set_occupant(active_unit)
		move_path.remove_at(0)
		scene._update_unit_info(active_unit)
	else:
		var dir: Vector3 = (target_pos - active_unit.global_position).normalized()
		active_unit.global_position += dir * step
		if dir.length() > 0.001:
			var look_target: Vector3 = active_unit.global_position + Vector3(dir.x, 0, dir.z)
			if look_target.distance_to(active_unit.global_position) > 0.01:
				active_unit.look_at(look_target, Vector3.UP)
				active_unit.rotate_y(PI)

func finish_move(active_unit) -> void:
	is_moving = false
	move_path.clear()
	if active_unit:
		scene.mode_label.text = "Movimiento listo. %s puede atacar o pasar (Enter)." % (active_unit.unit_data.display_name if active_unit.unit_data else "Unidad")
		scene.status_label.text = "Movimiento completado. Clic en enemigo en rango para atacar, o Enter para terminar activacion."
		scene._update_unit_info(active_unit)
		hex_grid.select_tile(active_unit.current_tile)
		show_movement_range(active_unit)
