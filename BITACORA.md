# BITÁCORA DE DESARROLLO — TacticalTransform / TransformersAssemble

> Legible por humanos e IA. Escrita desde la perspectiva de un programador senior.
> Fecha de inicio: 2026-12-15

## 1. Contexto y estado inicial del repositorio

- **Repo:** `TacticalTransform` (1 solo commit: `06f9f2a Menu y mapa jugable`). Rama `main`. Remoto: `https://github.com/NekroVodka/TacticalTransform.git`.
- **Motor:** Godot 4.7, GDScript, Forward Plus, 1280×720.
- **Carpeta del juego:** `TransformersAssemble/`.
- **Código existente (8 archivos .gd):**
  - `scripts/autoload/game_settings.gd`: singleton con facciones (Autobots/Decepticons), audio, video, paletas de color.
  - `scripts/board/hex_grid.gd`: genera 203 hexes flat-top (columnas A–O), coordenadas axiales, vecinos, distancia hex, alcance BFS, costes de movimiento, elevación.
  - `scripts/board/hex_tile.gd`: un hex con `is_occupied`, `occupying_unit`, `elevation`, `terrain_type`, estados visuales.
  - `scripts/board/board_manager.gd`: gestor de nivel tablero, señales de selección/hover.
  - `scripts/board/terrain_types.gd`: 7 tipos de terreno (Normal, Agua, Escombros, Elevado, Infranqueable, Minovsky, Custom).
  - `scripts/camera/tactical_camera.gd`: cámara XCOM-like (orbitar, pan, zoom).
  - `scripts/battle/battle_scene.gd`: **prototipo Stage 1-4**. Renderiza tablero, coloca **una sola unidad prototipo** (`%PrototypeUnit`) en H07, permite inspección de tiles, rango de movimiento (Advance 3) y movimiento animado por BFS.
  - `scripts/main_menu.gd`: menú principal con paneles, selector de facción, opciones audio/video.
- **Documentación (`IdeaBase/`):** Reglamento completo de *Gundam Assemble Core Rulebook v1.0* (52 pp.), 4 escenarios (Sleeping Leviathan, Azure Fang, Lockdown, Gravedigger), 15 cartas de táctica, Q&A de 65 preguntas, simulación de partida con pseudocódigo.
- **Brecha crítica:** el código tiene UNA unidad hardcodeada; las reglas de Gundam Assemble requieren MÚLTIPLES unidades con DUEÑO (Jugador 1 / Jugador 2), Timeline, escuadras, cartas, VP, etc.

## 2. Decisión de diseño para A.1 (Múltiples unidades y dueños)

**Necesidad A.1:** Soporte de múltiples unidades y dueños (Jugador 1 / Jugador 2). Sustituir el `%PrototypeUnit` único por un sistema de unidades instanciadas con `owner_player_id`.

### Opciones consideradas

| Opción | Descripción | Pros | Contras | Veredicto |
|--------|-------------|------|---------|-----------|
| **A.1.1** | Unidad como escena `Unit.tscn` + `UnitData` Resource + script `Unit.gd` (Node3D) | Idiomática Godot; editable en editor; separa datos de instancia; fácil cambiar modelos 3D después; `UnitData` puede ser .tres por unidad | Requiere crear escena nueva | **SELECCIONADA** |
| A.1.2 | Unidad como nodo puro instanciado por código (sin escena .tscn) | Rápido de programar | Difícil de ajustar visuales en el editor; acopla lógica y arte | Descartado |
| A.1.3 | ECS ligero (entidades + componentes) | Escalable a largo plazo | Sobreingeniería para esta etapa; curva de aprendizaje alta | Descartado (futuro) |

### Diseño seleccionado (A.1.1)

