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
| `Expected end of statement after variable declaration, found ":" instead` (combat_system.gd líneas 42-85) | Parser de Godot falla con anotaciones `: Tipo` en declaraciones `var` a pesar de usar Godot 4.7 | Quitado `: int`/`: bool` de las `var` en `combat_system.gd`, manteniendo `:=` (type inference). **Posible causa:** caché corrupto en `.godot/` o editor Godot mezclado. Ver sección 11.1. |
| `The variable type is being inferred from a Variant value, so it will be typed as Variant` (combat_system.gd líneas 83-85) | `var dq := abs(...)` → `abs()` tiene sobrecargas ambigüas, el motor infiere `Variant`; Warning tratado como error | Eliminado `abs()` de `hex_distance`. Ahora se calcula la diferencia como `int` y se aplica negación condicional (`if x < 0: x = -x`) para obtener valor absoluto sin ambigüedad de tipo. |
| Combate no se ejecuta (ningún ataque posible) | `combat_system.resolve_attack()` nunca se llamaba desde `battle_scene.gd`; el sistema existía pero no estaba integrado al flujo de juego | Agregada lógica de ataque en `_on_tile_selected` (clic en unidad enemiga en rango ataca) y resaltado de tiles de ataque en `_show_movement_range` (estado `TileState.ATTACK`). Constante `attack_range = 1`. |
| `The variable type is being inferred from a Variant value, so it will be typed as Variant` (combat_system.gd líneas 83-85) | `var dq := abs(...)` sin tipo explícito → el motor infiere `Variant` desde `abs()`; Warning tratado como error | Restaurado `: int` en `dq`, `dr`, `ds` y envolviendo coordenadas en `int()` para asegurar que `abs()` reciba enteros. Ver sección 11.1. |

## 7. Notas de diseño (principios senior aplicados)

1. **Separación datos/instancia:** `UnitData` (Resource) guarda lo estático; `Unit` (Area3D) guarda el estado dinámico.
2. **Sin depender de modelos 3D:** Placeholder BoxMesh generado por código; fácil cambiar cuando lleguen modelos reales.
3. **Scripts separados por responsabilidad:** `combat_system.gd` es independiente; si falla, no rompe movimiento ni UI.
4. **Tipado estático:** Todas las variables en GDScript tienen tipo explícito para evitar errores de parse en Godot 4.7.
5. **Picking robusto:** Raycast 3D con `Area3D` para detectar unidades al hacer clic.

## 8. Próximos pasos recomendados

1. **Probar en Godot 4.7:** Abrir `battle_scene.tscn`, ejecutar, verificar que no hay errores de consola.
2. **Verificar combate:** Seleccionar unidad, hacer clic en enemiga dentro de rango, confirmar que se ejecuta ataque con dados y daño. **(Integrado — ver nota abajo)**
3. **Grupo D:** Cartas de Táctica (mazo de 9, 15 cartas existentes, Signature Tags).
4. **Grupo E:** Objetivos, Garrisons, puntuación VP, escenario Sleeping Leviathan.
5. **Grupo F:** HUD de batalla, panel de cartas, setup de escuadra.
6. **Grupo H:** Pruebas unitarias, validación contra Q&A, documentación técnica.

### Estado del Grupo C — Sistema de Combate (Integrado)
- `combat_system.gd`: Funcional (9 pasos, dados d10, daño, escudos, críticos, LoS).
- `battle_scene.gd`: Ahora integra el ataque. Al seleccionar una unidad activa, los tiles con unidades enemigas en rango (distancia ≤ 1) se resaltan en rojo (`TileState.ATTACK`). Hacer clic en una unidad enemiga en rango ejecuta `combat_system.resolve_attack()`.
- **Fix de cambio de turno:** `_unhandled_input` ahora llama `GameState.end_activation(active_unit)` después de `resolve_attack()`, para que el turno pase al siguiente jugador según Timeline. Antes el atacante podía atacar varias veces seguidas.
- **Unidades muertas desaparecen:** `_on_unit_defeated_from_combat` llama `unit.queue_free()` para eliminar el nodo del tablero al morir.
- Fuera de rango: se muestra mensaje "Fuera de rango de ataque".
- Unidad aliada clickeada: se selecciona normalmente.

