extends Node3D
class_name MapToken

## Ficha de mapa (reglas GA Upgrades + Energy):
## - MEJORA: se coloca boca abajo; al recogerse revela un tipo aleatorio
##   entre los tres del manual (Shield / Speed / Strength).
## - ENERGÍA: se guarda en la ficha de unidad y se gasta en habilidades.
## No bloquea movimiento ni línea de visión. Solo se recoge al TERMINAR un
## movimiento en su hexágono (pasar por encima no vale).

var token_type: int = 0  # 0 = mejora boca abajo, 1 = energía
var current_tile: HexTile = null

func setup(p_type: int, p_tile: HexTile) -> void:
	token_type = p_type
	if p_tile:
		place_on_tile(p_tile)
	_build_visuals()

func place_on_tile(tile: HexTile) -> void:
	if tile == null:
		return
	current_tile = tile
	global_position = HexTile.surface_position(tile) + Vector3(0, 0.15, 0)

## Visual placeholder: loseta gris (mejora oculta) o amarilla (energía).
func _build_visuals() -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = "TokenMesh"
	var box := BoxMesh.new()
	box.size = Vector3(0.34, 0.08, 0.34)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.80, 0.20) if token_type == 1 else Color(0.50, 0.50, 0.55)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = mat
	add_child(mesh)

## Recoge la ficha y la retira del tablero.
## Devuelve "energy", "shield", "speed" o "strength".
func collect() -> String:
	var result := "energy"
	if token_type == 0:
		# Escenario: mejoras aleatorias boca abajo -> tipo al recoger.
		var types := ["shield", "speed", "strength"]
		result = types[randi() % types.size()]
	GameState.unregister_map_token(self)
	queue_free()
	return result

## Texto legible para la UI (sin revelar el tipo de la mejora oculta).
func get_display_text() -> String:
	return "Energía" if token_type == 1 else "Mejora (boca abajo)"