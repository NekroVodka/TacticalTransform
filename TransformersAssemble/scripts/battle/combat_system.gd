extends Node
class_name CombatSystem

## Sistema de combate separado: dados d10, secuencia de ataque, daño, escudos, línea de visión.
## Responsabilidad única: resolver un ataque entre dos unidades según reglas de Gundam Assemble.

signal combat_started(attacker: Unit, target)
signal combat_finished(attacker: Unit, target, damage_dealt: int, target_defeated: bool)
signal damage_applied(actor, damage: int, hp_remaining: int)
signal unit_defeated(actor)
signal combat_blocked(attacker: Unit, target, reason: String)

# --- Configuración de armas placeholder (hasta que lleguen cartas reales) ---
# En futuro: cargar desde unit_data.weapons
const DEFAULT_STRENGTH: int = 4
const DEFAULT_RANGE: int = 1
const DEFAULT_TL_COST: int = 2

# Referencia al grid (la pasa BattleScene al crear el sistema; needed for LoS).
var hex_grid = null

func setup(p_hex_grid) -> void:
	hex_grid = p_hex_grid

## Resuelve un ataque completo siguiendo los 9 pasos oficiales de Gundam Assemble.
## Resuelve un ataque completo. `weapon` (WeaponData) aporta rango/fuerza/TL reales;
## si es null se usan los DEFAULT_* (retrocompatible).
func resolve_attack(attacker: Unit, target, weapon = null) -> void:
	if attacker == null or target == null:
		return
	if not is_instance_valid(attacker) or not is_instance_valid(target):
		return
	if attacker.current_tile == null or target.current_tile == null:
		return

	# Valores por defecto (fallback retrocompatible).
	var weapon_range := DEFAULT_RANGE
	var tl_cost := DEFAULT_TL_COST
	var dice_count := DEFAULT_STRENGTH
	if weapon != null:
		ErrorLogger.log("[Combat] Atacando con arma: %s (Rango %d, TL %d, Fuerza %d)" % [
			weapon.display_name, weapon.flechas, weapon.cronometro, weapon.punio_impacto
		])
		weapon_range = weapon.flechas
		tl_cost = weapon.cronometro
		dice_count = weapon.punio_impacto
		if dice_count <= 0:
			dice_count = 1
	else:
		ErrorLogger.log("[Combat] SIN ARMA (null): usando DEFAULT_* (rango 1, TL 2, fuerza 4)")
	# Strength Upgrades: +1 dado de ataque por mejora (regla GA, permanente)
	dice_count += attacker.strength_upgrades

	# Paso 1-2: Validar alcance y línea de visión
	var distance := hex_distance(attacker.current_tile, target.current_tile)
	if distance > weapon_range:
		ErrorLogger.log("[Combat] Fuera de rango: %d > %d." % [distance, weapon_range])
		combat_blocked.emit(attacker, target, "Fuera de rango")
		combat_finished.emit(attacker, target, 0, false)
		return
	# Línea de visión real (reglas GA: elevacion del terreno y bloqueos)
	if not has_line_of_sight(attacker, target):
		ErrorLogger.log("[Combat] Sin línea de visión: ataque bloqueado.")
		combat_blocked.emit(attacker, target, "Sin línea de visión")
		combat_finished.emit(attacker, target, 0, false)
		return

	combat_started.emit(attacker, target)

	# Paso 3: Pagar coste TL (antes de resolver)
	GameState.pay_timeline_cost(attacker, tl_cost)

	# Paso 4: Respuestas [Before Attack Roll] - placeholder (expansible)

	# Paso 5: Tirar dados d10. Regla GA: cada modificador de accuracy suma/resta
	# al VALOR de cada dado (impacto en 4+, critico en 9+, 1 fallo automatico).
	var hits := 0
	var critical := false
	# Terreno y elevación: -1 AGUA/DEBRIS (apilable atacante/objetivo),
	# -2 MINOVSKY no adyacente (sin apilar), +1 al atacar desde mayor elevacion.
	var accuracy_mod := _terrain_accuracy_modifier(attacker.current_tile, target.current_tile, distance)
	if accuracy_mod != 0:
		ErrorLogger.log("[Combat] Accuracy %+d: cada dado se modifica en %+d." % [accuracy_mod, accuracy_mod])
	for i in range(dice_count):
		var roll := randi_range(1, 10) + accuracy_mod
		if roll <= 1:
			continue  # fallo automático (1, o peor con modificadores negativos)
		elif roll >= 9:
			critical = true
			hits += 1
		elif roll >= 4:
			hits += 1

	# Paso 6: Respuestas [After Attack Roll] - placeholder (expansible)

	# Paso 7: Efecto crítico (una sola vez por ataque)
	var critical_bonus := 0
	if critical:
		critical_bonus = 2  # Damage +2 placeholder

	# Paso 8: Calcular daño. Los escudos del DEFENSOR se aplican dentro de
	# take_damage (cada escudo activo evita 1 daño y se gira; regla GA Shield).
	var damage_after_shields := hits + critical_bonus

	# Paso 9: Aplicar daño al objetivo
	target.take_damage(damage_after_shields)
	damage_applied.emit(target, damage_after_shields, target.hp)

	var target_defeated := false
	if target.hp <= 0:
		target.die()
		target_defeated = true
		unit_defeated.emit(target)

	combat_finished.emit(attacker, target, damage_after_shields, target_defeated)

