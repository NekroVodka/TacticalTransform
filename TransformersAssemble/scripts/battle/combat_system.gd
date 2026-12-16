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

	# Paso 5: Tirar dados d10
	var hits := 0
	var critical := false
	for i in range(dice_count):
		var roll := randi_range(1, 10)
		if roll == 1:
			continue  # fallo automático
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
