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

## Entrada 007 - 2026-12-16 | Cierre de sesion: refactor completo + armas reales (rama fix/battle-integration)

**Rama:** ix/battle-integration (subida a origin; GitHub ofrece PR a main)

**Commits de la sesion (resumen):**
| Commit | Hito |
|--------|------|
| 09ccef | 5.1 UI -> battle_ui_controller.gd |
| c06845 | UI tile/unidad/turno -> controller |
| d9d670f | 5.2 input/picking -> battle_input_controller.gd + fix camara |
| 5002f45 | 5.3 movimiento -> battle_movement_controller.gd |
| 2183406 | 5.4 turno/reglas -> battle_turn_controller.gd (Bloque 5 CERRADO) |
| 1ea7bd6 | Fix raiz movimiento: registro logico separado del estado visual |
| 8c8dd52 | Coherencia de tipos: cadena Array[HexTile] extremo a extremo |
| 2fcdb58 | Paso 8.A: Dash (2 TL, 2 hex) + DashButton |
| 4cca68a | Paso 8.D: HUD Timeline (10 espacios + fichas) + acciones + log |
| 116458 | Paso 8.B: armas reales + 6 cartas .tres + spawn 1v1 |
| 1b74953 | Fix `:` del setter de hex_size (ver correccion a Entrada 001) |
| 4d8d26e / ebd6479 | Debug UI armas + fix parser (rng) |

**Estado del juego (validado en Godot 4.7.2):**
- Menu, facciones, tablero 203 hexes, camara tactica: OK
- Activacion por Timeline, alternancia P1<->P2: OK
- Movimiento (Advance, 1 vez/activacion, verde), Dash (naranja, 2 TL), Ataque, Pass (Enter, +1 TL): OK
- HUD: Timeline con fichas por faccion, acciones disponibles, log de combate: OK
- Spawn 1v1: Optimus Prime (A01) vs Megatron (O14) con stats reales de carta

