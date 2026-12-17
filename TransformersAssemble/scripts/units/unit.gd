extends Area3D
class_name Unit

## Nodo de unidad en el tablero táctico.
## Separa los datos estáticos (UnitData) del estado dinámico de partida.
## El mesh visual es un placeholder (BoxMesh) hasta que lleguen los modelos 3D.

signal unit_selected(unit: Unit)
signal unit_moved(unit: Unit, from_tile: HexTile, to_tile: HexTile)
signal unit_defeated(unit: Unit)
signal unit_damaged(unit: Unit, damage: int, hp_remaining: int)

# --- Referencias visuales ---
@onready var _mesh: MeshInstance3D = $Mesh
@onready var _collision: CollisionShape3D = $CollisionShape3D

# --- Datos de la unidad ---
var unit_data: UnitData = null
var owner_player_id: int = 1  # 1 o 2

# --- Estado dinámico ---
var hp: int = 0
var timeline_position: int = 0
var is_deployed: bool = false
var current_tile: HexTile = null

# --- Mejoras y Energy (reglas GA Upgrades/Energy) ---
var shield_upgrades: int = 0    # mejoras de escudo poseidas
var shields_active: int = 0     # escudos boca arriba (evitan 1 dano cada uno)
var speed_upgrades: int = 0     # +N hexes en el Advance
var strength_upgrades: int = 0  # +N dados de ataque (permanente)
var energy: int = 0             # fichas de energia disponibles

var has_moved: bool = false
# --- Configuración visual placeholder ---
@export var placeholder_size: Vector3 = Vector3(0.7, 0.7, 0.7)

func _ready() -> void:
	_ensure_placeholder_visuals()
	_update_visual()

## Inicializa la unidad con sus datos, dueño y tile de inicio.
## Llama desde BattleScene al crear la unidad.
func setup(p_unit_data: UnitData, p_owner_player_id: int, p_start_tile: HexTile) -> void:
	unit_data = p_unit_data
	owner_player_id = p_owner_player_id
	hp = unit_data.hp_max
	timeline_position = unit_data.timeline_start
	is_deployed = false

	if p_start_tile:
		place_on_tile(p_start_tile)
		is_deployed = true

	# Aplicar color de facción después de conocer el owner_player_id correcto
	_update_visual()

## Coloca la unidad sobre un tile y ocupa ese hex.
func place_on_tile(tile: HexTile) -> void:
	if tile == null:
		return

	# Liberar tile anterior si existe
	if current_tile and is_instance_valid(current_tile):
		current_tile.set_occupant(null)

	current_tile = tile
	tile.set_occupant(self)
	global_position = HexTile.surface_position(tile) + Vector3(0, 0.25, 0)
	_update_visual()

## Mueve la unidad de su tile actual a un nuevo tile (emitirǭ se��al).
func move_to_tile(tile: HexTile) -> void:
	var from_tile := current_tile
	place_on_tile(tile)
	_update_visual()
	unit_moved.emit(self, from_tile, tile)

## Aplica daño y emite señales. Si HP llega a 0, se derrota.
## Los escudos activos se aplican DESPUES del daño base: cada uno evita 1
## daño y se gira (queda desactivado hasta la siguiente activación).
func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	var prevented := mini(amount, shields_active)
	if prevented > 0:
		shields_active -= prevented
		amount -= prevented
		ErrorLogger.log("%s: %d escudo(s) bloquean %d daño." % [
			unit_data.display_name if unit_data else "?",
			shield_upgrades, prevented
		])
	hp = maxi(0, hp - amount)
	unit_damaged.emit(self, amount, hp)
	if hp <= 0:
		die()

## Al empezar la activación: los Shields se reactivan (regla GA).
func begin_activation() -> void:
	shields_active = shield_upgrades

## Recoge una ficha del mapa: "energy", "shield", "speed" o "strength".
## Regla GA: solo al TERMINAR un movimiento en el hex de la ficha.
func collect_token(result: String) -> void:
	if result == "energy":
		energy += 1
	elif result == "shield":
		shield_upgrades += 1
		shields_active += 1  # una mejora nueva entra boca arriba
	elif result == "speed":
		speed_upgrades += 1
	elif result == "strength":
		strength_upgrades += 1
	ErrorLogger.log("%s recoge %s (Shield %d/%d, Speed %d, Strength %d, Energy %d)." % [
		unit_data.display_name if unit_data else "?", result,
		shields_active, shield_upgrades, speed_upgrades, strength_upgrades, energy
	])

## true si la unidad sigue en juego (HP > 0).
func is_alive() -> bool:
	return hp > 0

## Retira la unidad del tablero (vuelve a reserva). No destruye el nodo.
func die() -> void:
	if current_tile and is_instance_valid(current_tile):
		current_tile.set_occupant(null)
		current_tile = null
	is_deployed = false
	# Keep state list clean.
	if GameState:
		GameState.unregister_unit(self)
	unit_defeated.emit(self)

