# GUNDAM ASSEMBLE — Simulación didáctica de una partida para IA

**Propósito:** enseñar a un agente de programación (por ejemplo, OpenCode) el flujo de una partida de *Gundam Assemble*: preparación, Timeline, activaciones, movimiento, combate, cartas, objetivos y puntuación.

**Fuente normativa principal:** *Gundam Assemble — Official Core Rulebook v1.0*, actualizado el 28 de agosto de 2026, proporcionado por el usuario.

**Escenario utilizado:** *Entry Set Scenario 01 — Sleeping Leviathan*, proporcionado por el usuario.

**Cartas tácticas consultadas:** archivo `TACTICS CARD.txt`, proporcionado por el usuario.

---

## 0. Cómo interpretar este documento

Este documento combina tres tipos de información. El agente debe mantenerlos separados:

- **REGLA OFICIAL:** regla que aparece en el reglamento o en la ficha de escenario facilitada.
- **DATO DE CARTA:** valor o efecto que aparece en una carta concreta incluida en el material facilitado.
- **EJEMPLO DIDÁCTICO:** posición, resultado de dados, estado de una unidad o secuencia inventada para explicar cómo aplicar las reglas. No debe tratarse como dato oficial de una unidad o escenario.

La simulación no pretende ser una transcripción de una partida real ni sustituye al reglamento. Cuando falte una carta de unidad o una carta táctica, el agente debe consultar el archivo correspondiente o pedirlo al usuario. **No debe inventar estadísticas oficiales.**

## 1. Qué es una partida

**REGLA OFICIAL:** Gundam Assemble es un juego táctico de escaramuzas para dos jugadores. Cada jugador construye una escuadra de unidades y un mazo de nueve cartas tácticas. La partida se desarrolla en un tablero de hexágonos y gira en torno a activar unidades, desplazarse, atacar, controlar objetivos y completar las metas del escenario.

Una partida estándar consta de:

- 2 fases.
- 10 espacios de Timeline por fase.
- 20 espacios de ronda en total, repartidos en las dos fases.
- Activaciones de unidades según su posición en la Timeline, no mediante un turno completo de un jugador seguido del turno completo del otro.
- Victoria por puntos de victoria (VP), según el escenario.

La partida estándar suele terminar al finalizar la segunda fase. Gana quien tenga más VP. En caso de empate, gana el jugador cuya unidad haya actuado en último lugar.

## 2. Escenario de ejemplo: Sleeping Leviathan

Este es un escenario inicial recomendado por el propio material del juego y funciona con las reglas estándar.

### 2.1 Datos del escenario

| Parámetro | Valor de escenario |
|---|---:|
| Jugadores | 2 |
| Unidades por jugador | 3 |
| Duración estimada impresa | 60 minutos |
| Bases | 1 por jugador |
| Guarniciones (Garrisons) | 7 por jugador |
| Mejoras (Upgrades) | 9 en el tablero |
| Objetivos neutrales | 4 |
| Energía | 2 fichas |
| Fases | 2, según las reglas generales |

### 2.2 Misión

Asegurar posiciones clave en la fortaleza y sus alrededores para reforzar las defensas. Las unidades deben avanzar, enfrentarse a las unidades enemigas y controlar los objetivos.

### 2.3 Puntuación especial del escenario

Al final de **cada fase**, cada jugador obtiene VP por los objetivos que controle:

| Objetivo | VP al final de cada fase |
|---|---:|
| Objetivo 1 | 5 VP |
| Objetivo 2 | 5 VP |
| Objetivo 3 | 8 VP |
| Objetivo 4 | 8 VP |

Los puntos se vuelven a conceder en la segunda fase si el jugador sigue controlando el objetivo al finalizar esa fase. No son puntos únicos por capturarlo.

### 2.4 Escuadras recomendadas en la ficha del escenario

**Jugador 1**

1. RX-78-2 Gundam (Legendary Hero).
2. Wing Gundam Zero (EW) (Wing of Destruction).
3. Gundam Barbatos Lupus Rex (Final Stand).

**Jugador 2**

1. Char's Zaku II (Fast Encounter).
2. Gundam Epyon (EW) (Crimson Dragon).
3. Gundam Vidar (Cold Justice).

### 2.5 Mazos recomendados en la ficha del escenario

**Jugador 1**

- Epic Shot.
- Sacrificial Overload.
- Iron-Blooded Tenacity.
- Thrust Boosters.
- Hero's Might.
- Field Engineers.
- Armor Shatter.
- Quick Block.
- Breaking Blow.