## Modificadores de accuracy por terreno (datos de terrain_types.gd):
## - AGUA/DEBRIS: -1 atacando desde el tile del atacante y -1 atacando a un
##   objetivo en ese tile (apilable entre atacante y objetivo).
## - MINOVSKY: -2 en ataques NO adyacentes (distancia > 1) si el atacante o el
##   objetivo estan dentro; no apila (aunque ambos lo esten).
func _terrain_accuracy_modifier(attacker_tile, target_tile, distance: int) -> int:
	var mod := 0
	if attacker_tile != null:
		var data := TerrainTypes.get_data(attacker_tile.terrain_type)
		mod += int(data.get("accuracy_modifier_attacker", 0))
	if target_tile != null:
		var data_t := TerrainTypes.get_data(target_tile.terrain_type)
		mod += int(data_t.get("accuracy_modifier_target", 0))
	# Minovsky (no apila): solo en ataques no adyacentes
	if distance > 1:
		var in_minovsky := false
		if attacker_tile != null and attacker_tile.terrain_type == TerrainTypes.TerrainType.MINOVSKY:
			in_minovsky = true
		if target_tile != null and target_tile.terrain_type == TerrainTypes.TerrainType.MINOVSKY:
			in_minovsky = true
		if in_minovsky:
			var min_data := TerrainTypes.get_data(TerrainTypes.TerrainType.MINOVSKY)
			mod += int(min_data.get("minovsky_accuracy_penalty", -2))
	# Elevacion (regla GA): atacar desde mayor altura que el objetivo da +1 Accuracy.
	if attacker_tile != null and target_tile != null and attacker_tile.elevation > target_tile.elevation:
		mod += 1
	return mod

## Calcula distancia hex entre dos tiles.
func hex_distance(a: HexTile, b: HexTile) -> int:
	if a == null or b == null:
		return 999
	var dq := int(a.axial_coordinates.x) - int(b.axial_coordinates.x)
	var dr := int(a.axial_coordinates.y) - int(b.axial_coordinates.y)
	var ds := (-int(a.axial_coordinates.x) - int(a.axial_coordinates.y)) - (-int(b.axial_coordinates.x) - int(b.axial_coordinates.y))
	if dq < 0:
		dq = -dq
	if dr < 0:
		dr = -dr
	if ds < 0:
		ds = -ds
	return maxi(dq, maxi(dr, ds))

## Linea de vision REAL (reglas GA del manual: secciones Elevation + Line of Sight).
## Se traza una linea imaginaria entre los centros de los hexes de atacante y objetivo.
## Bloqueada si la linea pasa por:
##   1. Terreno a mayor elevacion que AMBOS.
##   2. Enemigos distintos del objetivo a la misma elevacion que AMBOS (las
##      unidades/estructuras ALIADAS no bloquean).
##   3. Con elevaciones distintas: terreno o enemigo a la elevacion del que esta
##      mas alto (se ve por encima de lo que esta mas bajo).
## Las estructuras enemigas (Base/Garrison) quedan para cuando existan en el mapa.
func has_line_of_sight(attacker: Unit, target) -> bool:
	if attacker == null or target == null:
		return false
	if attacker.current_tile == null or target.current_tile == null:
		return false
	var tile_a := attacker.current_tile
	var tile_b: HexTile = target.current_tile
	if tile_a == tile_b:
		return true
	var e_a := tile_a.elevation
	var e_b: int = tile_b.elevation
	var hi := maxi(e_a, e_b)
	var same_elevation: bool = e_a == e_b
	# Elevacion a la que un bloqueante interfiere (reglas 2 y 3).
	var blocker_elevation := e_a if same_elevation else hi
	for tile in _line_tiles_between(tile_a, tile_b):
		if tile == tile_a or tile == tile_b:
			continue
		# Regla 1: terreno mas alto que ambos
		if tile.elevation > hi:
			return false
		# Regla 3 (elevaciones distintas): terreno a la altura del mas alto
		if not same_elevation and tile.elevation == hi:
			return false
		# Regla 2: bloqueante ENEMIGO (no el objetivo: Unidad o Garrison) a la elevacion bloqueante
		var occupant: Variant = tile.occupying_unit
		if occupant != null and occupant != target and occupant != attacker:
			var is_enemy_blocker := false
			if occupant is Unit or occupant is Garrison:
				if occupant.owner_player_id != attacker.owner_player_id:
					is_enemy_blocker = true
			if is_enemy_blocker and tile.elevation == blocker_elevation:
				return false
	return true

## Muestrea la linea entre los hexes de dos tiles y devuelve los tiles intermedios que cruza.
## Interpolacion en coordenadas axiales (aproximacion centrada, suficiente para el prototipo).
func _line_tiles_between(a: HexTile, b: HexTile) -> Array[HexTile]:
	var result: Array[HexTile] = []
	if hex_grid == null:
		return result
	var q0 := a.axial_coordinates.x
	var r0 := a.axial_coordinates.y
	var q1 := b.axial_coordinates.x
	var r1 := b.axial_coordinates.y
	var dq := q1 - q0
	var dr := r1 - r0
	var samples := maxi(absi(dq), absi(dr)) * 3 + 8
	for i in range(1, samples):
		var t := float(i) / float(samples)
		var q: int = int(round(q0 + dq * t))
		var r: int = int(round(r0 + dr * t))
		if q == q0 and r == r0:
			continue
		if q == q1 and r == r1:
			continue
		var tile = hex_grid.get_tile_by_axial(Vector2i(q, r))
		if tile != null:
			result.append(tile)
	return result