## Vuelve a desplegar la unidad en un tile (después de ser derrotada).
func redeploy(p_start_tile: HexTile) -> void:
	hp = unit_data.hp_max
	is_deployed = false
	place_on_tile(p_start_tile)
	is_deployed = true

## --- Engagement (regla GA: adyacente a enemigo A LA MISMA elevacion) ---

## Distancia hex axial entre el tile de esta unidad y otro tile.
func _hex_distance_to(tile: HexTile) -> int:
	if current_tile == null or tile == null:
		return 999
	var dq := tile.axial_coordinates.x - current_tile.axial_coordinates.x
	var dr := tile.axial_coordinates.y - current_tile.axial_coordinates.y
	return maxi(absi(dq), maxi(absi(dr), absi(dq + dr)))

## Enemigos con los que esta Engaged (adyacentes y a la misma elevacion).
## Incluye unidades ENEMIGAS y Garrisons ENEMIGOS (regla GA: los Garrisons
## provocan Engagement igual que las unidades).
func get_engaged_enemies() -> Array:
	var result: Array = []
	if current_tile == null:
		return result
	for u in GameState.units:
		if not is_instance_valid(u) or u == self:
			continue
		if u.owner_player_id == owner_player_id:
			continue
		if u.current_tile == null:
			continue
		if u.current_tile.elevation != current_tile.elevation:
			continue
		if _hex_distance_to(u.current_tile) == 1:
			result.append(u)
	for g in GameState.garrisons:
		if not is_instance_valid(g) or not g.is_alive():
			continue
		if g.owner_player_id == owner_player_id:
			continue
		if g.current_tile == null:
			continue
		if g.current_tile.elevation != current_tile.elevation:
			continue
		if _hex_distance_to(g.current_tile) == 1:
			result.append(g)
	return result

## true si esta Engaged con al menos un enemigo.
func is_engaged() -> bool:
	return not get_engaged_enemies().is_empty()

## true si esta Engaged con esa unidad concreta (objetivo valido obligatorio).
func is_engaged_with(target: Unit) -> bool:
	if target == null:
		return false
	for u in get_engaged_enemies():
		if u == target:
			return true
	return false

## Devuelve un resumen legible para depuración / UI.
func get_summary() -> String:
	var tile_id := current_tile.tile_id if current_tile else "Reserva"
	return "[%s] Jugador %d | HP %d/%d | TL %d | Tile %s | Escudos %d/%d | Vel %d | Fue %d | Energia %d" % [
		unit_data.display_name if unit_data else "?",
		owner_player_id,
		hp,
		unit_data.hp_max if unit_data else 0,
		timeline_position,
		tile_id,
		shields_active, shield_upgrades,
		speed_upgrades,
		strength_upgrades,
		energy
	]

# --- Visuales placeholder ---

func _ensure_placeholder_visuals() -> void:
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		_mesh.name = "Mesh"
		add_child(_mesh)

	var box_mesh := BoxMesh.new()
	box_mesh.size = placeholder_size
	_mesh.mesh = box_mesh

	# Collision para picking del ratón (ajustada al bloque, sin cápsula/esfera)
	if _collision == null:
		_collision = CollisionShape3D.new()
		_collision.name = "CollisionShape3D"
		add_child(_collision)
	# SIEMPRE asignar shape, aunque el nodo venga de la escena
	var box_shape := BoxShape3D.new()
	box_shape.size = placeholder_size
	_collision.shape = box_shape

func _update_visual() -> void:
	if _mesh == null:
		return

	# Color temporal por facción hasta que lleguen materiales reales.
	# Autobot = rojo, Decepticon = púrpura/morado.
	var color := Color(0.8, 0.2, 0.2, 1.0) if owner_player_id == 1 else Color(0.8, 0.2, 0.8, 1.0)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh.material_override = mat

	# Elevación visual según el tile actual
	if current_tile:
		position.y = HexTile.ELEVATION_STEP_HEIGHT * current_tile.elevation + 0.25
	else:
		# Unidad en reserva: posición visual fuera del tablero (área de reserva)
		# Separar por jugador para que no queden una encima de otra
		var reserve_offset := Vector3(-25.0, 5.0, 0.0)
		if owner_player_id == 2:
			reserve_offset.z = 10.0
		else:
			reserve_offset.z = -10.0
		position = reserve_offset

## Selecciona esta unidad (llamado desde BattleScene).
func select() -> void:
	unit_selected.emit(self)

## Deselect visual (opcional, por ahora sin efecto visual distinto).
func deselect() -> void:
	pass

## Devuelve la cantidad de escudos activos (boca arriba).
func get_shields() -> int:
	return shields_active