## 9. Estado de ramas de git

| Rama | Commit | Contenido |
|------|--------|-----------|
| `main` | `06f9f2a` | Versión segura (inicio del día: "Menu y mapa jugable") |
| `casa` | `06f9f2a` | Versión segura (inicio del día) |
| `clase` | `5fbc76e` | Todo el trabajo de hoy (A, B, C + ErrorLogger) |

## 10. Regla de Turno Prototipo (Gundam Assemble)

**Objetivo:** Cada activación permite una acción principal después de un movimiento opcional, con consumo de Timeline costado según la acción.

### Estructura por activación:
1. **Advance opcional:** La unidad activa puede moverse hasta 3 hexágonos (coste TL 0 por defecto). No es obligatorio; si no se mueve, sigue la activación con las mismas condiciones.
2. **Acción principal (obligatoria o pass):** Elegir una sola de las siguientes:
   - **Attack:** Atacar a una unidad enemiga dentro del rango del arma. Paga el coste TL del arma (hoy `DEFAULT_TL_COST = 2`). Después de resolver el ataque, la activación termina inmediatamente.
   - **Pass / End Activation:** El jugador pulsa `Enter` o elige "End Turn". No se paga TL adicional; la Timeline avanza +1 espacio como mínimo (`end_activation()` prototipo).
3. **Secuencia de Timeline:**
   - Al iniciar activación: `start_activation()` guarda `tl_start` en meta de la unidad.
   - Si se realiza **Attack**: `combat_system.resolve_attack()` llama `GameState.pay_timeline_cost(attacker, DEFAULT_TL_COST)` (hoy 2 TL). Al terminar, `end_activation()` comprueba que `start_tl != timeline_position`, por lo que **no suma +1 extra** (el coste ya se consumió).
   - Si se realiza **Pass** (Enter): No se pagó TL durante la activación. `end_activation()` comprueba `start_tl == timeline_position`, y **avanza +1 espacio** en Timeline como pase mínimo.
   - En ambos casos, se emite `activation_ended` y el turno pasa a la siguiente unidad viva (`get_next_activating_unit()`).
4. **Máx. 1 ataque por activación:** Por ahora no se permiten ataques múltiples seguidos; el flujo es: mover → atacar (1 vez) → termina activación.
5. **Regla "no divisible":** El movimiento no tiene coste TL y no está "dividido" en pasos que consuman TL; es un bloque opcional antes de la acción principal.

### Archivos involucrados:
- `scripts/autoload/game_state.gd`: `end_activation()` con lógica de meta `tl_start`; `pay_timeline_cost()`; `start_activation()`.
- `scripts/battle/battle_scene.gd`: Flujo de movimiento → atacar/pasar (Enter); llamadas a `GameState.end_activation()` y `GameState.start_activation()`.
- `scripts/battle/combat_system.gd`: `resolve_attack()` llama `GameState.pay_timeline_cost(attacker, DEFAULT_TL_COST)`.
- `scripts/units/unit.gd`: Campo `has_moved` para rastrear movimiento dentro de la activación.
- `BITACORA.md`: Esta sección.

### Hecho cuando:
- La regla está escrita en BITACORA.md y el flujo de código la respeta.
- Al mover una unidad y elegir atacar, se paga 2 TL y la activación termina; el siguiente jugador se activa conforme a Timeline.
- Al mover y pulsar `Enter`, la activación termina y la Timeline avanza +1 (pase).
- No hay ataques múltiples seguidos sin que cambie de turno.

## 10. Cómo usar ErrorLogger

Desde cualquier script GDScript:
```gdscript
ErrorLogger.log("mensaje de depuración")
ErrorLogger.log_error("algo salió mal")
```
Los archivos se guardan en `user://logs/debug_YYYY-MM-DD_HH-MM-SS.log`.

## 11. ⚠️ Nota crítica: versión del motor Godot (IMPORTANTE)

