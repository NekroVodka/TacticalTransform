# BITÁCORA DE DESARROLLO — TacticalTransform / TransformersAssemble

> Legible por humanos e IA. Escrita desde la perspectiva de un programador senior.
> Fecha de inicio: 2026-12-15
> Rama actual: `clase` (commit `5fbc76e`)
> Ramas seguras: `main` y `casa` en commit `06f9f2a` (inicio del día)

## 1. Contexto y estado inicial del repositorio

- **Repo:** `TacticalTransform`. Rama `main` (segura). Remoto: `https://github.com/NekroVodka/TacticalTransform.git`.
- **Motor:** Godot 4.7, GDScript, Forward Plus, 1280×720.
- **Carpeta del juego:** `TransformersAssemble/`.
- **Documentación (`IdeaBase/`):** Reglamento completo de *Gundam Assemble Core Rulebook v1.0* (52 pp.), 4 escenarios, 15 cartas de táctica, Q&A de 65 preguntas, simulación de partida con pseudocódigo.
- **Brecha crítica:** el código original tenía UNA unidad hardcodeada; las reglas de Gundam Assemble requieren MÚLTIPLES unidades con DUEÑO, Timeline, escuadras, cartas, VP, etc.

## 2. Árbol de archivos del código (estado actual)

```
TransformersAssemble/
├── project.godot                          (config Godot 4.7, 3 autoloads)
├── icon.svg
├── scenes/
│   ├── main_menu.tscn
│   ├── battle/battle_scene.tscn
│   └── units/unit.tscn                    (placeholder BoxMesh, sin modelos 3D)
└── scripts/
    ├── autoload/
    │   ├── game_settings.gd               (facciones, audio, video, paletas)
    │   ├── game_state.gd                  (Timeline, activaciones, VP, log)
    │   └── error_logger.gd                (logs a user://logs/)
    ├── board/
    │   ├── board_manager.gd               (gestor de nivel tablero)
    │   ├── hex_grid.gd                    (203 hexes flat-top, axial, vecinos, BFS)
    │   ├── hex_tile.gd                    (un hex: datos + estado visual)
    │   └── terrain_types.gd               (7 tipos de terreno)
    ├── battle/
    │   ├── battle_scene.gd                (orquestador: input, UI, Timeline, conexiones)
    │   └── combat_system.gd               (combate: dados d10, daño, escudos, LoS)
    ├── camera/tactical_camera.gd          (cámara XCOM-like)
    └── units/
        ├── unit_data.gd                   (Resource: datos estáticos de unidad)
        └── unit.gd                        (Area3D: estado dinámico, hp, shields, die())
```

## 3. Autoloads registrados en `project.godot`

| Nombre | Ruta | Rol |
|--------|------|-----|
| `GameSettings` | `*res://scripts/autoload/game_settings.gd` | Facciones, audio, video, paletas |
| `GameState` | `*res://scripts/autoload/game_state.gd` | Timeline, activaciones, VP, log |
| `ErrorLogger` | `*res://scripts/autoload/error_logger.gd` | Logs de depuración en `user://logs/` |

## 4. Grupos de trabajo completados

### Grupo A — Múltiples unidades y dueños (COMPLETADO)
- `unit_data.gd`: Resource con datos estáticos (id, nombre, facción, hp_max, vp_value, timeline_start, etc.)
- `unit.gd`: Area3D con estado dinámico (hp, shields, timeline_position, current_tile, owner_player_id, is_deployed). Métodos: setup(), place_on_tile(), take_damage(), die(), redeploy(), get_shields().
- `unit.tscn`: Escena placeholder con BoxMesh y BoxShape3D (sin modelos 3D).
- `battle_scene.gd`: Múltiples unidades (Array[Unit]), active_unit, current_player_id, despliegue en base (A01 para P1, O14 para P2).

### Grupo B — Sistema de Timeline y Activaciones (COMPLETADO)
- `game_state.gd`: Autoload con phase (1-2), current_timeline_space (1-10), orden de activación por alternancia, pay_timeline_cost(), start_activation(), end_activation(), add_vp().
- Unidades se crean desplegadas en sus bases (estilo ajedrez).
- Solo se activa la unidad que le toca según Timeline.