**Jugador 2**

- Crimson Execution.
- War Edge.
- Claiming Vengeance.
- Renewed Power.
- Armor Upgrade.
- Ghost Step.
- Neutralize.
- Limiter Release.
- Strikethrough.

**Aviso sobre los archivos recibidos:** el `TACTICS CARD.txt` del usuario contiene 15 cartas. De la lista recomendada de *Sleeping Leviathan*, no aparecen en ese archivo `Epic Shot`, `War Edge` ni `Claiming Vengeance`. El agente no debe inventar sus efectos. La ficha de unidad completa de todos los personajes tampoco está incluida en el escenario; se necesitan las cartas de unidad para conocer HP, VP, TL inicial, armas y habilidades exactas.

### 2.6 Preparación del escenario

1. Colocar el tablero en el centro.
2. Colocar las dos Bases en las posiciones indicadas en el mapa de *Sleeping Leviathan*.
3. Colocar las siete Guarniciones de cada jugador en las posiciones indicadas.
4. Colocar los cuatro Objetivos neutrales en sus posiciones indicadas.
5. Colocar aleatoriamente, boca abajo, las nueve mejoras en las posiciones indicadas.
6. Colocar la carta de objetivo del escenario a la vista de ambos jugadores.
7. Cada jugador revela su escuadra de tres unidades, prepara las cartas de unidad y sitúa los tokens de Timeline según el TL inicial impreso en cada carta.
8. Cada jugador baraja su mazo táctico de nueve cartas y roba tres para formar su mano inicial.
9. Colocar el marcador de ronda en el menor espacio de Timeline que contenga una unidad. Si hay unidades de ambos jugadores en el mismo espacio inicial, se tira un dado de ataque; el resultado más alto comienza. Se repite en caso de empate.

**Referencia visual:** utilizar el mapa de la ficha original *Sleeping Leviathan* para la colocación espacial exacta de Bases, Guarniciones, mejoras y objetivos. Este documento no sustituye al mapa.

## 3. Comprender la Timeline

La Timeline representa cuándo podrá volver a activarse cada unidad. Cada unidad tiene un token en la pista y un valor inicial de TL impreso en su carta.

### 3.1 Activación

- El juego avanza por los espacios de Timeline en orden ascendente.
- Se activan las unidades colocadas en el espacio actual antes de pasar al siguiente.
- Si un jugador tiene varias unidades en el mismo espacio, respeta el orden de su pila de tokens.
- Si ambos jugadores tienen unidades en el mismo espacio, alternan sus activaciones; el jugador que actuó más recientemente actúa en último lugar.
- En la primera activación de la partida, si hay empate, se resuelve con una tirada de dado.

### 3.2 Costes de Timeline

Cuando una acción tiene un coste TL, el token de esa unidad avanza inmediatamente ese número de espacios, antes de resolver la acción.

**Ejemplo didáctico:** una unidad se encuentra en Timeline 2 y declara un ataque cuyo coste es TL 3. Su token se desplaza tres espacios: 2 → 5. No volverá a activarse hasta que la partida alcance ese espacio, salvo que un efecto altere el movimiento del token.

Si el coste supera el espacio 10, se continúa contando desde el espacio 1 de la fase siguiente. Si la unidad gasta más de 10 TL durante una activación, pasa a la fase siguiente y no volverá a actuar hasta entonces.

### 3.3 Fin de fase

Al terminar las activaciones que correspondan al espacio 10, finaliza la fase:

- Se comprueban y puntúan los objetivos y metas del escenario correspondientes a esa fase.
- Al finalizar la fase 1, cada jugador roba tres cartas tácticas adicionales de su mazo.
- Comienza la fase 2 desde el espacio 1.
- Al finalizar la fase 2, se calcula el resultado definitivo y se declara al ganador.

## 4. Qué puede hacer una unidad durante su activación

**REGLA OFICIAL:** al activar una unidad, debe realizar una acción primaria. Además, puede realizar las acciones adicionales que permitan las reglas o sus habilidades.

### 4.1 Avanzar (Advance)

- Es el movimiento básico de la unidad.
- Permite mover hasta 3 hexágonos.
- Puede terminar el movimiento antes de alcanzar el máximo.
- El terreno, la elevación y el contacto con enemigos pueden modificar el movimiento.

### 4.2 Acciones primarias