**El proyecto usa Godot 4.7 (GDScript). Esto es de mucha importancia y no debe cambiarse sin consenso.**

- `project.godot` declara `config_version=5` y `config/features=PackedStringArray("4.7", "Forward Plus")`.
- Toda la sintaxis de GDScript debe ser compatible con Godot 4.7 (tipado estático `var x: Tipo := valor`, `class_name`, autoloads, señales con tipos, etc.).
- Los errores de parseo del tipo `Expected end of statement after variable declaration, found ":" instead` indican que el script se está interpretando con el parser de Godot 3.x o que hay caché corrupto en `.godot/`. **No quitar las anotaciones de tipo** para "arreglarlo": en Godot 4.7 son válidas y son el estándar del proyecto (ver Sección 7, punto 4: Tipado estático).
- Si aparecen errores de este tipo, verificar:
  1. Que el editor Godot es realmente 4.7 (no 3.x).
  2. Limpiar `.godot/` (especialmente `global_script_class_cache.cfg` y `editor/filesystem_cache*`) y reimportar.
  3. Que `project.godot` no esté sobrescrito por una versión anterior.

### 11.1. Incidente: parser falla con `:` en `combat_system.gd` (Godot 4.7)

**Fecha:** 2026-12-15
**Síntoma:** `Expected end of statement after variable declaration, found ":" instead` en `combat_system.gd` líneas 42, 43, 44, 46, 58, 63, 64, 65, 83, 84, 85. Como consecuencia, `Could not parse global class "CombatSystem"` y `Could not resolve class "CombatSystem"` en `battle_scene.gd` (líneas 39 y 65).
**Causa raíz:** El parser del editor **no reconoce la anotación de tipo `: Tipo` en declaraciones `var` con `:=`**, aunque `project.godot` declare Godot 4.7. Se probó limpiando el caché (`.godot/global_script_class_cache.cfg` y `.godot/editor/filesystem_cache*`) y el error persiste. **Este es un comportamiento atípico para Godot 4.7; el entorno de desarrollo no está aceptando tipado estático en declaraciones de variable.**
**Corrección aplicada:** Quitado `: int` / `: bool` de **todas** las declaraciones `var` en `combat_system.gd`, manteniendo `:=` (type inference de Godot 4.x). Posteriormente se eliminó `abs()` de `hex_distance` (líneas 83-85) porque sus sobrecambas hacen que el motor infiera `Variant` (warning tratado como error). En su lugar se calcula la diferencia entera y se aplica negación condicional (`if x < 0: x = -x`) para obtener valor absoluto sin ambigüedad de tipo.
**Estado:** El archivo ahora usa type inference sin anotaciones explícitas. Esto elimina el error de parseo y permite que `CombatSystem` se registre como clase global.
**Nota:** Si en el futuro se restaura el tipado estático (`: int`, `: bool`) y el entorno lo acepta, se puede volver a añadir. Mientras tanto, `var x := valor` es el estándar funcional para este entorno.

---

## 12. Sesión de desarrollo 2026-12-15 - Bloque 2 (Refactor incremental) y Paso 1 (Regla de turno)

### Estado de la rama `fix/battle-integration` al finalizar la sesión

Commits realizados en esta sesión:
- `5002f45` Extract battle movement controller and add variable declaration
- `b3f7ce9` Fix Godot 4.7 parse error: add explicit types to dist/dir/look_target
- `fc06845` Extract battle tile/unit/turn UI updates into controller
- `d9d670f` Extract battle input picking and fix camera reset
- `b09ccef` Refactor battle UI setup into controller helper
- `1271b75` Ignore Godot editor cache and untrack .godot
- `98f17d4` Fix: add 'var' before tile_list declaration
- `40a94c7` Fix type inference: add explicit String type to start_key and goal_key
- `efc8b88` Fix: remove explicit return type Array[HexTile] from build_simple_path
- `d50bf61` Fix: add explicit Array[HexTile] type to path variable
- `1a37249` Rewrite battle_movement_controller cleanly; remove corrupt .uid
- `34407ea` Fix: remove Array[HexTile] type from path variable in show_movement_range
- `c597d54` Fix movement: use current_state not base_state; stop destroying base_state in show_movement_range
- `4d31bf2` Fix movement hover: don't clear all highlights, respect MOVEMENT state
- `ef79e2a` Fix highlight_tiles type: declare attack_tiles as Array[HexTile]