### Grupo C — Sistema de Combate (COMPLETADO — Fase 1)
- `combat_system.gd`: Script separado, nodo hijo de battle_scene.
- Secuencia de ataque en 9 pasos oficiales de Gundam Assemble.
- Dados d10: Strength = nº de dados, impacto en 4+, crítico en 9/10, 1 falla automática.
- Daño = impactos + crítico_bonus, escudos previenen 1 daño cada uno (aplicados después de modificadores).
- Línea de visión: Range 1 no requiere LoS; Range 2+ requiere LoS (placeholder).
- Señales: combat_started, combat_finished, damage_applied, unit_defeated.
- Conectado en `battle_scene.gd` como nodo hijo.

## 5. Sistema de ErrorLogger (NUEVO)

- `error_logger.gd`: Autoload que guarda logs con timestamp en `user://logs/debug_YYYY-MM-DD_HH-MM-SS.log`.
- Métodos: `log(message)`, `log_error(message)`, `close()`.
- Disponible desde cualquier script como `ErrorLogger.log("mensaje")`.

## 6. Errores encontrados y corregidos (sesión completa)

| Error | Causa raíz | Corrección aplicada |
|-------|------------|---------------------|
| `Identifier "GD" not declared` | Godot 4.x no tiene `GD.load` | Reemplazado por `load()` |
| `Cannot infer the type` | Tipado estático sin tipo explícito | Declarado `: PackedScene`, `: Node3D`, `: int`, `: bool` |
| `Cannot get class 'Unit'` | `type="Unit"` en tscn sin ClassDB | Cambiado a `type="Node3D"` + `script = ExtResource` |
| `Unit no detectada al hacer clic` | `Unit` heredaba de `Node3D` (collision invisible al raycast) | Cambiado a `extends Area3D` y `type="Area3D"` |
| `Cápsula/esfera sobrante` | `SphereShape3D` en lugar de `BoxShape3D` | Reemplazado por `BoxShape3D` con `size = placeholder_size` |
| `Variable "game_ended" same name as signal` | Conflicto señal/variable | Señal → `game_ended_signal`, var → `_game_ended` |
| `Class "GameState" hides an autoload singleton` | `class_name` duplicaba el autoload | Eliminado `class_name GameState` |
| `Unexpected "?"` (ternario C-style) | `cond ? a : b` no es GDScript | Cambiado a `a if cond else b` |
| `Identifier "_on_tile_hovered" not declared` | Función faltante | Agregada `func _on_tile_hovered(tile)` |
| `Cannot infer type of "shields"` | Variable sin tipo en combat_system.gd | `var shields: int := 0` |
| `Cannot infer type` en hex_distance | Variables sin tipo | `var dq: int`, `var dr: int`, `var ds: int` |

## 7. Notas de diseño (principios senior aplicados)

1. **Separación datos/instancia:** `UnitData` (Resource) guarda lo estático; `Unit` (Area3D) guarda el estado dinámico.
2. **Sin depender de modelos 3D:** Placeholder BoxMesh generado por código; fácil cambiar cuando lleguen modelos reales.
3. **Scripts separados por responsabilidad:** `combat_system.gd` es independiente; si falla, no rompe movimiento ni UI.
4. **Tipado estático:** Todas las variables en GDScript tienen tipo explícito para evitar errores de parse en Godot 4.7.
5. **Picking robusto:** Raycast 3D con `Area3D` para detectar unidades al hacer clic.

## 8. Próximos pasos recomendados

1. **Probar en Godot 4.7:** Abrir `battle_scene.tscn`, ejecutar, verificar que no hay errores de consola.
2. **Verificar combate:** Seleccionar unidad, hacer clic en enemiga dentro de rango, confirmar que se ejecuta ataque con dados y daño.
3. **Grupo D:** Cartas de Táctica (mazo de 9, 15 cartas existentes, Signature Tags).
4. **Grupo E:** Objetivos, Garrisons, puntuación VP, escenario Sleeping Leviathan.
5. **Grupo F:** HUD de batalla, panel de cartas, setup de escuadra.
6. **Grupo H:** Pruebas unitarias, validación contra Q&A, documentación técnica.

## 9. Estado de ramas de git

| Rama | Commit | Contenido |
|------|--------|-----------|
| `main` | `06f9f2a` | Versión segura (inicio del día: "Menu y mapa jugable") |
| `casa` | `06f9f2a` | Versión segura (inicio del día) |
| `clase` | `5fbc76e` | Todo el trabajo de hoy (A, B, C + ErrorLogger) |

## 10. Cómo usar ErrorLogger

Desde cualquier script GDScript:
```gdscript
ErrorLogger.log("mensaje de depuración")
ErrorLogger.log_error("algo salió mal")
```
Los archivos se guardan en `user://logs/debug_YYYY-MM-DD_HH-MM-SS.log`.

---