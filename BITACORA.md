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

## Entrada 004 — En progreso | Integrar UnitData.weapon_stats en CombatSystem

**Archivos:**
- `TransformersAssemble/scripts/units/unit_data.gd` (añadir campos de arma)
- `TransformersAssemble/scripts/battle/combat_system.gd` (leer de unit_data en lugar de constantes)

**Acción:** Añadir `@export` para weapon_strength, weapon_range, weapon_tl_cost a UnitData. Modificar CombatSystem.resolve_attack para usar attacker.unit_data en lugar de constantes.

**Estado:** ⏳ En progreso

---

## Entrada 005 — Pendiente | Cartas de táctica (15 cartas de IdeaBase)

**Archivos:** `scenes/units/unit.tscn`, `scripts/units/unit.gd` (nuevos)  
**Acción:** Sustituir la cápsula roja placeholder por una escena de unidad real con stats (HP, VP, TL inicial, Traits, armas). Squad de 3 unidades por jugador, despliegue desde Base o Carrier.

**Estado:** ⏳ Pendiente

---
