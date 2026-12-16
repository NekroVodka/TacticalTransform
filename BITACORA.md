# Bitácora de cambios — TacticalTransform

> Bitácora mantenida por el programador senior a cargo del proyecto.  
> Cada entrada registra una acción de desarrollo, el archivo afectado, el motivo y el estado.

---

## Entrada 001 — 2026-12-15 | Corregido error de sintaxis bloqueante

**Archivo:** `TransformersAssemble/scripts/board/hex_grid.gd`  
**Línea:** 17  
**Acción:** Eliminado dos puntos (`:`) sobrante al final de la declaración `@export`.

**Antes:**
```gdscript
@export var hex_size: float = 1.2:
```

**Después:**
```gdscript
@export var hex_size: float = 1.2
```

**Motivo:** El carácter `:` final es inválido en GDScript y provocaba un error de parse que impedía cargar el proyecto en Godot 4.7.

**Estado:** ✅ Corregido. Pendiente de verificación en el editor Godot.

**Próximo paso sugerido:** Crear `TimelineManager` (Fase 2 de la hoja de ruta) para implementar el sistema de activación por Timeline, que es el núcleo del juego y actualmente no existe.

---

## Entrada 002 — 2026-12-15 | TimelineManager eliminado por redundancia con GameState

**Archivos:**
- `TransformersAssemble/scripts/autoload/timeline_manager.gd` (eliminado)
- `TransformersAssemble/project.godot` (revertido: sección [autoload] solo con GameSettings)

**Acción:** Se detectó que ya existe `TransformersAssemble/scripts/autoload/game_state.gd` como Autoload, el cual ya gestiona:
- Pista de Timeline (10 espacios × 2 Phases)
- `register_unit` / `unregister_unit`
- `get_next_activating_unit()` con ordenación por jugador
- `pay_timeline_cost(unit, cost)` para avanzar tokens por coste de acción
- `start_activation` / `end_activation` con señales
- `add_vp` / `get_vp` para puntuación
- `phase_changed`, `timeline_space_changed`, `unit_activated`, `activation_ended`, `vp_changed`, `game_ended_signal`

**Decisión de senior:** No mantener dos sistemas de Timeline paralelos. Se elimina `TimelineManager` y se trabaja sobre `GameState` existente.

**Estado:** ✅ Completado (eliminación y limpieza)

---

## Entrada 003 — 2026-12-15 | Auditoría completa del estado actual

**Archivos leídos y entendidos:**
- `scripts/autoload/game_state.gd` — Timeline, activaciones, VP, fase, unidades (YA FUNCIONAL)
- `scripts/battle/combat_system.gd` — Ataques d10, daño, escudos, críticos (YA FUNCIONAL, pero con constantes hardcodeadas)
- `scripts/units/unit_data.gd` — Recurso de datos estáticos de unidad (armas son Array[String] placeholder)
- `scripts/units/unit.gd` — Nodo de unidad con HP, escudos, despliegue, Timeline position (YA FUNCIONAL)
- `scenes/units/unit.tscn` — Escena placeholder BoxMesh
- `scripts/battle/battle_scene.gd` — Ya integrado con GameState y CombatSystem (2 unidades desplegadas: A01 y O14)

**Estado actual del proyecto (revision posterior a corrección de bug):**
| Sistema | Estado |
|---------|--------|
| Grilla hexagonal 203 tiles | ✅ Funcional (bug línea 17 corregido) |
| Cámara táctica | ✅ Funcional |
| Menú + temas facción | ✅ Funcional |
| GameState (Timeline, VP, fase) | ✅ Funcional |
| CombatSystem (dados, daño, escudos) | ⚠️ Funcional pero con constantes hardcodeadas |
| Unit / UnitData | ✅ Funcional (placeholder visual) |
| Cartas de táctica | ❌ Faltante |
| Estados (Disarm, Fracture, Slow, etc.) | ❌ Faltante |
| Terreno en pathfinding/combate | ⚠️ Datos existen (terrain_types.gd) pero no integrados |
| Objetivos / victoria por escenario | ❌ Faltante |

**Decisión de senior:** No crear TimelineManager (duplicaría GameState). El siguiente cambio concreto es hacer que `CombatSystem` lea stats de arma de `UnitData` en lugar de constantes `DEFAULT_STRENGTH/RANGE/TL_COST`.

---

## Entrada 004 — ✅ Completado | Armas reales desde las cartas (WeaponData)

**Archivos:**
- `TransformersAssemble/scripts/units/weapon_data.gd` (nuevo Resource)
- `TransformersAssemble/scripts/units/unit_data.gd` (`weapons: Array[WeaponData]`)
- `TransformersAssemble/scripts/battle/combat_system.gd` (`resolve_attack(attacker, target, weapon)`)
- `TransformersAssemble/scripts/battle/battle_scene.gd` (arma equipada, teclas 1/2, spawn desde .tres)

**Acción:** `CombatSystem` ya no usa constantes fijas para atacar. Cada arma aporta rango/fuerza/TL desde la carta mediante `WeaponData`. Mapeo confirmado por el usuario: `[FLECHAS]`=rango en hex, `[PUÑO/IMPACTO]`=fuerza (dados), `[CRONÓMETRO]`=coste TL. Los `DEFAULT_*` quedan como fallback retrocompatible.

**Estado:** ✅ Completado (código). Pendiente validación en Godot 4.7.2.

---

## Entrada 005 — Pendiente | Cartas de táctica (15 cartas de IdeaBase)

**Archivos:** `scenes/units/unit.tscn`, `scripts/units/unit.gd` (nuevos)  
**Acción:** Sustituir la cápsula roja placeholder por una escena de unidad real con stats (HP, VP, TL inicial, Traits, armas). Squad de 3 unidades por jugador, despliegue desde Base o Carrier.

**Estado:** ⏳ Pendiente

---

## Entrada 006 — 2026-12-16 | Cartas build 1.0 (6 Transformers) + spawn 1v1

**Archivos:**
- `TransformersAssemble/resources/units/*.tres` (nuevos: optimus_prime, bumblebee, grimlock, megatron, starscream, soundwave)
- `TransformersAssemble/scripts/units/weapon_data.gd` (nuevo Resource con los 3 valores icónicos conservados tal cual)
- `TransformersAssemble/scripts/battle/battle_scene.gd` (spawn desde tarjetas; armas 1/2; arma mostrada en HUD)

**Acción:** Creadas las 6 tarjetas Transformers (3 Autobots + 3 Decepticons) como recursos `.tres` con datos **exactos** del compendio (`IdeaBase/RefUnitCards/1.0/`): HP/VP/TL y 2 armas por carta con `[CRONÓMETRO]/[FLECHAS]/[PUÑO]`. Valores no numéricos (p.ej. `SP` en Cluster Missiles) se conservan como texto y el arma queda **no seleccionable** hasta confirmar su mecánica (sin inventar reglas). Spawn actual: **Optimus Prime (A01) vs Megatron (O14)** 1v1; escalado a 3v3 cuando se valide.

**Estado:** ✅ Código completo. Pendiente validación en Godot 4.7.2.

**Siguiente:** validar ataque con rango/fuerza/TL reales (Optimus: Ion Blaster rango 2 / TL 3 / 5 dados; Megatron: Fusion Cannon rango 3 / TL 4 / 8 dados) y luego escalar a spawn 3v3.

---