1. **`scripts/units/unit_data.gd`** — `Resource` (`class_name UnitData`). Campos: `id`, `name`, `signature_tag`, `traits[]`, `faction`, `hp_max`, `vp_value`, `timeline_start`, `timeline_position`. Es el "modelo de datos" que luego se cargará desde cartas de unidad (.tres/JSON).
2. **`scripts/units/unit.gd`** — `Node3D` (`class_name Unit`). Tiene referencia a `unit_data`, `owner_player_id`, `current_tile`, `hp`, `timeline_position`, `is_deployed`. Métodos: `setup(data, owner, start_tile)`, `place_on_tile(tile)`, `move_to_tile(tile)`, `take_damage(amount)`, `die()`. Señales: `unit_selected`, `unit_moved`, `unit_defeated`.
3. **`scenes/units/unit.tscn`** — Escena con `Node3D` raíz llamado `Unit`, script `unit.gd`, un `MeshInstance3D` hijo llamado `Mesh` con **BoxMesh placeholder** (sin depender de modelos 3D reales), y `CollisionShape3D` para picking. Cuando lleguen los modelos 3D, solo se cambia el mesh/material en esta escena o en el `UnitData`.
4. **`scripts/battle/battle_scene.gd`** — Reemplazar `var unit: Node3D = %PrototypeUnit` por `var units: Array[Unit]` y `var active_unit: Unit`. Añadir `current_player_id`. Crear unidades de prueba en `_initialize_board_state`. Adaptar `_pick_unit_from_mouse`, `_on_tile_selected`, `_show_movement_range`, `_place_unit_on_tile` y `_update_unit_info`.

## 3. Trabajo planificado hoy (2026-12-15)

- [x] Análisis profundo del repositorio (código + documentación).
- [x] Pliego de necesidades y orden de importancia (8 grupos: A-H).
- [x] Crear BITACORA.md (este archivo).
- [x] Implementar A.1: `UnitData` Resource (`scripts/units/unit_data.gd`).
- [x] Implementar A.1: `Unit` Node3D + escena placeholder (`scripts/units/unit.gd`, `scenes/units/unit.tscn`).
- [x] Adaptar `battle_scene.gd` a múltiples unidades con dueño (Array[Unit], active_unit, current_player_id, _spawn_unit, _select_unit, _deselect_unit, _on_unit_moved/defeated/damaged).
- [ ] Verificar que se ejecuta sin errores (revisar sintaxis GDScript en Godot 4.7).
- [x] Documentar en bitácora qué se hizo y qué falta.

## 4. Trabajo pendiente (días siguientes)

- Grupo B: Sistema de Timeline (2 Phases × 10 espacios, orden de activación, despliegue desde Base/Carrier).
- Grupo C: Combate (secuencia de ataque, dados d10, críticos, escudos, estados Disarm/Slow/Push/Pull, línea de visión).
- Grupo D: Cartas de táctica (mazo de 9, 15 cartas existentes, Signature Tags).
- Grupo E: Objetivos, Garrisons, puntuación VP, escenario Sleeping Leviathan.
- Grupo F: HUD de batalla, panel de cartas, setup de escuadra.
- Grupo G: Multijugador local, red (futuro), guardado.
- Grupo H: Pruebas unitarias, validación contra Q&A, documentación técnica.

## 5. Resumen de implementación de hoy (A.1 — Múltiples unidades y dueños)

### Archivos creados
| Archivo | Tipo | Rol |
|---------|------|-----|
| `TransformersAssemble/scripts/units/unit_data.gd` | Resource (`class_name UnitData`) | Datos estáticos de unidad (carta de unidad): id, nombre, facción, HP, VP, Timeline inicial, armas/habilidades placeholder. |
| `TransformersAssemble/scripts/units/unit.gd` | Node3D (`class_name Unit`) | Instancia de unidad en el tablero. Estado dinámico: hp, timeline_position, current_tile, owner_player_id, is_deployed. Métodos: setup(), place_on_tile(), move_to_tile(), take_damage(), die(), redeploy(). Señales: unit_selected, unit_moved, unit_defeated, unit_damaged. Visual placeholder = BoxMesh coloreado por facción. |
| `TransformersAssemble/scenes/units/unit.tscn` | Escena | Nodo raíz `Unit` con script unit.gd, hijo `Mesh` (MeshInstance3D) y `CollisionShape3D`. Sin modelos 3D; el código genera el BoxMesh en `_ready`. |