| Acción | Coste | Efecto básico |
|---|---:|---|
| Attack | El indicado por el arma | Atacar con un arma equipada o con un arma permitida por una carta táctica. |
| Dash | 2 TL | Mover hasta 2 hexágonos. |
| Energize | 2 TL | Obtener una ficha de Energía. |
| Rescue | 2 TL | Rescatar una Guarnición aliada adyacente y obtener 2 VP. |

**Importante:** Advance es el movimiento básico; no debe confundirse con Dash, que es una acción primaria con coste de 2 TL.

### 4.3 Habilidades y cartas

- Las habilidades Command se utilizan durante la activación de la unidad y, por regla general, cada habilidad Command puede usarse una vez por activación.
- Se puede jugar hasta una carta Tactics por activación, respetando el tipo y el momento de uso indicado en la carta.
- Las habilidades Response se activan cuando se cumple el desencadenante indicado. Pueden reaccionar a situaciones aunque el jugador no sea quien está activando una unidad.
- Las habilidades que permiten acciones adicionales no sustituyen automáticamente a la acción primaria, salvo que su texto establezca otra cosa.

## 5. Movimiento, hexágonos y terreno

### 5.1 Reglas generales de movimiento

- La unidad se desplaza de hexágono en hexágono.
- No puede atravesar hexágonos ocupados por enemigos, Guarniciones enemigas, Carriers enemigos o estructuras enemigas.
- Puede atravesar hexágonos ocupados por aliados o estructuras aliadas, salvo que una regla específica indique lo contrario.
- No puede terminar el movimiento en el mismo hexágono que otra unidad, enemigo, aliado o estructura, salvo excepción.
- No puede interrumpir un movimiento para realizar un ataque y después continuar moviéndose. Primero termina el movimiento y luego resuelve otra acción.

### 5.2 Engagement

Una unidad está Engaged cuando está adyacente a una unidad enemiga o Guarnición enemiga a la misma elevación.

- Inicia cualquier movimiento con una penalización de -1 hexágono.
- Cuando ataca, debe incluir como objetivo al menos a uno de los enemigos con los que está Engaged.
- Deja de estar Engaged cuando ya no está adyacente a un enemigo a la misma elevación.

### 5.3 Elevación y salto

- Cada nivel de altura adicional cuesta un movimiento adicional por nivel ascendido.
- Bajar de altura no tiene coste adicional.
- Una unidad que comienza un movimiento desde terreno elevado puede saltar: puede pasar por encima de enemigos situados a menor elevación y no paga costes adicionales por subir respecto a su elevación inicial durante ese movimiento, salvo que termine por encima de ella.
- Una unidad a nivel de suelo no puede usar esta regla de salto.

### 5.4 Línea de visión

- Los ataques de rango 2 o superior necesitan línea de visión.
- Los ataques adyacentes (rango 1) no requieren comprobar línea de visión.
- La elevación y el terreno pueden bloquear la línea de visión.
- Para la línea de visión se traza una línea entre el centro del hexágono atacante y el del objetivo, aplicando las reglas de altura y obstáculos del reglamento.

## 6. Combate: secuencia oficial

El combate debe implementarse como una secuencia ordenada. No se deben resolver todos sus efectos simultáneamente ni cambiar el orden de los pasos.

1. **Declarar el ataque.** El jugador anuncia que va a atacar.
2. **Elegir arma y objetivo.** Comprobar rango y línea de visión cuando corresponda.
3. **Pagar el coste TL.** Mover inmediatamente el token de Timeline de la unidad atacante.
4. **Respuestas antes de la tirada.** Se resuelven las habilidades que indiquen `[Before Attack Roll]`.
5. **Tirada de ataque.** Tirar tantos dados de diez caras como indique Strength, tras aplicar los modificadores de fuerza.
6. **Respuestas después de la tirada.** Resolver habilidades que indiquen `[After Attack Roll]`. El estado Disarm se resuelve en este momento conforme al reglamento.
7. **Efectos de golpe crítico.** Resolver el efecto crítico del arma cuando proceda.
8. **Aplicar daño.** Calcular los impactos, modificadores de daño y escudos. Resolver Fracture cuando corresponda y comprobar si alguna unidad llega a 0 HP.
9. **Respuestas después del daño.** Resolver las habilidades que indiquen `[After Combat Damage]` u otro desencadenante posterior al daño.

Si ambos jugadores quieren responder al mismo desencadenante, primero se resuelven las respuestas del jugador atacante y después las del defensor. Cada paso debe resolverse por completo antes de continuar con el siguiente.

