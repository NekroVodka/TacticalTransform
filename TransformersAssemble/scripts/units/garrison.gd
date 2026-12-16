extends Node3D
class_name Garrison

## Garrison (guarnicion de escenario). Reglas GA 14.3:
## - ENEMIGA: se puede atacar (1 HP); derrotarla da 2 VP a su duenio rival.
## - ALIADA: se rescata estando una unidad activa ADYACENTE y pagando 2 TL;
##   el rescate da 2 VP.
## - Las enemigas bloquean movimiento y linea de vision y provocan Engagement.
## - Las aliadas no bloquean (se puede pasar por encima de ellas).
## Escenario Sleeping Leviathan: 7 por jugador.

var owner_player_id: int = 1
var display_name: String = "Garrison"
var hp: int = 1
var current_tile: HexTile = null
var is_rescued: bool = false

@export var placeholder_size: Vector3 = Vector3(0.5, 0.7, 0.5)

func setup(p_owner: int, p_tile: HexTile) -> void:
	owner_player_id = p_owner
	display_name = "Garrison (J%d)" % p_owner
	if p_tile:
		place_on_tile(p_tile)
	_build_visuals()

func place_on_tile(tile: HexTile) -> void:
	if tile == null:
		return
	current_tile = tile
	tile.set_occupant(self)
	global_position = HexTile.surface_position(tile) + Vector3(0, 0.35, 0)

## Visual placeholder: caja de color de faccion (luego malla real).
func _build_visuals() -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = "GarrisonMesh"
	var box := BoxMesh.new()
	box.size = placeholder_size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.35, 0.35) if owner_player_id == 1 else Color(0.80, 0.40, 0.85)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = mat
	add_child(mesh)

func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	hp = maxi(0, hp - amount)

## Derrotada: libera su tile y desaparece del tablero.
func die() -> void:
	if current_tile and is_instance_valid(current_tile) and current_tile.occupying_unit == self:
		current_tile.set_occupant(null)
	current_tile = null
	is_rescued = false
	queue_free()

## Rescatada (aliada): libera su tile y desaparece del tablero.
func rescue() -> void:
	if current_tile and is_instance_valid(current_tile) and current_tile.occupying_unit == self:
		current_tile.set_occupant(null)
	current_tile = null
	is_rescued = true
	queue_free()

func is_alive() -> bool:
	return hp > 0 and is_instance_valid(self)

## true si este garrison es enemigo del jugador dado.
func is_enemy_of(player_id: int) -> bool:
	return owner_player_id != player_id