### Archivos modificados
| Archivo | Cambio principal |
|---------|------------------|
| `TransformersAssemble/scripts/battle/battle_scene.gd` | Sustituida la unidad única (`%PrototypeUnit`) por `units: Array[Unit]` + `active_unit: Unit` + `current_player_id`. Añadido `_spawn_unit()` para instanciar desde `unit.tscn`. `_on_tile_selected` ahora selecciona la unidad si hay una en el tile, o mueve la `active_unit` si el tile es de movimiento. `_update_unit_info` muestra datos de la unidad activa. Añadidas señales de unidad (mover, derrotar, dañar). |

### Decisiones de diseño tomadas hoy
1. **`UnitData` como Resource separado de `Unit` Node3D:** permite crear cartas de unidad como archivos `.tres` sin tocar código. Cuando lleguen los modelos 3D, solo hay que cambiar el mesh en `unit.tscn` o asignar un material desde `UnitData`.
2. **Placeholder visual sin modelos:** `Unit.gd._ensure_placeholder_visuals()` crea un `BoxMesh` y una `SphereShape3D` si la escena no los tiene. El color se elige por `owner_player_id` (azul = Jugador 1, púrpura = Jugador 2) hasta que existan materiales reales.
3. **Selección por clic:** `_pick_unit_from_mouse` usa raycast 3D y busca hacia arriba en el árbol de nodos para encontrar la `Unit` padre del collider golpeado.
4. **Un turno por activación:** Se respeta el esquema de Gundam Assemble (una unidad activa a la vez, Advance + acción primaria). En esta fase solo se implementa movimiento; ataque y cartas vienen en Grupo C/D.

## 6. Notas de diseño (principios senior aplicados)

- **Separación datos/instancia:** `UnitData` (Resource) guarda lo estático; `Unit` (Area3D) guarda el estado dinámico en partida. Esto permite que, cuando lleguen los modelos 3D, no haya que tocar lógica de juego.
- **Sin depender de modelos 3D:** El placeholder es un `BoxMesh` generado por código o desde la escena. El color puede derivarse de `GameSettings.get_theme_colors()` según facción.
- **Picking robusto:** `_pick_unit_from_mouse` ya usa raycast contra el espacio 3D; ahora devuelve `Unit` si el collider pertenece a una unidad.
- **Una acción por activación:** Se respeta la estructura de Gundam Assemble (Advance + una acción primaria + 1 carta), aunque en esta fase solo se implemente movimiento.

## 6. Errores encontrados y corregidos (sesión actual)

| Error | Causa | Corrección |
|-------|-------|------------|
| `Identifier "GD" not declared in the current scope` | En Godot 4.x GDScript no existe la clase `GD`; `load()` es una función global directa. | Reemplazado `GD.load(...)` por `load(...)`. |
| `Cannot infer the type of "unit_scene" / "unit_instance"` | Tipado estático con `:=` sin tipo explícito en `load()`/`instantiate()`. | Declarado `var unit_scene: PackedScene = load(...)` y `var unit_instance: Node3D = unit_scene.instantiate()`. |
| `Cannot get class 'Unit'. Node Unit of type Unit cannot be created.` | `unit.tscn` tenía `type="Unit"`, lo que requiere que `class_name Unit` esté en ClassDB antes de cargar la escena. | Cambiado `unit.tscn` a `type="Node3D"` + `script = ExtResource("1_unit")`. En `battle_scene.gd`, `_spawn_unit` ahora hace `var unit_instance: Unit = unit_scene.instantiate() as Unit`. |
| `Unit no detectada al hacer clic` (cubo azul no responde, info de unidad no cambia) | `Unit` heredaba de `Node3D`. Su `CollisionShape3D` hijo es invisible para `intersect_ray` (solo detecta `Area3D`/`Body3D`). Por eso `_pick_unit_from_mouse` siempre devolvía null al hacer clic sobre la unidad. | Cambiado `unit.gd` a `extends Area3D` y `unit.tscn` a `type="Area3D"`. Ahora el raycast detecta la unidad directamente al hacer clic sobre ella. |
| `Cápsula/esfera sobrante sobre el bloque` | `_ensure_placeholder_visuals` creaba una `SphereShape3D` para el collision, sobrante sobre el BoxMesh. | Reemplazada `SphereShape3D` por `BoxShape3D` con `size = placeholder_size`, acorde al bloque visual. |