**Arquitectura final de batalla:**
attle_scene.gd (orquestador) delega en attle_ui_controller.gd, attle_input_controller.gd, attle_movement_controller.gd, attle_turn_controller.gd. Combate en combat_system.gd; cartas en unit_data.gd + weapon_data.gd + esources/units/*.tres.

**PENDIENTE para la proxima sesion:**
1. Diagnostico de armas en combate (prints `[Equip]`/`[Combat]` temporales en el codigo): el arma se ve solo en Optimus y los ataques pagan 2 TL (DEFAULT) en lugar del TL del arma. Resolver y quitar prints.
2. Escalar spawn a 3v3 (las 6 cartas ya existen: bumblebee, grimlock, starscream, soundwave listas).
3. Habilidades (COMMAND/RESPONSE/ONGOING/CRITICAL): guardadas como texto (`critical_text`/`abilities`), sin logica: requieren estados (Slow/Disarm/Fracture), Energy y Objetivos.
4. Terreno en movimiento/combate: datos listos en `terrain_types.gd` (agua/debris accuracy -1, minovsky -2) sin consumir; objetivo I08 marcado en demo.

---

**Correccion a Entrada 001:** el fix alli documentado (quitar el `:` final de `hex_size`) quedo MAL: esa declaracion tenia un bloque `set(value):` y en GDScript el `:` final es lo que habilita el setter. Sin el, el parser fallaba con `Unexpected Indent` y rompia todo lo que usa HexGrid (efecto cascada). Corregido en commit `1b74953` restaurando el `:`. REGLA: no quitar `:` final de `@export` si la linea siguiente es un bloque `set` indentado.

---

## Entrada 008 - 2026-12-16 | Cierre de bugs de combate y turno (equipo clase)

**Contexto:** Cierre de los pendientes de la Entrada 007 sobre armas en combate y flujo de turno. Trabajo hecho sobre `fix/battle-integration` (equipo de casa apagado; incluye sus fixes recientes `938e0c0` stabilize-turn-flow y `1ea7bd6` movimiento).

**Bugs corregidos:**

1. **`is_alive()` inexistente (congelaba el turno):** `battle_turn_controller.gd:110` (ruta de fallback de `on_activation_ended`) llamaba `u.is_alive()` pero `Unit` no lo definia. Cuando `get_next_activating_unit(exclude_unit=...)` devolvia null (tipico en 1v1), el fallback petaba y el turno no avanzaba: la segunda unidad jamas se activaba y por tanto nunca equipaba arma (sintoma "el arma solo se ve en Optimus").
   - **Fix:** anadido `func is_alive() -> bool: return hp > 0` en `unit.gd`.

2. **Ataque duplicado en 4 flujos:** la logica de ataque estaba copiada en `_unhandled_input` (clic en unidad), `_unhandled_input` (fallback tile ocupado) y `_on_tile_selected`. El de `_on_tile_selected` NO llamaba `GameState.end_activation()` -> el turno no cambiaba por esa ruta.
   - **Fix:** unificado en un unico punto `_try_attack(enemy) -> bool` en `battle_scene.gd` (valida enemigo/rango, resuelve con el arma equipada, termina activacion y registra en log). Los 3 flujos ahora delegan en el.

3. **Prints de diagnostico en produccion:** `[Equip]`/`[Combat]` en consola.
   - **Fix:** sustituidos por `ErrorLogger.log(...)` (autoload ya existente). Ahora el diagnostico de armas queda en `user://logs/debug_*.log` sin ensuciar la consola. Los prints restantes (`[HexGrid]`, `[GameState]`, `[BattleScene]`) son de arranque/estado, no de armas.

**Pendiente de validar en Godot 4.7.2:**
- Turno alternando P1 <-> P2 tras cada ataque/movimiento/Pass.
- Optimus paga TL 3 (Ion Blaster) y Megatron TL 4 (Fusion Cannon); el arma se muestra en ambos.
- Revisar `user://logs/` para confirmar `[Equip]`/`[Combat]` correctos por unidad.

**Sigue pendiente (Entrada 007):** spawn 3v3, habilidades (COMMAND/RESPONSE/CRITICAL) y terreno en combate.

---

## Entrada 009 - 2026-12-16 | Fix error runtime en ataque + tarjeta de unidad legible

**Error reportado (runtime, Godot 4.7):**
```
E _try_attack: Invalid access to property or key 'unit_data' on a base object of type 'Nil'.
  battle_scene.gd:109 @ _try_attack()  <- battle_scene.gd:274 @ _unhandled_input()
```

**Causa raiz:** en `_try_attack`, el log se ejecutaba DESPUES de `GameState.end_activation()`. Esa llamada emite `activation_ended` de forma sincrona -> `on_activation_ended` -> `_deselect_unit()` (pone `active_unit = null`) y arranca la siguiente activacion. Al volver a `_try_attack`, `active_unit` era Nil y el ternario `active_unit.unit_data...` petaba.

**Fix (`battle_scene.gd`):** capturar referencias ANTES de `resolve_attack` (`attacker_unit`, nombres, arma) y llamar `end_activation` con la referencia capturada (`attacker_unit`), no con `active_unit`. Log movido antes del fin de activacion.

**UX - tarjeta de unidad (peticion del usuario):** no se entendian siglas como "R7".
- `battle_ui_controller.gd` `update_unit_info`: ahora muestra la faccion y una tarjeta de armas completa: `1. Ion Blaster / Rango: 2 hex | Fuerza: 5 dados | Coste TL: 3`, con `*` marcando el arma equipada y "(sin confirmar)" para rangos no numericos.
- `battle_scene.gd` `_update_actions_hud_text`: `(Rango 2 / Fuerza 5 dados / Coste TL 3)` en vez de `(R2/F5/TL3)`.
- `weapon_data.gd` `get_summary()`: mismos nombres completos.

---

## Entrada 010 - 2026-12-16 | Spawn 3v3 con las 6 cartas de la build 1.0

**Archivo:** `TransformersAssemble/scripts/battle/battle_scene.gd` (`_initialize_board_state`)

**Cambio:** el spawn deja de ser 1v1 hardcodeado y pasa a escuadras data-driven:
```gdscript
var squad_p1 := [["res://resources/units/optimus_prime.tres", "A01"], ["...bumblebee.tres", "A02"], ["...grimlock.tres", "A03"]]
var squad_p2 := [["...megatron.tres", "O14"], ["...starscream.tres", "O13"], ["...soundwave.tres", "O12"]]
for entry in squad_p1: _spawn_unit(load(entry[0]).duplicate(), 1, hex_grid.get_tile(entry[1]))
for entry in squad_p2: _spawn_unit(load(entry[0]).duplicate(), 2, hex_grid.get_tile(entry[1]))
```
Anadir una unidad = nueva linea en el array. Despliegue: columna A (J1) vs columna O (J2), filas contiguas (el tablero tiene 14 filas en A y O).

**Escuadras (stats de carta):**
| Jugador | Unidad | HP | TL ini | VP | Armas |
|---------|--------|----|----|----|----|
| 1 | Optimus Prime (A01) | 16 | 2 | 9 | Ion Blaster R2/F5/TL3, Energon Axe R1/F7/TL3 |
| 1 | Bumblebee (A02) | 12 | 3 | 8 | Twin Stingers R3/F3/TL2, Energon Blaster R2/F5/TL3 |
| 1 | Grimlock (A03) | 18 | 2 | 9 | Energon Sword R1/F7/TL2, Tail Sweep R2/F6/TL3 |
| 2 | Megatron (O14) | 16 | 3 | 10 | Fusion Cannon R3/F8/TL4, Energon Flail R1/F7/TL3 |
| 2 | Starscream (O13) | 12 | 3 | 9 | Null Rays R3/F4/TL3, Cluster Missiles (SP, no seleccionable) |
| 2 | Soundwave (O12) | 14 | 1 | 9 | Sonic Cannon R2/F5/TL3, Concussion Blaster R1/F7/TL4 |

**Primera activacion:** Soundwave (unica unidad en TL 1). El HUD de Timeline es data-driven (fichas por `timeline_position`): espacio 1 = 1 ficha D, espacio 2 = 2 A, espacio 3 = 1 A + 2 D.

**Pendiente validar en Godot 4.7.2:** 6 unidades en tablero, HUD con las 6 fichas, alternancia P1<->P2, movimiento sin bloqueos entre unidades propias.

---

## Entrada 011 - 2026-12-16 | Resolucion 1920x1080 + accesibilidad de botones

**Archivo:** `TransformersAssemble/project.godot`

**Cambio:** viewport de 1280x720 -> **1920x1080** (horizontal, 16:9). Con `stretch/mode=canvas_items` + `aspect=expand`, la UI disenada con anchors se reescala 1.5x: la barra de botones superior (Back/Reset Camera/Tile IDs/Dash) pasa a ~180x54 px reales y el HUD deja de estar congestionado (720px -> 1080px de alto para TopBar + etiquetas + paneles laterales + Timeline + log de combate).

**Motivo:** con el spawn 3v3 el tablero se ve completo de ancho, pero a 720p los botones superiores quedaban inaccesibles/apretados. La UI es full-rect con MarginContainer (16px), asi que a 1080p queda holgada sin tocar anchors.

**Pendiente validar:** abrir en Godot 4.7.2 y comprobar que los 4 botones del TopBar son clicables y que ningun panel se sale de pantalla.

---

## Entrada 012 - 2026-12-16 | Terreno en combate: modificadores de accuracy

**Archivo:** `TransformersAssemble/scripts/battle/combat_system.gd`

**Estado previo:** el movimiento YA consumia terreno (`_movement_step_cost` usa `movement_cost`; `_can_enter_tile` bloquea impassable), pero los modificadores de accuracy de `terrain_types.gd` no se usaban en el combate: todas las tiradas impactaban en 4+.

**Implementado:**
- Nueva funcion `_terrain_accuracy_modifier(attacker_tile, target_tile, distance)` que lee de `TerrainTypes.DATA`:
  - **AGUA / DEBRIS**: -1 accuracy atacando desde el tile del atacante + -1 atacando a objetivo en ese tile (apilable entre atacante y objetivo: -1, -2).
  - **MINOVSKY**: -2 en ataques NO adyacentes (distancia > 1) si el atacante o el objetivo estan dentro; no apila.
- En `resolve_attack`, paso 5: el umbral de impacto pasa de fijo `4+` a `4 + accuracy_mod`. Critico (9/10) y fallo automatico (1) sin cambios.
- Log en `ErrorLogger`: `[Combat] Terreno: accuracy -1 -> impacto en 5+ (distancia N)` para validacion sin consola.

**Tabla de efectos (d10, impacto base 4+):**
| Situacion | Modificador | Impacta en |
|-----------|-------------|------------|
| Sin terreno | 0 | 4+ |
| Atacante en agua/debris | -1 | 5+ |
| Objetivo en agua/debris | -1 | 5+ |
| Ambos en agua/debris | -2 | 6+ |
| Ataque no adyacente con Minovsky (atacante u objetivo) | -2 | 6+ |

**Terreno de demo para probar:** agua G06/G07/H06/I06/I07, debris F08/F09/G09, Minovsky J06/J07/K06.

**Nota:** LoS sigue siendo placeholder (`has_line_of_sight` devuelve true); `blocks_los` de IMPASSABLE aun no se consume. Queda para cuando se implemente la linea de vision real.

---

## Entrada 013 - 2026-12-16 | Elevacion: visuals, +1 Accuracy desde altura y LoS real

**Reglas extractadas del manual** (`IdeaBase/GA_Official Core Rulebook_en_EXTRACTED.txt`):
- **Elevacion**: el nivel mas bajo del mapa es "ground level"; cada nivel superior se numera (height 1, 2...). Subir un nivel cuesta +1 movimiento por hex (YA implementado en `_movement_step_cost`).
- **Accuracy por elevacion**: atacar a un objetivo a MENOR elevacion da **+1 Accuracy**. Regla exacta: el modificador **suma/resta al VALOR de cada dado** (no al umbral): un 8 con +1 se convierte en 9 (critico).
- **Linea de vision**: se traza una linea imaginaria entre los centros de los hexes. Bloqueada si pasa por: (1) terreno a mayor elevacion que AMBOS; (2) enemigos distintos del objetivo a la misma elevacion que AMBOS (aliadas no bloquean); (3) con elevaciones distintas, por terreno o enemigo a la elevacion del que esta mas alto (se ve por encima de lo bajo).
- La elevacion NO afecta al alcance (range), solo a LoS y accuracy.

**Implementado:**
1. `hex_tile.gd` `set_terrain`: al cambiar el terreno se refresca la altura visual del hex (`set_elevation_level`). Antes la elevacion cambiaba en datos pero el hex no subia visualmente.
2. `battle_scene.gd` `_apply_demo_terrain`: colina de demo junto al objetivo — G08/H07/H08 a nivel 1 y **cima I08 a nivel 2** (el objetivo queda en lo alto de la loma).
3. `combat_system.gd`:
   - `setup(hex_grid)` para poder consultar tiles por axial.
   - `_terrain_accuracy_modifier`: +1 si el tile del atacante tiene mayor elevacion que el del objetivo.
   - Dados: `roll := randi_range(1,10) + accuracy_mod` (modelo exacto del manual; critico 9+, fallo 1-).
   - **LoS real**: `has_line_of_sight(attacker, target)` con las 3 reglas + `_line_tiles_between` (muestreo de la linea entre centros axiales). Reemplaza el placeholder que devolvia true siempre.
   - Nueva senal `combat_blocked(attacker, target, reason)`; ataques sin LoS o fuera de rango ya no emiten `combat_started` ni cuestan TL. BattleScene muestra el motivo en la barra de estado.

**Pendiente de validar en Godot 4.7.2:**
1. La colina se VE elevada (hexes fisicamente mas altos) y las unidades suben encima.
2. Subir a la colina cuesta movimiento extra (+1 por nivel).
3. Atacar desde I08 (nivel 2) a una unidad a nivel 0: +1 Accuracy (dados +1).
4. Atacar por encima de la loma a un objetivo al otro lado: bloqueado ("Sin linea de vision").
5. Entre dos unidades a nivel 0 con la loma en medio: tambien bloqueado (terreno mas alto que ambos).
6. Aliados NO bloquean la linea; enemigos a la misma elevacion, si.

---

## Entrada 014 - 2026-12-16 | Elevacion like separate 3D object (arquitectura corregida)

**Feedback del usuario:** la elevacion funcionaba pero estaba mal planteada: la implementacion anterior subia el NODO COMPLETO del hex (malla + colision + etiqueta). Ademas la colision elevada podria solaparse con la caja de la unidad y romper el picking.

**Arquitectura correcta implementada:**
- **La malla del hex se queda plana** en el suelo (donde siempre estuvo).
- **La elevacion es un OBJETO 3D SEPARADO** (`_elevation_block`, hijo del tile): por ahora un prisma hexagonal de color placeholder (CylinderMesh de 6 lados, misma orientacion flat-top que la malla; marron claro nivel 1, marron oscuro nivel 2+). Mas adelante se sustituye por la malla real del terreno (colinas, rocas, edificios) sin tocar la logica.
- **El seguimiento logico es por datos**: `elevation` (int) en el tile; la unidad se coloca con `HexTile.surface_position(tile)` (suelo + altura de la plataforma) y su tarjeta muestra `Tile: I08 (Elev. 2)`. El robot "lee" su hex por `current_tile`, nunca por posicion visual.
- Nuevo helper estatico `HexTile.surface_position(tile)` usado por: `unit.place_on_tile`, animacion de movimiento (`battle_movement_controller`), marcador de seleccion (`battle_scene`, `battle_turn_controller` x2) y etiqueta de ID del propio tile.
- Constante compartida `HexTile.ELEVATION_STEP_HEIGHT = 0.25` (altura visual por nivel).

**Cerrado el riesgo de picking:** la colision del tile sigue desactivada y el bloque de elevacion no tiene colision: los raycasts de unidad (Area3D) ya no pueden coincidir con geometria elevada. El picking de tiles sigue siendo plano (plano y=0 + conversion axial), asi que clicar un hex elevado funciona igual.

**Pendiente validar en Godot 4.7.2:** colina visible como prisma de color sobre la malla plana, unidades de pie ENCIMA del prisma (no hundidas), marcador de seleccion flotando a la altura correcta, IDs de tile legibles sobre la plataforma.

---

## Entrada 015 - 2026-12-16 | Reglas de movimiento y elevacion (Jumping + Engagement) + fix alineacion

**Fix alineacion:** el prisma CylinderMesh no coincidia en rotacion con la malla flat-top del grid. Ahora el bloque de elevacion se construye con `_create_flat_hex_mesh(hex_size * 0.92, height)`: LA MISMA geometria y angulos que la malla del hex, asi coincidence garantizada.

**Reglas extractadas del manual e implementadas:**

1. **Jumping** (seccion Elevation del manual):
   > "Units on elevated terrain jump while moving. When a unit begins a move action while on elevated terrain, their current elevation is considered their starting elevation... allows units to move across gaps in terrain or over enemies at lower elevations. When jumping, a unit may ignore enemies at lower elevations and only spends additional movement if moving to a higher elevation than their starting elevation. Units cannot jump while at ground level."
   - `battle_movement_controller.build_simple_path(start, goal, max_cost, jumping)`: al saltar, los tiles ocupados por enemigos a MENOR elevacion se pueden atravesar (no acabar en ellos) y el coste extra (+1/nivel) se aplica solo al SUBIR por encima de la elevacion de INICIO.
   - `_show_range` activa `jumping` cuando `origin.elevation > 0`.
   - HUD de acciones muestra "Jump (saltar)" cuando la unidad esta en altura.
   - Pendiente: "gaps in terrain" (huecos) no existe como tipo de tile en el prototipo; impassible sigue bloqueando. Aliadossiguen bloqueando (la regla menciona solo enemigos).

2. **Engagement** (seccion Engaged del manual):
   > "While a unit is adjacent to an enemy unit or Garrison at the same elevation, it is considered Engaged. Engaged units must target at least one of the enemies they are Engaged with when making any attack."
   - `unit.gd`: `get_engaged_enemies()` (adyacentes + misma elevacion + enemigos), `is_engaged()`, `is_engaged_with(target)`, helper `_hex_distance_to`.
   - `battle_scene._try_attack`: si la unidad atacante esta Engaged y el objetivo NO es uno de sus enemigos Engaged, el ataque se bloquea con mensaje ("debe atacar a X"). Sin ataque, sin coste.
   - Tarjeta de unidad: linea naranja "ENGAGED (debe atacar en melee)".

**Reglas de elevacion ya cubiertas** (entradas 012/013): +1 movimiento por nivel al subir, +1 Accuracy desde mayor elevacion, LoS con las 3 reglas de elevacion, elevacion no afecta al alcance.

**Pendiente del manual para mas adelante:** colision/knockback ("2 collision damage" al ser empujado a terreno elevado) requiere reglas de desplazamiento; efectos que ignoran Engagement.

---

## Entrada 016 - 2026-12-16 | Fix del Timeline: barrido secuencial (regla GA)

**Sintoma reportado por el usuario:** "los personajes en la TL no funcionan del todo bien".

**Causa raiz (auditoria de game_state.gd):** el puntero global `current_timeline_space` era ARRastrado por la unidad actuante: `pay_timeline_cost`, `start_activation` y `end_activation` lo reasignaban a la posicion (¡nueva!) de la unidad. Al buscar la siguiente activacion se empezaba a buscar desde esa posicion, saltandose espacios intermedios: una unidad podia activarse dos veces antes de que otras lo hicieran una, y el numero amarillo del HUD saltaba sin criterio.

**Fix (modelo GA fiel):**
- El puntero global BARRE los espacios en orden (1,2,3...10, fase 2...) y solo avanza cuando el espacio actual esta AGOTADO (todas sus unidades activaron).
- `start_activation(unit)`: el puntero marca el espacio donde ESTA la unidad activa (nunca su posicion futura) + marca la unidad como "actuo en este espacio" (`_units_acted_in_space`, se limpia al cambiar de espacio).
- `pay_timeline_cost`: ya NO toca el puntero (solo mueve la ficha de la unidad).
- `end_activation`: ya NO reasigna el puntero; al terminar, `_advance_pointer_past_cleared_spaces()` lo hace avanzar mientras no queden pendientes (con guarda anti-bucle; si la fase pasa de 2 -> fin de partida).
- `get_next_activating_unit`: consulta PURA (no muta nada; la usan tambien los queries de UI): barre hacia adelante saltando espacios agotados y excluyendo unidades ya activadas en el espacio del puntero.

**Orden resultante (3v3 de la build 1.0, TL iniciales 1/2/2/3/3/3):**
Soundwave(1) -> Optimus(2) -> Grimlock(2) -> Megatron(3) -> Bumblebee(3) -> Starscream(3) -> Grimlock(4) -> Soundwave(4) -> Optimus(5) -> Bumblebee(5) -> ...
Barrido secuencial 1,2,2,3,3,3,4,4,5... con alternancia P1<->P2 en cada espacio, exactamente como la pista de Timeline del manual.

**Nota:** se mantiene la regla prototipo de "+1 al terminar si no se pago TL" (Advance=0 TL) para que las fichas nunca se queden quietas; al pagar TL de arma/Dash no se suma extra (meta `tl_start`).

---

## Entrada 017 - 2026-12-16 | Escenario Sleeping Leviathan: objetivos, VP y victoria

**Reglas aplicadas** (manual 14 + ficha del escenario `IdeaBase/Scenarios/Sleeping_Leviathan.md`):
- 4 objetivos neutrales: **5/5/8/8 VP**, puntuados **al final de cada fase** para su duenio.
- Disputa (14.4): una unidad disputa al **terminar su activacion** sobre o adyacente a un objetivo; gana quien tenga mas unidades propias en esas posiciones (neutral -> pasa a su control; objetivo del rival -> vuelve a neutral; empate -> sin cambios; el control se mantiene sin necesidad de quedarse).
- VP por derrotar unidad enemiga: valor de su carta (`vp_value`).
- Victoria: mas VP al acabar la Fase 2; empate -> ultimo jugador en actuar.

**Implementado:**
- `hex_tile.gd`: `setup_objective(vp)`, `set_objective_owner(owner)`, marcador visual (poste hexagonal: gris neutral / rojo J1 / morado J2, flotando sobre la plataforma de elevacion).
- `game_state.gd`: `objective_tiles` + `setup_objectives()`, `resolve_objective_disputes(unit)` (conteo por duenio via distancia axial), `_score_objectives_at_phase_end()` enganchado en `advance_timeline_space()` al dar vuelta de fase (puntua antes de cambiar de fase, incluida la Fase 2 final).
- `battle_scene.gd`: 4 objetivos montados en `_apply_demo_terrain` (H08 y G08 = 5 VP en la loma; **I08 = 8 VP en la cima**; H09 = 8 VP exterior); disputas al terminar activacion; VP por muerte de unidad; conexiones `vp_changed` / `game_ended_signal`.
- `battle_ui_controller.gd`: contador **"VP: X - Y"** en la barra superior (refresco en cada cambio) y pantalla de victoria (`show_victory`) con ganador, marcador y boton "Volver al menu".

**Pendiente del escenario (siguientes nucleos):** Garrisons (7 por jugador: 2 VP al derrotar enemigo, 2 VP al rescatar aliado por 2 TL, bloquean movimiento/LoS y provocan Engagement), Energy (2 fichas), mejoras boca abajo (9) y mazos de Tactics + mano de 3 cartas.

---

## Entrada 018 - 2026-12-16 | Panel de objetivos visible durante la partida

**Feedback del usuario:** el resultado al acabar mola, pero debe verse tambien DURANTE la partida.

**Implementado:**
- `battle_scene.tscn`: nuevo `ObjectivesPanel` (PanelContainer + RichTextLabel) entre el area de juego y el Timeline, altura fija 30px.
- `battle_ui_controller.gd`: `update_objectives_hud()` pinta en una linea: **VP de ambos jugadores** (rojo J1 / morado J2) + cada objetivo con su valor y duenio: fichas de color ● J1 / ● J2 / ○ neutro. Ejemplo: `VP: 5 - 3   Objetivos: ● H08 [5 VP] J1   ○ G08 [5 VP] neutro   ● I08 [8 VP] J2   ○ H09 [8 VP] neutro`.
- `battle_scene._refresh_hud()`: refresco en cada evento (cambio de control, VP, turno, fase).

---

## Entrada 019 - 2026-12-16 | Garrisons del escenario (regla GA 14.3)

**Reglas aplicadas** (manual 14.3 + ficha Sleeping Leviathan):
- Garrisons enemigos: **ata cabled**, 1 HP, derrotarlos da **2 VP**.
- Garrisons aliados: **rescate** con unidad activa ADYACENTE pagando 2 TL -> **2 VP**.
- Enemigos **bloquean movimiento y linea de vision** y **provocan Engagement**; aliados no bloquean.
- Escenario: **7 Garrisons por jugador**.

**Implementado:**
- NUEVO `scripts/units/garrison.gd` (`Garrison`): entidad Node3D con owner, hp, tile actual, placeholder visual (caja de color de faccion), `take_damage/die/rescue/is_alive/is_enemy_of`.
- `game_state.gd`: `garrisons` + `register_garrison/unregister_garrison` (+ limpieza en reset).
- `battle_scene.gd`: spawn 7+7 en las zonas de cada jugador (columnas A/B y N/O); `_try_attack` ahora acepta Unidad o Garrison: enemigo -> ataca (mismo rango de arma, paga TL, termina activacion), aliado -> `_try_rescue_garrison` (adyacente + 2 TL + 2 VP, termina activacion); VP +2 al destruir Garrison enemigo; helper `_actor_name` (nombre seguro para Unidad o Garrison); highlights de ataque incluyen Garrisons enemigos en rango; `_build_simple_path` pasa el duenio para bloqueos.
- `battle_movement_controller.gd`: `build_simple_path(..., owner_player_id)` — Garrison ALIADO no bloquea movimiento (su tile puede ser destino); los enemigos bloquean como siempre; `_show_range` con contexto de duenio.
- `combat_system.gd`: senales y `resolve_attack/has_line_of_sight` aceptan objetivo Unidad O Garrison (sin tipo estricto); LoS: los Garrisons ENEMIGOS bloquean la linea como las unidades.
- `unit.gd`: `get_engaged_enemies()` incluye Garrisons enemigos adyacentes a la misma elevacion.
- `battle_ui_controller.gd`: info de tile muestra "Garrison aliado/enemigo (Jugador N)".

**Pendiente validar en Godot 4.7.2:** 14 casillas visibles, bloqueo de movimiento por Garrisons enemigos, ataque a Garrison enemigo (1 HP -> +2 VP), rescate de Garrison aliado (adyacente + 2 TL -> +2 VP), LoS bloqueada por Garrison enemigo, Engagement con Garrisons.

---

## Entrada 020 - 2026-12-16 | Cierre de sesion (dia 2)

**Nucleos completados hoy (rama fix/battle-integration):**
| Entrada | Nucleo |
|---|---|
| 016 | Fix Timeline: barrido secuencial (fin a activaciones fuera de orden) |
| 017 | Escenario Sleeping Leviathan: 4 objetivos, disputa 14.4, puntuacion 5/5/8/8 por fase, victoria |
| 018 | Panel de objetivos + VP visible durante la partida |
| 019 | Garrisons del escenario (14.3): ataque +2 VP, rescate +2 VP, bloqueo movimiento/LoS, Engagement |

**Nuevo material de referencia:** `IdeaBase/RefModels/` — hoja de modelos Transformers G1, guia tecnica de Megatron/Starscream/Soundwave y primer modelo 3D (`Soundwave.blend`). Base para sustituir los placeholders (BoxMesh) por modelos reales.

**Pendiente para la proxima sesion:**
1. Validar Garrisons en Godot 4.7.2 (las 6 comprobaciones de la entrada 019).
2. Energy (2 fichas) y mejoras boca abajo (9) del escenario.
3. Tactics Cards: mazo de 9 por jugador, robo de 3, jugar como accion (cartas en `IdeaBase/RefTacticsCards/`).
4. Habilidades y estados (COMMAND/RESPONSE/ONGOING/CRITICAL + Slow/Disarm/Fracture).
5. Modelos 3D reales (empezar por Soundwave.blend) sustituyendo los placeholder.

---

## Entrada 021 - 2026-12-17 | Upgrades y Energy (reglas GA)

**Reglas aplicadas del manual:**
- **Recogida**: una unidad que TERMINA una accion de movimiento en un hex con mejora o Energy la recoge inmediatamente (pasar por encima no vale). Escenario: 9 mejoras **boca abajo** (tipo aleatorio al recoger: Shield/Speed/Strength) + 2 Energy.
- **Shield**: cada escudo ACTIVo evita 1 dano y se gira (desactivado); se reactivan al inicio de la siguiente activacion de la unidad.
- **Speed**: +N hexes en el Advance.
- **Strength**: +N dados de ataque permanentes.
- **Energize**: accion principal, **2 TL -> 1 Energy**.

**Implementado:**
- NUEVO `scripts/board/map_token.gd` (`MapToken`): loseta gris (mejora oculta) o amarilla (energia), `collect()` devuelve el tipo revelado. No bloquea movimiento ni LoS.
- `game_state.gd`: `map_tokens` + `register/unregister` + `get_token_on_tile()` + limpieza en reset.
- `unit.gd`: `shield_upgrades/shields_active/speed_upgrades/strength_upgrades/energy`; `take_damage` aplica escudos del DEFENSOR con ciclo gastar/girar (CORRIGE bug: antes se aplicaban los escudos del ATACANTE); `begin_activation()` reactiva escudos; `collect_token()`.
- `combat_system.gd`: dados += Strength Upgrades; los escudos ya no se restan aqui (los aplica `take_damage` del defensor).
- `battle_movement_controller.gd`: Advance = 3 hex + Speed Upgrades; recogida de ficha en `finish_move` (Advance y Dash).
- `battle_turn_controller.gd`: `try_energize()` (2 TL -> +1 Energy, termina activacion).
- `battle_scene.gd`: spawn de 11 fichas (E08, F06, F07, G05, H05, I09, J08, K07, K08 = mejoras; F05, I05 = energia); tecla **T** = Energize (E estaba ocupada por la camara); `begin_activation()` al activar; HUD de acciones muestra "Advance (N hex)" y "Energize (T, 2 TL)".
- `battle_ui_controller.gd`: tarjeta de unidad con linea "Mejoras: N Shield (M act) / Speed / Strength | Energy: K"; info de tile muestra "Contiene: Mejora (boca abajo) / Energia".

**Pendiente validar en Godot 4.7.2:** 11 fichas visibles; recogida al TERMINAR movimiento (no al pasar); mejora aleatoria revelada; escudos bloquean dano y se gastan/giran; Advance mas largo con Speed; Energize con T; datos extra con Strength. Siguiente nucleo: Tactics Cards (ya con Upgrades/Energy funcionando).

---

## Entrada 022 - 2026-12-17 | Garrisons: revision de reglas + cue de rescate

**Revision contra el manual** (seccion Garrisons del reglamento):
- "Each Garrison has a single hit point and can be attacked in the same way as an enemy unit... Once defeated, remove it from the board and gain two victory points." OK implementado.
- "To rescue a Garrison, a player must spend two Timeline while their active unit is adjacent... Once Rescued, remove the Garrison from the board and gain two victory points." OK implementado.
- "Garrisons enemigos bloquean LoS, movimiento y causan Engagement igual que una unidad enemiga, aunque no cuentan como unidades para efectos que exijan unidad." OK implementado (la disputa de objetivos solo cuenta unidades).

**Lo que faltaba (feedback del usuario):** no habia NINGUN indicador de que un Garrison aliado adyacente era rescatable.
- `hex_tile.gd`: nuevo estado `RESCUE` (color cian) en el enum y en `state_colors`.
- `battle_scene.gd`: `_show_movement_range` resalta en cian los Garrisons ALIADOS adyacentes; HUD de acciones anade "Rescate (clic en Garrison, 2 TL)" cuando esta disponible.
- `battle_movement_controller.gd`: los tiles con Garrison ya no son destino de movimiento (evita apilar unidad sobre garrison); pasar por ALIADOS sigue permitido, por ENEMIGOS no.

---

## Entrada 023 - 2026-12-17 | Tactics Cards, parte 1: mazos, mano y Commands (Grupo D)

**Modelo de cartas (regla del proyecto, del usuario):**
- **Command y Response: gratis (0 TL) y sin límite de usos** — no salen de la mano.
- **Attack: coste TL + un solo uso** — pendientes de datos (Epic Shot, War Edge y Claiming Vengeance solo existen como imagen; no se pudieron leer por OCR en este entorno).
- Nota: el manual limita a 1 carta por activación; el prototipo sigue la regla del proyecto para Command/Response.

**Datos usados:** las 12 cartas NO signature de `RefTacticsCards/TACTICS_CARDS_IA.md` (las 3 signature requieren unidades que no están en la build 1.0).

**Implementado:**
- NUEVO `scripts/battle/tactics_card_data.gd` (`TacticsCardData` + base de datos de las 12 cartas con tipo, ventana de respuesta, efecto y texto original; Hero's Might con condición de 3+ rescates).
- `game_state.gd`: `setup_decks()` (9 por jugador: 6 de la lista del escenario + 3 del pool), robo inicial de 3, `draw_cards()` con mano máx. 3, `get_hand`, `register_rescue/get_rescues`, recarga a 3 al terminar la Phase 1 (regla GA), limpieza en reset.
- `battle_scene.gd`: `play_card_from_hand(index)` + `_apply_card_effect(card)` — jugables: Renewed Power/Armor Upgrade/Thrust Boosters (mejoras), Field Engineers (repara 4), Hero's Might (+2 Energy con 3+ rescates). Respuestas y Ghost Step/Armor Shatter muestran aviso "pendiente D-2/D-3". Rescate registra contador.
- `battle_ui_controller.gd`: panel de mano con botones clicables (tooltip con el efecto original) — se refresca en cada activación/evento.
- `battle_scene.tscn`: `HandPanel` + `HandBox` entre el área de juego y los objetivos.

**Pendiente (núcleos siguientes):**
- **D-2**: ventanas de respuesta en combate ([Before/After Attack Roll], [After Combat Damage]) con el orden de ataque del documento de simulación + Ghost Step con selector de destino.
- **D-3**: cartas Attack (coste TL, un uso) cuando lleguen sus datos + estados (Fracture/Slow/Disarm).

---

## Entrada 024 - 2026-12-17 | Fix mano de cartas + hover de efectos + glosario (HUD)

**Bug reportado por el usuario:** "las cartas al usarse se gastan; no he podido usar una carta infinitamente".

**Causa raíz:** `refresh_hand` RECONSTRUÍA los botones en cada refresco (queue_free + lambdas sobre la variable de bucle). Esa combinación crea carreras (botones vivos y muertos coexistiendo un frame) y hace frágil el clic: la carta parecía desaparecer/dejar de funcionar. El código de datos nunca borraba cartas de la mano (Command/Response son ilimitadas por regla).

**Fix:** botones de mano **persistentes** (se crean UNA vez en `setup`), actualizando solo texto/visibilidad; el índice va fijado con `bind()` (sin capturas de bucle). Imposible que una carta "se gaste" por la UI.

**Mejoras de HUD (lo que pedía el usuario):**
- **Hover en carta de la mano** → panel bajo los botones con el efecto completo (nombre, tipo Command/Response, texto original de la carta, notas de "pendiente D-2/D-3" o "requiere 3+ rescates"), igual que al pasar el ratón por una unidad.
- **Botón "Cartas"** en la barra superior → abre/cierra un **glosario** con las 12 cartas conocidas y su efecto.
- Pendiente reconocido: la HUD general es poco intuitiva → revisión de layout/accesibilidad como núcleo propio cuando cierre D-2.

---

## Entrada 025 - 2026-12-17 | Corrección: cartas de UN uso + glosario flotante

**Feedback del usuario:** 1) las cartas NO se gastaban (deben gastarse al usarse: todas son de un solo uso); 2) el glosario se abría con menos de 12 cartas y además tapaba/quitaba el resto de botones.

**Correcciones aplicadas:**
1. **Cartas de un solo uso** (regla corregida por el usuario): `play_card_from_hand` hace `hand.remove_at(index)` tras aplicar el efecto. Command/Response siguen siendo gratis (0 TL); la restricción de uso único aplica a todas. Las respuestas y Ghost Step/Armor Shatter (aún no jugables) NO se consumen hasta que se implementen.
2. **Modelo actualizado** en `tactics_card_data.gd` (todas de un uso; Command/Response 0 TL; Attack con coste TL pendiente de datos).
3. **Glosario como ventana flotante**: `CardsPanel` sale del `RootVBox` (su altura fija rompía la cadena de paneles y empujaba la barra de botones fuera de pantalla) y pasa a ser un overlay centrado de 640x500 sobre el `CanvasLayer` UI, con título, lista con scroll y botón "Cerrar". La barra superior y el resto del HUD ya no se ven afectados.

---

## Entrada 026 - 2026-12-17 | Fix de warnings de carga + contador VP de la barra

**Errores reportados por el usuario al abrir (el juego funcionaba, pero había que limpiarlos):**
1. `hex_tile.gd:304` SHADOWED_VARIABLE_BASE_CLASS: el parámetro `owner` de `set_objective_owner()` sombreaba la propiedad `owner` de Node -> renombrado a `new_owner`.
2. `tactics_card_data.gd:51` SHADOWED_VARIABLE: el parámetro `card_id` de `get_card()` sombreaba el `@export var card_id` de la clase -> renombrado a `p_card_id` (convención p_ del proyecto).
3. `battle_ui_controller.gd:39` Node not found `%TitleLabel`: al nodo le faltaba `unique_name_in_owner = true` en la escena. El guard silenció el error, así que **el contador de VP de la barra superior nunca llegó a mostrarse** (se veía el texto estático). Con el fix, la barra muestra "TACTICAL BOARD | VP: X - Y".

**Estado:** proyecto sin warnings ni errores de carga en Godot 4.7. Rama `fix/battle-integration` al día.
