extends RefCounted

## Input/picking helper for battle scene.

var scene: Node3D
var hex_grid

func setup(p_scene: Node3D, p_hex_grid) -> void:
	scene = p_scene
	hex_grid = p_hex_grid

func pick_unit_from_mouse(mouse_pos: Vector2):
	var cam := scene.get_viewport().get_camera_3d()
	if cam == null:
		return null
	var from := cam.project_ray_origin(mouse_pos)
	var dir := cam.project_ray_normal(mouse_pos)
	var space_state := scene.get_world_3d().direct_space_state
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
				return node
			if node.get_parent() is Unit:
				return node.get_parent()
			var current: Node = node
			while current:
				if current is Unit:
					return current
				current = current.get_parent()
		if collider is CollisionObject3D:
			exclude.append((collider as CollisionObject3D).get_rid())
		else:
			break
	return null

func pick_tile_from_mouse(mouse_pos: Vector2):
	var cam := scene.get_viewport().get_camera_3d()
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
	var local = hex_grid.to_local(hit)
	return hex_grid.get_tile_at_world_local(local)

func update_hover(new_tile) -> void:
	var prev = hex_grid.hovered_tile
	if prev == new_tile:
		return
	# Si hay un tile anterior con estado MOVEMENT (puesto por el movement controller),
	# no lo restablezcamos a base_state aquí; déjalo que el movement controller lo maneje.
	# Solo restauramos a base_state si no es MOVEMENT.
	if prev and is_instance_valid(prev) and prev != hex_grid.selected_tile:
		if prev.current_state == HexTile.TileState.HOVER:
			prev.set_tile_state(prev.base_state)
	hex_grid.hovered_tile = new_tile
	if new_tile and is_instance_valid(new_tile) and new_tile != hex_grid.selected_tile:
		# No poner HOVER sobre tiles de rango (MOVEMENT/DASH): el highlight manda.
		if new_tile.current_state != HexTile.TileState.MOVEMENT and new_tile.current_state != HexTile.TileState.DASH:
			new_tile.set_tile_state(HexTile.TileState.HOVER)