Archivos corregidos: `TransformersAssemble/scripts/units/unit.gd`, `TransformersAssemble/scenes/units/unit.tscn`, `TransformersAssemble/scripts/battle/battle_scene.gd`, `BITACORA.md`.

## 7. Próximos pasos inmediatos (mañana / siguiente sesión)

1. Abrir el proyecto en Godot 4.7 y verificar que `battle_scene.tscn` tiene los nodos `%BoardManager`, `%HexGrid`, `%TacticalCamera`, `%SelectionMarker`, `%UI`, `%LeftPanel`, `%RightPanel`, `%BottomPanel`, `%TileInfoLabel`, `%UnitInfoLabel`, `%ControlsLabel`, `%StatusLabel`, `%BackButton`, `%ResetCameraButton`, `%ToggleCoordsButton`, `%ModeLabel`. Si falta alguno, agregarlo o ajustar los `@onready`.
2. Ejecutar la escena de batalla y comprobar:
   - Se instancian 2 unidades (Jugador 1 en H07, Jugador 2 en O08).
   - Se puede seleccionar cada unidad haciendo clic en ella o en su tile.
   - Se muestra el rango de movimiento (hexes verdes, coste ≤ 3).
   - Se puede mover la unidad activa a un hex verde con animación.
   - La ocupación de hexes se actualiza (`is_occupied`).
3. Corregir errores de ejecución si los hay.

## 8. Grupo B — ERRORS Y CORRECCIONES (2026-12-15)

Al abrir Godot 4.7 aparecieron estos errores de parse:

| Error | Causa raíz | Corrección aplicada |
|-------|------------|---------------------|
| `game_state.gd:28 - Variable "game_ended" has the same name as a previously declared signal` | `signal game_ended` y `var game_ended` tenían el mismo nombre. | Señal renombrada a `game_ended_signal`; variable renombrada a `_game_ended`. Todas las referencias internas actualizadas. |
| `battle_scene.gd:160 - Unexpected "?" in source. If you want a ternary operator, use "truthy_value if true_condition else falsy_value"` | Se usó ternario estilo C `cond ? a : b` en lugar de GDScript `a if cond else b`. | Corregido a `var base: HexTile = base_tile_p1 if p_unit.owner_player_id == 1 else base_tile_p2`. |
| `battle_scene.gd:80,81 - Expected end of statement after expression, found ":" instead` | Declaraciones `base_tile_p1 := ...` con `:=` ambiguas en ese contexto. | Cambiado a `var base_tile_p1: HexTile = ...` y `var base_tile_p2: HexTile = ...`. |
| `battle_scene.gd` - conexión de señal | `GameState.game_ended.connect(...)` referenciaba la señal antigua. | Cambiado a `GameState.game_ended_signal.connect(_on_game_ended)`. |
| `game_state.gd:2 - Class "GameState" hides an autoload singleton` | `class_name GameState` en el script choca con el autoload registrado como `GameState` en `project.godot`. | Eliminado `class_name GameState` del script. El autoload ya lo expone como singleton global `GameState`. |

## 8. Grupo B — ARQUITECTURA DIVIDIDA (2026-12-15)

El código se ha dividido en scripts pequeños, cada uno con una sola responsabilidad:

| Archivo | Responsabilidad |
|---------|-----------------|
| `scripts/autoload/turn_manager.gd` | Orden de activación por Timeline, limpieza de units freed, get_next_activating_unit |
| `scripts/battle/battle_input.gd` | Raycast, picking de unidad y tile, input del ratón |
| `scripts/battle/movement_system.gd` | Pathfinding BFS, animación de movimiento, get_reachable_tiles |
| `scripts/battle/battle_ui.gd` | Actualización de paneles: info unidad, info tile, modo, estado |
| `scripts/battle/battle_scene.gd` | Orquestador ligero: conecta todo, no contiene lógica compleja |
| `scripts/autoload/game_state.gd` | Estado global (phase, timeline, VP), registro de unidades, señales |