### Archivos modificados en la sesión
- `TransformersAssemble/scripts/battle/battle_movement_controller.gd` (extraído de battle_scene.gd)
- `TransformersAssemble/scripts/battle/battle_input_controller.gd` (extraído de battle_scene.gd)
- `TransformersAssemble/scripts/battle/battle_ui_controller.gd` (extraído de battle_scene.gd)
- `TransformersAssemble/scripts/battle/battle_scene.gd` (orquestador, delega a los 3 controllers)
- `TransformersAssemble/scripts/board/hex_tile.gd` (colisión desactivada para picking)
- `TransformersAssemble/scripts/battle/combat_system.gd` (weapon_range fix)
- `TransformersAssemble/scripts/units/unit.gd` (has_moved field)
- `TransformersAssemble/scripts/autoload/game_state.gd` (reset_for_new_battle, tl_start meta)
- `BITACORA.md` (Sección 10 regla de turno, Sección 12 esta sesión)

### Problemas detectados en validacion Godot 4.7.2 - RESUELTOS Y VALIDADOS

**Fallo 1 (el importante): movimiento no funcionaba.**
- Sintoma: clic en casilla verde no movia la unidad; las verdes "desaparecian" al pasar el raton.
- **Causa raiz:** en `_unhandled_input` se llamaba `hex_grid.select_tile(clicked_tile)` ANTES de `_on_tile_selected()`. `select_tile()` hace `set_selected(true)` que sobrescribe `current_state` a `SELECTED`, por lo que la comprobacion `tile.current_state == MOVEMENT` fallaba **siempre**. Los estados visuales (`current_state`) son fragiles: HOVER/SELECTED los sobrescriben.
- **Solucion (commit `1ea7bd6`) - separar estado logico de estado visual:**
  - `battle_movement_controller.gd`: registro logico `movement_range_tiles` (Dictionary `tile_id -> HexTile`) + `is_movement_tile()` + `clear_movement_range()`.
  - `battle_scene.gd` `_on_tile_selected`: comprueba `movement_controller.is_movement_tile(tile)` (inmune a `select_tile`/hover).
  - `_deselect_unit` limpia el registro logico (sin clicks fantasma).
  - Limpieza quirurgica del rango (no `clear_highlights()` global): fin del parpadeo de verdes.
  - `game_state.end_activation()`: `add_log()` antes del `emit()` para que el log salga en orden correcto.

**Fallo 2: incoherencia de tipos en la cadena de movimiento.**
- Sintoma: `Trying to return a value of type "Array" from a function whose return type is "Array[HexTile]"`.
- **Causa raiz:** `build_simple_path()` construia `var path = []` (Array generico) mientras los consumidores declaraban `Array[HexTile]`. Habia 4 fronteras tipado/generico en la cadena (build_simple_path -> _build_simple_path -> _start_move -> move_path).
- **Solucion (commit `8c8dd52`) - cadena tipada de extremo a extremo:** `build_simple_path() -> Array[HexTile]`, `queue/path: Array[HexTile]`, `move_path: Array[HexTile]`. Convencion documentada: *tipar en el origen cuando el valor se construye localmente con elementos concretos; `:=` solo para inferencia simple*.

**Validacion final (log de Godot 4.7.2 del usuario) - TODO OK:**
- Escena carga sin errores de parse; 203 tiles; 2 unidades registradas.
- Auto-start: se activa la unidad correcta segun Timeline.
- Pass (Enter): Timeline avanza +1 (`Activacion terminada: ... Timeline ahora 2`).
- Alternancia P1/P2 correcta en cada turno.
- Ataque: `avanza 2 en Timeline` (paga TL del arma) y termina activacion.
- Movimiento funcional y hover de verdes estable.

