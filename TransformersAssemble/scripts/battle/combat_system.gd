extends Node
class_name CombatSystem

## Sistema de combate separado: dados d10, secuencia de ataque, daño, escudos, línea de visión.
## Responsabilidad única: resolver un ataque entre dos unidades según reglas de Gundam Assemble.

signal combat_started(attacker: Unit, target: Unit)
signal combat_finished(attacker: Unit, target: Unit, damage_dealt: int, target_defeated: bool)
signal damage_applied(unit: Unit, damage: int, hp_remaining: int)
signal unit_defeated(unit: Unit)

# --- Configuración de armas placeholder (hasta que lleguen cartas reales) ---
# En futuro: cargar desde unit_data.weapons
const DEFAULT_STRENGTH: int = 4
const DEFAULT_RANGE: int = 1
const DEFAULT_TL_COST: int = 2

## Resuelve un ataque completo siguiendo los 9 pasos oficiales de Gundam Assemble.
## Resuelve un ataque completo. `weapon` (WeaponData) aporta rango/fuerza/TL reales;
## si es null se usan los DEFAULT_* (retrocompatible).
func resolve_attack(attacker: Unit, target: Unit, weapon = null) -> void:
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

	combat_started.emit(attacker, target)

	# Paso 1-2: Validar alcance y línea de visión
	var distance := hex_distance(attacker.current_tile, target.current_tile)
	if distance > weapon_range:
		combat_finished.emit(attacker, target, 0, false)
		return

	# Paso 3: Pagar coste TL (antes de resolver)
	GameState.pay_timeline_cost(attacker, tl_cost)

	# Paso 4: Respuestas [Before Attack Roll] - placeholder (expansible)

	# Paso 5: Tirar dados d10 con modificadores de accuracy por terreno
	var hits := 0
	var critical := false
	# Terreno: -1 accuracy atacando desde/hacia AGUA o DEBRIS (apilable);
	# -2 MINOVSKY en ataques no adyacentes (sin apilar).
	var accuracy_mod := _terrain_accuracy_modifier(attacker.current_tile, target.current_tile, distance)
	# Cada punto negativo de accuracy sube el umbral de impacto (4+ por defecto).
	var hit_threshold := 4 + accuracy_mod
	if accuracy_mod != 0:
		ErrorLogger.log("[Combat] Terreno: accuracy %d -> impacto en %d+ (distancia %d)" % [accuracy_mod, hit_threshold, distance])
	for i in range(dice_count):
		var roll := randi_range(1, 10)
		if roll == 1:
			continue  # fallo automático
		elif roll >= 9:
			critical = true
			hits += 1
		elif roll >= hit_threshold:
			hits += 1

	# Paso 6: Respuestas [After Attack Roll] - placeholder (expansible)

	# Paso 7: Efecto crítico (una sola vez por ataque)
	var critical_bonus := 0
	if critical:
		critical_bonus = 2  # Damage +2 placeholder

	# Paso 8: Calcular daño y aplicar escudos
	var raw_damage := hits + critical_bonus
	var shields := int(attacker.get_shields()) if attacker.has_method("get_shields") else 0
	var damage_after_shields := maxi(0, raw_damage - shields)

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

## Verifica si hay línea de visión entre dos tiles (placeholder simplificado).
func has_line_of_sight(attacker_tile: HexTile, target_tile: HexTile, weapon_range: int) -> bool:
	if attacker_tile == null or target_tile == null:
		return false
	if weapon_range <= 1:
		return true  # Ataque adyacente no necesita LoS
	# TODO: Implementar comprobaci��n real de LoS contra terreno e unidades
	return true