### 6.1 Dados, impactos y críticos

- Cada arma tiene un valor Strength: cantidad de dados de ataque de diez caras que se tiran.
- Por defecto, un resultado de 4 o más es un impacto.
- Un resultado de 1 siempre falla.
- Un resultado de 9 o 10 es un golpe crítico y tiene éxito independientemente de los modificadores de Accuracy.
- Los modificadores de Accuracy ajustan las tiradas normales, pero no cambian los resultados 1, 9 o 10.
- Un crítico activa el efecto crítico del arma. El efecto crítico se activa una sola vez por ataque, aunque se hayan obtenido varios críticos, salvo que la carta diga lo contrario.

### 6.2 Daño y escudos

- Cada impacto causa 1 punto de daño antes de aplicar efectos adicionales.
- Los efectos que aumentan o reducen el daño se resuelven antes de los escudos.
- Cada Shield activo previene 1 punto de daño y queda desactivado después de prevenirlo.
- Los escudos se vuelven a activar cuando la unidad correspondiente vuelve a activarse, según las reglas.
- El daño restante reduce HP.
- Cuando HP llega a 0, la unidad es derrotada.

### 6.3 Unidad derrotada

Cuando una unidad llega a 0 HP:

1. El rival obtiene VP igual al valor VP de la carta de esa unidad.
2. La unidad se retira del tablero y vuelve a la reserva de su propietario.
3. Su token de Timeline avanza inmediatamente 2 espacios como penalización.
4. Se restauran sus HP al máximo y se eliminan sus estados.
5. No se reinician sus fichas de Energía ni sus mejoras.
6. En su siguiente activación deberá volver a desplegarse normalmente.

Si una unidad es derrotada durante su propia activación, esa activación termina inmediatamente.

## 7. Simulación didáctica de un ataque completo

Este ejemplo utiliza la carta de unidad RX-78-2 Gundam (Legendary Hero), mostrada como ejemplo en el reglamento, y la carta táctica Breaking Blow del archivo de cartas proporcionado.

### 7.1 Datos utilizados

**Dato de carta — RX-78-2 Gundam (Legendary Hero), ejemplo del reglamento:**

| Dato | Valor |
|---|---:|
| HP máximo | 15 |
| VP al ser derrotado | 8 |
| Timeline inicial | 2 |
| Beam Saber — coste TL | 3 |
| Beam Saber — alcance | 1 |
| Beam Saber — Strength | 6 dados |
| Beam Saber — crítico | Damage +2 |

**Dato de carta — Breaking Blow:**

- Tipo: Response.
- Momento: `[Before Attack Roll]`.
- Efecto: el atacante gana `Strength +2` durante este ataque y destruye 1 Upgrade de cada objetivo.

### 7.2 Estado previo (ejemplo didáctico)

- Jugador 1 activa su RX-78-2 Gundam.
- Char's Zaku II, del jugador 2, está a un hexágono, a la misma elevación y dentro del alcance 1 del Beam Saber.
- Ambos están en contacto de combate: el Gundam está Engaged con Char's Zaku II.
- El jugador 1 tiene Breaking Blow en su mano y puede usarla.
- Para simplificar el cálculo, no se presupone ningún escudo activo en el objetivo.

### 7.3 Resolución paso a paso

**Paso 1 — Declarar ataque**

El jugador 1 declara que RX-78-2 Gundam ataca a Char's Zaku II con Beam Saber.

**Paso 2 — Validar el ataque**

- Alcance del Beam Saber: 1.
- Distancia entre unidades: 1 hexágono.
- El objetivo está dentro de alcance.
- Como es un ataque adyacente, no se necesita comprobar línea de visión.
- El objetivo también es el enemigo con el que el Gundam está Engaged, por lo que cumple la restricción de Engagement.

**Paso 3 — Pagar Timeline**

Beam Saber cuesta 3 TL. El Gundam está en Timeline 2; su token avanza 3 espacios y queda en Timeline 5.

**Paso 4 — Respuesta antes de tirar**

El jugador 1 juega Breaking Blow, si está disponible y no ha agotado el límite de cartas de esa activación.

- Strength del Beam Saber: 6.
- Modificador de Breaking Blow: +2.
- Total: 8 dados.
- Además, Breaking Blow destruye 1 Upgrade del objetivo.

**Paso 5 — Tirada**

**Tirada inventada para este ejemplo:** `1, 4, 5, 7, 8, 9, 10, 3`.

Evaluación:

| Dado | Resultado | Resolución |
|---:|---:|---|
| 1 | 1 | Fallo automático |
| 2 | 4 | Impacto |
| 3 | 5 | Impacto |
| 4 | 7 | Impacto |
| 5 | 8 | Impacto |
| 6 | 9 | Impacto crítico |
| 7 | 10 | Impacto crítico |
| 8 | 3 | Fallo |

Resultado: **6 impactos y 2 críticos**.

**Paso 6 — Respuestas después de tirar**

Se ofrecen las respuestas que tengan el momento `[After Attack Roll]`. En esta tirada concreta no se juega ninguna carta de ese momento.

**Paso 7 — Efecto crítico**

El Beam Saber tiene `Critical: Damage +2`. Aunque salieron dos críticos, el efecto crítico del arma se aplica una sola vez por ataque, por lo que suma +2 daño.

**Paso 8 — Daño**

- Impactos: 6.
- Daño adicional crítico: +2.
- Daño antes de escudos: 8.
- Escudos activos del objetivo en este ejemplo: 0.
- Daño final: 8.

Char's Zaku II pierde 8 HP. Para saber si queda derrotado, el juego debe consultar su HP actual y máximo en su carta real. **No se asigna aquí un HP inventado a Char's Zaku II.**

**Paso 9 — Respuestas posteriores al daño**

Se resuelven posibles respuestas `[After Combat Damage]`. Si no hay ninguna aplicable, termina el ataque.

### 7.4 Qué debe aprender el agente de este ejemplo

- El coste TL se paga antes de tirar.
- Strength determina el número de dados, no el daño directo.
- Cada dado exitoso contribuye un impacto.
- 9 y 10 son críticos, pero el efecto crítico del arma se activa una sola vez por ataque.
- El daño adicional se suma después de contar impactos.
- Los escudos se aplican después de los modificadores de daño.
- La activación y la siguiente posición Timeline del atacante deben reflejar el coste del ataque.

## 8. Ejemplo aislado de una carta Response defensiva

Este segundo ejemplo ilustra una reacción distinta. No forma parte de la misma activación del ejemplo anterior.

**Dato de carta — Quick Block:**

- Tipo: Response.
- Momento: `[After Attack Roll]`.
- Efecto: un defensor recibe `Damage -3` durante ese ataque.

**Ejemplo didáctico:** un ataque ha generado 4 puntos de daño antes de aplicar Quick Block. El defensor juega Quick Block después de la tirada:

1. Daño calculado: 4.
2. Quick Block: -3.
3. Daño restante antes de escudos: 1.
4. Si el defensor tiene un Shield activo, ese escudo previene el punto restante y se desactiva.
5. Si no tiene Shield activo, pierde 1 HP.

Este ejemplo muestra por qué el motor no debe aplicar los escudos antes de los modificadores de daño.

## 9. Control de objetivos y puntuación

### 9.1 Cómo se contesta un objetivo

Una unidad contesta un objetivo cuando termina su propia activación sobre él o adyacente a él.

Para resolver la disputa, contar las unidades aliadas y enemigas que estén sobre o adyacentes al objetivo:

- Si hay más unidades aliadas que enemigas, la disputa tiene éxito.
- Si el objetivo es neutral, pasa a estar controlado por el jugador que ganó la disputa.
- Si el objetivo estaba controlado por el adversario, se retira su marcador y el objetivo vuelve a ser neutral. No pasa directamente al jugador atacante en ese mismo paso.
- Si no hay superioridad numérica, la disputa no tiene éxito y el control no cambia.
- Una vez controlado, un objetivo sigue bajo control del jugador aunque sus unidades se alejen, hasta que el adversario gane una nueva disputa.
- Una unidad que se mueve fuera de su activación normal no puede contestar objetivos con ese movimiento, salvo que un efecto lo permita expresamente.

### 9.2 Otras fuentes de VP

| Acción | Puntos |
|---|---:|
| Derrotar una unidad enemiga | El VP impreso en su carta |
| Derrotar una Guarnición enemiga | 2 VP |
| Rescatar una Guarnición aliada | 2 VP |
| Controlar un objetivo en Sleeping Leviathan | 5 u 8 VP, según el número, al final de cada fase |

Las Guarniciones tienen 1 HP. Para rescatar una Guarnición aliada, la unidad activa debe estar adyacente y gastar 2 TL. Para derrotar una Guarnición enemiga se ataca como si fuera un objetivo con 1 HP, respetando las reglas de objetivo y línea de visión.