**Archivos modificados:**
- `project.godot`: añadido `TurnManager` como autoload.

**Próximo paso:** Probar en Godot 4.7 que:
1. Se ven ambos bloques (Autobot y Decepticon) en zona de reserva separados.
2. Hacer clic en Autobot (Jugador 1) lo despliega en A01 y muestra hexes verdes.
3. Mover a hex verde avanza Timeline y pasa al Jugador 2.
4. Reset Camera funciona.
5. Volver al menú y entrar de nuevo no crashea.

## 8. Grupo B — CORRECCIONES PENDIENTE DE PRUEBA EN GODOT 4.7 (2026-12-15)

### Nueva corrección aplicada localmente (SIN pushear aún)

| Problema | Causa raíz | Corrección aplicada |
|----------|------------|---------------------|
| **Solo se veía el bloque Decepticon** | Ambas unidades de reserva se colocaban en `Vector3(-25.0, 5.0, 0.0)` (misma posición). El Decepticon se crea después y queda "encima" del Autobot. El raycast del ratón solo detectaba al de arriba. | `unit.gd._update_visual()`: si está en reserva (`current_tile == null`), posición distinta por jugador: P1 en `(-25, 5, -10)`, P2 en `(-25, 5, 10)`. Ahora se ven ambos bloques separados en la zona de reserva. |
| **Reset Camera no funcionaba** | `_on_reset_camera_pressed` solo actuaba si había `active_unit` con `current_tile`. Al inicio las unidades están en reserva, sin tile, así que el botón no hacía nada. | `battle_scene.gd._on_reset_camera_pressed()`: ahora siempre ejecuta `focus_on` y `set_zoom`. Si hay unidad activa desplegada, enfoca su tile. Si no, centra en `Vector3.ZERO` (centro del tablero). |

## 8. Grupo B completado (implementación de código) — Sistema de Timeline y Activaciones (2026-12-15)

Correcciones aplicadas localmente (SIN pushear aún, pendiente de tu aprobación):

### Problema raíz identificado
Cuando funcionaba (Grupo A), las unidades se creaban DESPLEGADAS en H07 y O08 (visibles en el tablero). En el Grupo B, las unidades se crean en RESERVA (`current_tile = null`), por lo que `unit.gd._update_visual()` no ajustaba `position.y` y ambas unidades se quedaban en `Vector3.ZERO` (0,0,0), apiladas y fuera del tablero. El usuario no las veía, no podía hacer clic, por lo que "no se podían seleccionar".

| Problema | Causa | Corrección aplicada |
|----------|-------|---------------------|
| `Identifier "_on_tile_hovered" not declared` | Señal sin función destino | Agregada `func _on_tile_hovered(tile: HexTile) -> void:` |
| `UNUSED_VARIABLE` / `SHADOWED_VARIABLE` líneas 80-81 | `var base_tile_p1/p2` redeclarados como locales | Quitado `var`, ahora asignan a miembros de clase |
| `Class "GameState" hides an autoload singleton` | `class_name` duplicaba el autoload | Eliminado `class_name GameState` |
| `Variable "game_ended" same name as signal` | Conflicto señal/variable | Señal → `game_ended_signal`, var → `_game_ended` |
| `Unexpected "?"` (ternario C-style) | `cond ? a : b` no es GDScript | Cambiado a `a if cond else b` |
| `Cannot get class 'Unit'` | `type="Unit"` en tscn sin ClassDB | `type="Area3D"` + `script = ExtResource` |
| `Identifier "GD" not declared` | `GD.load` no existe en Godot 4.x | `load()` directo |
| **Unidades en reserva invisibles (0,0,0)** | `_update_visual` solo ajusta `position.y` si hay `current_tile`; sin tile, se quedan en Vector3.ZERO | `unit.gd._update_visual()`: si no hay `current_tile`, posicionar en `Vector3(-25.0, 5.0, 0.0)` (área de reserva visible fuera del tablero) |
| **No se puede re-seleccionar unidad activa desplegada** | Línea 164 retornaba temprano si `active_unit == p_unit and is_deployed` | Ahora permite re-seleccionar para volver a mostrar rango de movimiento |

