extends Node
class_name MovementSystem

## Pathfinding y animación de movimiento separados.
## Responsabilidad única: calcular caminos y animar unidades entre tiles.

signal move_started(unit: Unit, path: Array[HexTile])
signal move_finished(unit: Unit, tile: HexTile)

var move_speed: float = 6.0
var is_moving: bool = false
var move_path: Array[HexTile] = []
var active_unit: Unit = null

func _process(delta: float) -> void:
	if not is_moving or move_path.is_empty() or active_unit == null:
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
		if move_path.is_empty():
			_finish_move()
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
	var finished_tile := move_path[0] if move_path.size() > 0 else null
	move_path.clear()
	if active_unit:
		move_finished.emit(active_unit, finished_tile)

func start_move(unit: Unit, path: Array[HexTile]) -> void:
	if unit == null or path.is_empty():
		return
	active_unit = unit
	move_path = path.duplicate()
	is_moving = true
	move_started.emit(unit, path)

func get_reachable_tiles(start: HexTile, max_cost: int, hex_grid: HexGrid) -> Array[HexTile]:
	if start == null or hex_grid == null:
		return []
	var result: Array[HexTile] = []
	var visited: Dictionary = {}
	var frontier: Array[Dictionary] = []
	frontier.append({"tile": start, "cost": 0})
	visited[_axial_key(start.axial_coordinates)] = 0

	while not frontier.is_empty():
		var best_idx := 0
		for i in range(1, frontier.size()):
			if int(frontier[i]["cost"]) < int(frontier[best_idx]["cost"]):
				best_idx = i
		var current: Dictionary = frontier.pop_at(best_idx)
		var current_tile: HexTile = current["tile"]
		var current_cost: int = current["cost"]

		for neighbor in hex_grid.get_neighbors(current_tile):
			var step_cost := maxi(1, neighbor.movement_cost)
			if neighbor.elevation > current_tile.elevation:
				step_cost += (neighbor.elevation - current_tile.elevation)
			var new_cost := current_cost + step_cost
			if new_cost > max_cost:
				continue
			if not neighbor.is_passable:
				continue
			if neighbor.is_occupied:
				continue
			var key := _axial_key(neighbor.axial_coordinates)
			if not visited.has(key) or new_cost < int(visited[key]):
				visited[key] = new_cost
				frontier.append({"tile": neighbor, "cost": new_cost})

	for key in visited.keys():
		if int(visited[key]) <= 0:
			continue
		var tile: HexTile = hex_grid.get_tile_by_axial(_key_from_string(key))
		if tile and not tile.is_occupied:
			result.append(tile)
	return result

func build_simple_path(start: HexTile, goal: HexTile, max_cost: int, hex_grid: HexGrid) -> Array[HexTile]:
	if start == null or goal == null or hex_grid == null:
		return []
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

func _axial_key(axial: Vector2i) -> String:
	return "%d,%d" % [axial.x, axial.y]

func _key_from_string(s: String) -> Vector2i:
	var parts := s.split(",")
	return Vector2i(int(parts[0]), int(parts[1]))

func _key(tile: HexTile) -> String:
	return tile.tile_id