## 10. Simulación resumida de las dos fases y del marcador final

Esta sección es un **resultado ficticio pero aritméticamente coherente** para ilustrar la puntuación. No pretende recrear cada una de las veinte rondas ni todas las activaciones. La secuencia de combate detallada está en las secciones 7 y 8.

### 10.1 Final de la fase 1

Supongamos que, al cerrar la fase 1:

- Jugador 1 controla los objetivos 1 y 3: `5 + 8 = 13 VP`.
- Jugador 2 controla los objetivos 2 y 4: `5 + 8 = 13 VP`.
- Jugador 1 ha rescatado 2 Guarniciones aliadas: `2 × 2 = 4 VP`.
- Jugador 1 ha derrotado 1 Guarnición enemiga: `2 VP`.
- Jugador 2 ha rescatado 1 Guarnición aliada: `2 VP`.
- Jugador 2 ha derrotado al RX-78-2 Gundam. Su carta de ejemplo indica VP 8: `8 VP` para el jugador 2.

| Fuente de puntos — fase 1 | Jugador 1 | Jugador 2 |
|---|---:|---:|
| Objetivos controlados | 13 | 13 |
| Guarniciones aliadas rescatadas | 4 | 2 |
| Guarniciones enemigas derrotadas | 2 | 0 |
| Unidad enemiga derrotada | 0 | 8 |
| **Total de la fase 1** | **19** | **23** |

Al finalizar la fase 1 se puntúan los objetivos y cada jugador roba tres cartas tácticas adicionales de su mazo, conforme a las reglas generales.

### 10.2 Final de la fase 2

Supongamos que, después de las activaciones de la segunda fase:

- Jugador 1 vuelve a controlar los objetivos 1 y 3: `5 + 8 = 13 VP`.
- Jugador 2 vuelve a controlar los objetivos 2 y 4: `5 + 8 = 13 VP`.
- Jugador 1 rescata 1 Guarnición aliada: `2 VP`.
- Jugador 1 derrota 1 Guarnición enemiga: `2 VP`.
- No se añaden otras derrotas de unidades en este ejemplo resumido.

| Fuente de puntos — fase 2 | Jugador 1 | Jugador 2 |
|---|---:|---:|
| Objetivos controlados | 13 | 13 |
| Guarniciones aliadas rescatadas | 2 | 0 |
| Guarniciones enemigas derrotadas | 2 | 0 |
| Unidad enemiga derrotada | 0 | 0 |
| **Total de la fase 2** | **17** | **13** |

### 10.3 Resultado final

| Jugador | Fase 1 | Fase 2 | Total |
|---|---:|---:|---:|
| Jugador 1 | 19 | 17 | **36 VP** |
| Jugador 2 | 23 | 13 | **36 VP** |

**Resultado:** empate a 36 VP. Según las reglas generales, si ambos jugadores terminan la segunda fase con los mismos VP, gana el jugador cuya unidad haya actuado en último lugar durante la partida. En una implementación, el juego debe guardar qué jugador realizó la última activación válida y usar ese dato para resolver el empate.

## 11. Cartas tácticas del archivo proporcionado

Los efectos siguientes se resumen de acuerdo con `TACTICS CARD.txt`. El agente debe tratar el texto original de cada carta como fuente de verdad.

| Carta | Tipo | Momento / efecto principal |
|---|---|---|
| Strikethrough | Response | `[After Attack Roll]`: Damage +1 a este ataque. |
| Neutralize | Response | `[Before Attack Roll]`: un defensor recibe Damage -2 en este ataque y destruye 1 Upgrade del atacante. |
| Limiter Release | Response | `[Before Attack Roll]`: el atacante gana Strength +3 en este ataque. |
| Renewed Power | Command | La unidad activa obtiene 1 Strength Upgrade. |
| Ghost Step | Command | La unidad activa Moves 2. |
| Armor Upgrade | Command | La unidad activa obtiene 1 Shield Upgrade. |
| Crimson Execution | Command; Signature Tag: Fast Encounter | Char's Zaku II realiza un Dash adicional a Timeline 0 y después un ataque Heat Hawk adicional a Timeline 0. |
| Quick Block | Response | `[After Attack Roll]`: un defensor recibe Damage -3 en este ataque. |
| Breaking Blow | Response | `[Before Attack Roll]`: el atacante gana Strength +2 y destruye 1 Upgrade de cada objetivo. |
| Thrust Boosters | Command | La unidad activa obtiene 1 Speed Upgrade. |
| Hero's Might | Command | Si se han rescatado al menos 3 Guarniciones, la unidad activa obtiene Energy 2. |
| Field Engineers | Command | La unidad activa repara Damage 4. |
| Armor Shatter | Command | La unidad activa aplica Fracture a un enemigo adyacente. |
| Iron-Blooded Tenacity | Response; Signature Tag: Final Stand | Cuando Gundam Barbatos Lupus Rex fuese derrotado, queda en 1 HP, se mueve 2 y realiza un ataque Rex Claws a Timeline 0. |
| Sacrificial Overload | Response; Signature Tag: Wing of Destruction | `[After Combat Damage]`, si atacó Wing Gundam Zero, inflige Damage 2 a Wing Gundam Zero y a cada objetivo. |

