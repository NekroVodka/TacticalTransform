extends Node
class_name BattleInput

## Manejo de input del ratón: picking de unidades y tiles.
## Responsabilidad única: convertir coordenadas de pantalla en objetos del juego.

signal unit_clicked(unit: Unit)
signal tile_clicked(tile: HexTile)
signal tile_hovered(tile: HexTile)

@onready var hex_grid: HexGrid = null

func _enter_tree() -> void:
	# hex_grid se asigna desde battle_scene.gd
	pass

func set_hex_grid(grid: HexGrid) -> void:
	hex_grid = grid

func _unhandled_input(event: InputEvent) -> void:
	if hex_grid == null:
		return
	if event is InputEventMouseMotion:
		var hover_tile := _pick_tile_from_mouse(event.position)
		var hovered_unit := _pick_unit_from_mouse(event.position)
		if hovered_unit and hovered_unit.current_tile:
			hover_tile = hovered_unit.current_tile
		if hover_tile:
			tile_hovered.emit(hover_tile)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var clicked_unit := _pick_unit_from_mouse(mb.position)
			if clicked_unit:
				unit_clicked.emit(clicked_unit)
				return
			var clicked_tile := _pick_tile_from_mouse(mb.position)
			if clicked_tile:
				tile_clicked.emit(clicked_tile)

func _pick_unit_from_mouse(mouse_pos: Vector2) -> Unit:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var from := cam.project_ray_origin(mouse_pos)
	var dir := cam.project_ray_normal(mouse_pos)
	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 500.0)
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
	if hex_grid == null:
		return null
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