### Estado del plan de accion
- Pasos 0, 1, 2, 3, 4, 6, 7: **COMPLETADOS Y VALIDADOS**.
- Paso 5: 5.1 (UI), 5.2 (input), 5.3 (movimiento), **5.4 (turno/reglas -> `battle_turn_controller.gd`) COMPLETADO Y VALIDADO** (commit `2183406`, validado en Godot 4.7.2). Bloque 5 cerrado: `battle_scene.gd` bajo de 538 a 456 lineas y delega en 4 controllers (`ui`, `input`, `movement`, `turn`).
- Paso 8.A: **Dash (2 TL, 2 hex) COMPLETADO Y VALIDADO** en Godot 4.7.2 (commit 2fcdb58, docs 64d337).
- Paso 8.D: **HUD de Timeline + acciones + log de combate COMPLETADO** (commit 4cca68a, pendiente de validar en Godot 4.7.2).
- Paso 8.B-E: pendiente. NOTA: B (armas reales) requiere las tarjetas de personaje de la build 1.0: 6 personajes (3 Autobots + 3 Decepticons). Quedan: B (armas reales, tras tarjetas), C (LoS/terreno), E (escuadras/objetivos).

### Commits finales de la sesion
- `1ea7bd6` Fix raiz movimiento: registro logico de tiles (separado del estado visual)
- `8c8dd52` Coherencia de tipos: cadena Array[HexTile] de extremo a extremo
- `c6cf6f8` Docs: pasos 4 y 7 validados
- `2183406` Refactor 5.4: `battle_turn_controller.gd` extraido (validado)
- `2fcdb58` Paso 8.A: **Dash como accion principal** (2 TL, 2 hex)

## 13. Paso 8.A - Dash como accion principal (Gundam Assemble)

**Regla implementada:** Dash = accion principal que cuesta 2 TL y mueve la unidad hasta 2 hexagones. Cuenta como la accion principal de la activacion (no se puede atacar despues). Max. 1 Dash por activacion (flag `has_dashed`). Se puede combinar con el Advance opcional (mover hasta 3 antes del Dash).

**Flujo:**
1. Jugador pulsa `Espacio` o el boton "Dash (2 TL)" → `turn_controller.start_dash_mode()`: rango 2 se pinta naranja (`TileState.DASH`), `dash_pending = true`.
2. Clic en hex naranja → `turn_controller.try_dash(tile)`: paga 2 TL (`GameState.pay_timeline_cost`), marca `has_dashed`, reusa la animacion de `movement_controller` y marca `pending_action_end`.
3. Al completar el movimiento, `battle_scene._finish_move()` llama `GameState.end_activation()`: como el TL ya se pago, `end_activation()` **no suma +1 extra** (consistente con la regla de ataque).
4. `Esc` cancela el modo Dash y vuelve al rango de Advance (verde).

**Archivos tocados:**
- `scripts/board/hex_tile.gd`: `TileState.DASH` (naranja) + color/outline.
- `scripts/battle/battle_movement_controller.gd`: `movement_dash_tiles` (registro logico), `show_dash_range()` (rango 2), `is_dash_tile()`, `clear_dash_range()`, `clear_all_ranges()`, `_show_range()` generalizado.
- `scripts/battle/battle_turn_controller.gd`: `dash_pending`, `has_dashed`, `DASH_TL_COST = 2`, `start_dash_mode()`, `cancel_dash_mode()`, `try_dash()`, reset por activacion.
- `scripts/battle/battle_scene.gd`: `pending_action_end`, teclas `Space`/`Esc`, clic en modo Dash, fin de activacion post-Dash, boton Dash.
- `scenes/battle/battle_scene.tscn`: `DashButton` en el TopBar.
- `scripts/battle/battle_ui_controller.gd`: controles actualizados.
- `scripts/battle/battle_input_controller.gd`: hover ignora tiles DASH (como MOVEMENT).

**Hecho cuando:** validado en Godot 4.7.2 (mover/atacar/Dash/pasar con costes TL correctos y alternancia de turno).