### Reglas de construcción del mazo

- El mazo tiene exactamente nueve cartas tácticas.
- No se incluyen dos copias de una misma carta.
- Las cartas con Signature Tag requieren que la escuadra contenga la unidad con ese título coincidente.
- Las cartas que indican un Trait específico requieren que la escuadra incluya al menos una unidad con ese Trait.
- Se roban tres cartas al inicio y otras tres al final de la fase 1; los efectos de cartas pueden modificar el robo.

## 12. Modelo de datos y lógica recomendados para OpenCode

El agente puede estructurar los sistemas a partir de estas entidades. Son recomendaciones técnicas, no reglas impresas del juego.

### 12.1 Entidades de datos

**Unit**

- `id`
- `name`
- `signature_tag`
- `traits[]`
- `owner_player_id`
- `hp_current`
- `hp_max`
- `vp_value`
- `timeline_start`
- `timeline_position`
- `weapons[]`
- `abilities[]`
- `upgrades[]`
- `energy`
- `status_effects[]`
- `board_hex`
- `is_deployed`

**Weapon**

- `name`
- `timeline_cost`
- `range`
- `strength`
- `weapon_effects[]`
- `critical_effects[]`
- `area_pattern` (opcional)

**TacticsCard**

- `id`
- `name`
- `effect_type` (`Attack`, `Command`, `Response`)
- `signature_tag` (opcional)
- `trait_requirement` (opcional)
- `trigger_timing` (opcional: `BeforeAttackRoll`, `AfterAttackRoll`, `AfterCombatDamage`, etc.)
- `timeline_cost` (opcional)
- `effect_definition`

**Objective**

- `id`
- `hex`
- `control_state` (`Neutral`, `Player1`, `Player2`)
- `scenario_vp_value`

**Garrison**

- `owner_player_id`
- `hp` (normalmente 1)
- `hex`
- `is_rescued`
- `is_defeated`

**GameState**

- `phase` (1 o 2)
- `round` (1–10)
- `active_player_id`
- `current_activation_unit_id`
- `players[]`
- `units[]`
- `objectives[]`
- `garrisons[]`
- `timeline_track`
- `scenario_id`
- `last_player_to_act`
- `game_log[]`

### 12.2 Pseudoflujo de una partida

```text
START GAME
  Load scenario
  Place board, bases, garrisons, objectives, upgrades and energy
  Validate each squad and its 9-card tactics deck
  Place each unit token at its printed starting Timeline value
  Draw 3 tactics cards per player

FOR phase IN [1, 2]:
  FOR round IN [1..10]:
    While units are scheduled on this Timeline space:
      Determine next unit using activation order and alternating-player rule
      If unit is in reserve, deploy it and continue its activation
      Allow Advance movement (up to 3 hexes, subject to modifiers)
      Resolve eligible Command abilities
      Choose and resolve one Primary Action
      Allow up to one Tactics card for this activation, at its valid timing
      If the unit ends its own activation on/adjacent to an objective:
        Resolve objective contest
      Record last player to act
  Resolve scenario VP for controlled objectives and phase goals
  If phase == 1:
    Draw 3 additional tactics cards per player

Compare final VP totals
If tied, winner = player whose unit acted last
END GAME
```

### 12.3 Pseudoflujo de un ataque