## 8. Grupo B completado (implementación de código) — Sistema de Timeline y Activaciones (2026-12-15)

Correcciones aplicadas localmente (SIN pushear aún, pendiente de tu aprobación):

| Problema | Causa | Corrección aplicada |
|----------|-------|---------------------|
| `Identifier "_on_tile_hovered" not declared` | La señal `hex_grid.tile_hovered.connect(_on_tile_hovered)` referenciaba una función que no existía en `battle_scene.gd`. | Agregada `func _on_tile_hovered(tile: HexTile) -> void:` que llama a `_show_tile_info(tile, true)` y respeta `is_moving`. |
| `UNUSED_VARIABLE` / `SHADOWED_VARIABLE` en líneas 80-81 | `base_tile_p1` y `base_tile_p2` se redeclaraban con `var` dentro de `_initialize_board_state`, shadowing a los miembros de clase declarados en líneas 31-32. | Quitado `var` en esas líneas; ahora solo asignan a los miembros de clase existentes. |

## 8. Grupo B completado (implementación de código) — Sistema de Timeline y Activaciones (2026-12-15)

**Objetivo:** Implementar el sistema de Timeline de Gundam Assemble (2 Phases × 10 espacios, orden de activación por pista, despliegue desde Base, costes de TL). Sustituir la selección libre de unidades por activación regulada por GameState.

**Archivos creados:**
| Archivo | Tipo | Rol |
|---------|------|-----|
| `TransformersAssemble/scripts/autoload/game_state.gd` | Autoload (sin `class_name`, registrado en `project.godot`) | Estado global de partida: phase (1-2), current_timeline_space (1-10), current_player_id, last_player_to_act, VP, lista de unidades, log, señales. Métodos: register_unit, get_units_on_space, get_next_activating_unit, advance_timeline_space, pay_timeline_cost, start_activation, end_activation, add_vp. |

**Archivos modificados:**
| Archivo | Cambio principal |
|---------|------------------|
| `TransformersAssemble/project.godot` | Añadido `GameState="*res://scripts/autoload/game_state.gd"` al [autoload]. |
| `TransformersAssemble/scripts/battle/battle_scene.gd` | Unidades se crean en RESERVA (is_deployed=false), se registran en GameState, no se colocan en tablero hasta activar. `_select_unit` llama a `GameState.start_activation()`. `_on_game_state_unit_activated` despliega automáticamente en base si no está desplegada. `_finish_move` llama a `GameState.end_activation()` que avanza 1 espacio de Timeline y busca siguiente unidad. UI muestra turno actual y Timeline. |

**Decisiones de diseño tomadas:**
1. **Unidades empiezan en reserva:** Según reglas de Gundam Assemble, las unidades comienzan en reserva y se despliegan en su primera activación desde Base o Carrier.
2. **Despliegue automático en base:** Al activar una unidad no desplegada, se coloca automáticamente en su base (A01 para P1, O14 para P2 como placeholder) antes de permitir movimiento.
3. **Advance no cuesta TL (prototipo):** Terminar activación avanza 1 espacio de Timeline por defecto. Esto es una simplificación para el prototipo; en reglas reales, Advance es gratis y solo acciones principales (Attack/Dash/Energize/Rescue) cuestan TL.
4. **Orden de alternancia:** En el mismo espacio de Timeline, los jugadores alternan; el que actuó más recientemente (`last_player_to_act`) va último.

**Próximo paso:** Probar en Godot 4.7 y luego continuar con Grupo C (Combate: dados, críticos, daño, escudos, línea de visión) o Grupo D (Cartas de Táctica).

---