```text
resolve_attack(attacker, weapon, targets):
  validate attacker can attack
  validate targets are enemies
  validate range for every target
  validate line_of_sight when required
  pay weapon.timeline_cost immediately

  resolve_before_attack_roll_responses(attacker, defender, weapon, targets)
  dice_count = weapon.strength + all_strength_modifiers
  dice = roll_d10(dice_count)
  resolve_after_attack_roll_responses(attacker, defender, dice)

  for each target:
    hits = count_successful_dice(dice, accuracy_modifiers_for_target)
    critical = any die is 9 or 10
    if critical:
      resolve_weapon_critical_effect_once(weapon)
    damage = hits + damage_bonuses - damage_reductions
    damage = apply_active_shields(damage)
    target.hp_current -= damage
    resolve_fracture_and_other_damage_triggers(target)
    if target.hp_current <= 0:
      award_target_vp_to_attacker_owner(target)
      return target to reserve
      advance target.timeline_position by 2
      restore hp and clear status effects; preserve energy/upgrades

  resolve_after_combat_damage_responses(attacker, defender, targets)
  return combat_result
```

**Advertencia de implementación:** el pseudocódigo es una guía de arquitectura. Para una versión fiel, hay que respetar las ventanas exactas de respuesta, la prioridad de quien ataca, efectos simultáneos de áreas de efecto, Disarm, Fracture, los escudos y los casos especiales descritos en el reglamento. No sustituir el reglamento por el pseudocódigo.

## 13. Reglas que el agente no debe simplificar incorrectamente

1. **Timeline no es un simple turno alterno:** cada unidad tiene su propio token y sus activaciones dependen del espacio actual.
2. **Strength no es daño:** es la cantidad de dados de ataque.
3. **Rango y línea de visión son comprobaciones distintas:** los ataques con rango 2 o superior requieren línea de visión; los ataques adyacentes no.
4. **Los críticos no son impactos normales con bonificador de Accuracy:** 9 y 10 son críticos especiales y siempre tienen éxito.
5. **El efecto crítico del arma se activa una sola vez por ataque**, salvo regla específica distinta.
6. **Los modificadores de daño se resuelven antes de los Shields.**
7. **Un objetivo controlado por el rival vuelve a neutral si el rival pierde una disputa**, no cambia directamente al nuevo jugador en ese mismo paso.
8. **Un objetivo se puntúa al final de cada fase** cuando el escenario así lo establece.
9. **Derrotar una unidad no la elimina para siempre:** vuelve a reserva, se repara y puede redesplegarse.
10. **Rescatar y derrotar Guarniciones son fuentes diferentes de VP:** cada una concede 2 VP.
11. **Las cartas no se pueden jugar en cualquier momento:** su tipo y su texto de timing determinan cuándo se pueden resolver.
12. **No inventar valores de cartas:** consultar la carta real cuando falten HP, VP, Timeline inicial, alcance, Strength o efectos.

## 14. Material que falta para una simulación completamente exacta

Para que OpenCode pueda reproducir partidas sin placeholders, necesita:

- Las cartas completas de las seis unidades recomendadas para *Sleeping Leviathan*.
- Las cartas tácticas `Epic Shot`, `War Edge` y `Claiming Vengeance`, ausentes del `TACTICS CARD.txt` suministrado.
- El mapa original del escenario para posiciones exactas y coordenadas de hexágonos.
- El reglamento completo a consultar para estados, mejoras, elevación, terrenos especiales, Carrier y escenarios menos sencillos.

Hasta que esos elementos estén disponibles, el agente debe usar la simulación de este documento como ejemplo de flujo y dejar los datos ausentes configurables o sin definir. No debe presentar valores supuestos como estadísticas oficiales.

## 15. Referencias de origen

- *Gundam Assemble — Official Core Rulebook v1.0*, especialmente: preparación y cartas (pp. 5–8); objetivo de la partida y Timeline (pp. 9–12); activaciones y movimiento (pp. 13–17); ataques, rango y línea de visión (pp. 18–25); tiradas, impactos, críticos, daño y derrotas (pp. 25–29); habilidades y cartas (pp. 29–33); mejoras y terreno (pp. 36–39); construcción de escuadras y mazos (pp. 39–40); escenarios, VP y objetivos (pp. 43–45).
- *Entry Set Scenario 01 — Sleeping Leviathan*, ficha de escenario facilitada por el usuario.
- `TACTICS CARD.txt`, archivo de cartas tácticas facilitado por el usuario.

---

**Instrucción para OpenCode:** utiliza este documento como tutorial de flujo de juego y ejemplo de resolución. Trata el reglamento oficial y las cartas originales como fuente de verdad ante cualquier discrepancia. Antes de programar una regla no cubierta, identifica el vacío y pregunta o deja una configuración provisional explícita; no completes silenciosamente información que no aparezca en las fuentes.
