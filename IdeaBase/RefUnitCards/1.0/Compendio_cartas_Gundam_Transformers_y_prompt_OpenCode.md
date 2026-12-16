**COMPENDIO DE CARTAS**

**GUNDAM  ×  TRANSFORMERS**

Transcripción de cartas, diseño fan-made y prompt de implementación para OpenCode

**GUNDAM — 6 cartas de referencia**  |  **TRANSFORMERS — 6 cartas fan-made**

*Documento textual preparado para consulta, balanceo y desarrollo de un juego táctico por turnos.*

**Las cartas Transformers son propuestas originales de adaptación fan-made; no son cartas oficiales.**

# Cómo utilizar este documento

El documento reúne dos colecciones distintas y un prompt para que un agente de programación pueda estudiar e implementar las unidades en un proyecto de Godot 4.7.

## Contenido

- PARTE I — Gundam: transcripción textual de seis cartas de referencia.

- PARTE II — Transformers: seis cartas fan-made diseñadas a partir de los arquetipos de Gundam.

- PARTE III — Comparativa de unidades y diferencias entre facciones.

- PARTE IV — Prompt para OpenCode: análisis e implementación en el proyecto existente.

## Convenciones de lectura

En las cartas Gundam se conservan los nombres y los textos de habilidades en inglés tal como aparecen en las imágenes aportadas. Las explicaciones en español son interpretaciones descriptivas para facilitar su lectura; ante una discrepancia, debe prevalecer el texto original de la carta.

Los tres valores de cada arma se presentan con las etiquetas visuales [CRONÓMETRO], [FLECHAS] y [PUÑO / IMPACTO]. No se les asigna una función mecánica no confirmada por las imágenes.

En las cartas Transformers, las estadísticas, los nombres de habilidades y sus efectos son propuestas de diseño fan-made. Se han creado para conservar una estructura parecida a las cartas Gundam y ofrecer roles tácticos diferenciados.

# PARTE I — GUNDAM

Seis cartas transcritas a partir de las imágenes proporcionadas. Las ilustraciones originales se describen con palabras para que un agente sin capacidad de visión pueda identificar la apariencia y el papel de cada unidad.

# RX-78-2 GUNDAM

**RX-78-2 | Legendary Hero | Earth Federation | ST01-001**

**HP 15**  ·  **VP 8**  ·  **TL 2**

**Personaje:** Amuro Ray

**Código de carta:** ST01-001

## Descripción visual

El RX-78-2 Gundam es un robot humanoide de aspecto heroico. Su armadura es principalmente blanca, con pecho azul intenso, detalles rojos y amarillos. La cabeza tiene una antena amarilla en forma de V, ojos luminosos y una pequeña zona roja en la barbilla. La ilustración lo muestra con ambos brazos extendidos hacia delante, en una postura dinámica de combate. Aparece en la parte superior derecha sobre fondo negro.

## Armamento principal

### Vulcan Guns

**[CRONÓMETRO] 2**  ·  **[FLECHAS] 2**  ·  **[PUÑO / IMPACTO] 3**

**CRITICAL:** Roll 2 additional dice.

### Beam Saber

**[CRONÓMETRO] 3**  ·  **[FLECHAS] 1**  ·  **[PUÑO / IMPACTO] 6**

**AFTER ATTACK ROLL:** Deactivate all [Shield] Upgrades on the target.

**CRITICAL:** Damage +2.

## Habilidades especiales

### Frenzied Charge

**COMMAND   •   Energy 1**

**Texto de la carta:** *“Move 2. Beam Saber gains [Strength +1] this activation for each Garrison you've Rescued.”*

**Interpretación:** El Gundam puede moverse dos unidades. Su Beam Saber obtiene Strength +1 durante esta activación por cada Garrison que haya rescatado.

### Escape from Side 7

**RESPONSE**

**Texto de la carta:** *“After this unit Rescues a Garrison: Gain [Energy 1].”*

**Interpretación:** Cuando esta unidad rescata un Garrison, obtiene 1 Energy.

## Resumen táctico

> Unidad equilibrada que combina movilidad, combate cuerpo a cuerpo y rescate de Garrisons. Su Beam Saber puede desactivar mejoras defensivas del objetivo, y Frenzied Charge aumenta su Strength en función de los rescates realizados.

# GUNDAM VIDAR

**ASW-G-XX | Cold Justice | Gjallarhorn | ST01-006**

**HP 13**  ·  **VP 7**  ·  **TL 1**

**Personaje:** Vidar

**Código de carta:** ST01-006

## Descripción visual

El Gundam Vidar presenta una estética mecánica afilada y agresiva. Su armadura combina tonos azules intensos, azul oscuro, gris metálico y detalles negros. Tiene una silueta esbelta, con elementos alargados y afilados en espalda y hombros. La cabeza es angular y amenazante. La postura de combate muestra las armas preparadas y transmite velocidad, precisión y agresividad.

## Armamento principal

### Handguns

**[CRONÓMETRO] 3**  ·  **[FLECHAS] 2**  ·  **[PUÑO / IMPACTO] 3**

**CRITICAL — AFTER COMBAT DAMAGE:** Repeat this attack at Timeline 0 without this ability.

### Burst Saber

**[CRONÓMETRO] 4**  ·  **[FLECHAS] 1**  ·  **[PUÑO / IMPACTO] 8**

**CRITICAL:** Damage +2.

## Habilidades especiales

### Hunter's Edge

**COMMAND   •   Energy 1**

**Texto de la carta:** *“Push 2 an adjacent enemy and deal [Damage 1] to it.”*

**Interpretación:** Empuja dos unidades de distancia a un enemigo adyacente y le inflige 1 punto de daño.

### Alaya-Vijnana Type E System

**COMMAND**

**Texto de la carta:** *“If you control 2 or more Objectives, Move 2 and this unit gains [Strength +1] this activation.”*

**Interpretación:** Si controlas dos o más Objectives, la unidad puede moverse dos unidades y obtiene Strength +1 durante esta activación.

## Resumen táctico

> Unidad ofensiva equilibrada, capaz de repetir ataques y desplazar enemigos. Hunter’s Edge ejerce control sobre unidades cercanas; Alaya-Vijnana Type E System recompensa controlar dos o más Objectives.

# WING GUNDAM ZERO (EW)

**XXXG-00W0 | Wing of Destruction | G Team | ST01-002**

**HP 12**  ·  **VP 9**  ·  **TL 3**

**Personaje:** Heero Yuy

**Código de carta:** ST01-002

## Descripción visual

El Wing Gundam Zero (Endless Waltz) tiene una estética angelical. Su cuerpo es predominantemente blanco, con piezas azules, detalles dorados y elementos mecánicos en las extremidades. Su rasgo más reconocible son las enormes alas blancas que se abren detrás del cuerpo y se curvan como alas de ángel. La ilustración lo muestra en una pose elegante de combate, con las alas desplegadas y el cuerpo ligeramente inclinado.

## Armamento principal

### Beam Saber

**[CRONÓMETRO] 2**  ·  **[FLECHAS] 1**  ·  **[PUÑO / IMPACTO] 4**

**CRITICAL — AFTER COMBAT DAMAGE:** This unit Moves 2, ignoring Engagement.

### Twin Buster Rifle

**[CRONÓMETRO] 4**  ·  **[FLECHAS] SP**  ·  **[PUÑO / IMPACTO] 6**

**CRITICAL:** Damage +1 for each Critical rolled (max. +4).

Referencia visual adicional: junto a las estadísticas del Twin Buster Rifle aparece un pequeño esquema hexagonal rojo, con una agrupación de casillas alrededor de un centro.

## Habilidades especiales

### Full Power

**COMMAND   •   Energy 1**

**Texto de la carta:** *“This unit gains [Strength +3] this activation.”*

**Interpretación:** Esta unidad obtiene Strength +3 durante esta activación.

### Zero System

**ONGOING**

**Texto de la carta:** *“This unit's attacks count 7's and 8's as [Critical].”*

**Interpretación:** Los resultados de 7 y 8 en los ataques de esta unidad cuentan como Critical.

### Hover

**ONGOING**

**Texto de la carta:** *“This unit ignores terrain movement penalties.”*

**Interpretación:** Esta unidad ignora las penalizaciones de movimiento del terreno.

## Resumen táctico

> Unidad de alto valor estratégico, con potencia de fuego, movilidad y ventajas permanentes. El Twin Buster Rifle aumenta su daño mediante Critical; Zero System mejora los resultados críticos y Hover elimina penalizaciones de terreno.

# CHAR'S ZAKU II

**MS-06S | Fast Encounter | Zeon | ST01-004**

**HP 12**  ·  **VP 7**  ·  **TL 2**

**Personaje:** Char Aznable

**Código de carta:** ST01-004

## Descripción visual

El Zaku II de Char Aznable tiene una armadura roja rosada, con tonos granate y zonas oscuras. Es robusto, con cabeza redondeada y un único ojo central luminoso (mono-eye). Su diseño militar e industrial presenta placas superpuestas, hombros voluminosos y extremidades pesadas. En la ilustración aparece con un bazooka largo situado en diagonal sobre la parte superior del cuerpo.

## Armamento principal

### Heat Hawk

**[CRONÓMETRO] 2**  ·  **[FLECHAS] 1**  ·  **[PUÑO / IMPACTO] 4**

**CRITICAL — AFTER COMBAT DAMAGE:** [Fracture] the target.

### Zaku Bazooka

**[CRONÓMETRO] 4**  ·  **[FLECHAS] 4**  ·  **[PUÑO / IMPACTO] 7**

**AFTER COMBAT DAMAGE:** Make an additional Dash at Timeline 0.

**CRITICAL:** Damage +2.

## Habilidades especiales

### Checkmate

**COMMAND   •   Energy 1**

**Texto de la carta:** *“This unit's attacks gain [Accuracy +2] and [After Attack Roll] Destroy 1 Upgrade on the target.”*

**Interpretación:** Los ataques obtienen Accuracy +2. Además, después de la tirada de ataque, puede destruir una mejora del objetivo.

### Three-Times Faster

**ONGOING**

**Texto de la carta:** *“This unit Moves 1 additional hex when Dashing.”*

**Interpretación:** Esta unidad se mueve un hexágono adicional cuando realiza un Dash.

### Char Kick

**RESPONSE**

**Texto de la carta:** *“After this unit Dashes: It deals [Damage 1] to an adjacent enemy.”*

**Interpretación:** Después de realizar un Dash, inflige 1 punto de daño a un enemigo adyacente.

## Resumen táctico

> Unidad de gran movilidad, especializada en desplazamientos agresivos y ataques encadenados. Zaku Bazooka permite realizar un Dash adicional tras causar daño; Three-Times Faster aumenta la distancia de sus Dashes y Char Kick convierte el desplazamiento en daño.

# GUNDAM EPYON (EW)

**OZ-13MS | Crimson Cataclysm | White Fang / OZ | ST01-005**

**HP 15**  ·  **VP 9**  ·  **TL 3**

**Personaje:** Zechs Merquise

**Código de carta:** ST01-005

## Descripción visual

El Gundam Epyon tiene una armadura roja oscura y granate, con zonas negras y piezas angulosas. Su silueta es robusta y amenazante, con estructuras dorsales similares a alas y elementos puntiagudos. La ilustración lo muestra en una postura de combate imponente, con aspecto de mobile suit especializado en enfrentamientos directos.

## Armamento principal

### Heat Rod

**[CRONÓMETRO] 2**  ·  **[FLECHAS] 2**  ·  **[PUÑO / IMPACTO] 3**

**BEFORE ATTACK ROLL:** Pull 1 the target.

**CRITICAL:** [Disarm] the target.

### Beam Sword

**[CRONÓMETRO] 3**  ·  **[FLECHAS] 1**  ·  **[PUÑO / IMPACTO] 7**

**CRITICAL:** Damage +1.

## Habilidades especiales

### No Escape

**COMMAND   •   Energy 1**

**Texto de la carta:** *“[Slow] an enemy unit within [Range 2].”*

**Interpretación:** Aplica Slow a una unidad enemiga situada dentro de Range 2.

### Exploit Weakness

**ONGOING**

**Texto de la carta:** *“This unit's attacks gain [Strength +2] against enemies with status effects.”*

**Interpretación:** Los ataques de esta unidad obtienen Strength +2 contra enemigos que tengan efectos de estado.

### Hover

**ONGOING**

**Texto de la carta:** *“This unit ignores terrain movement penalties.”*

**Interpretación:** Esta unidad ignora las penalizaciones de movimiento del terreno.

## Resumen táctico

> Unidad especializada en controlar y castigar a enemigos debilitados. Heat Rod puede atraer objetivos y aplicar Disarm; No Escape ralentiza enemigos y Exploit Weakness aumenta el potencial ofensivo contra objetivos con efectos de estado.

# GUNDAM BARBATOS LUPUS REX

**ASW-G-08 | Final Stand | Tekkadan | ST01-003**

**HP 17**  ·  **VP 10**  ·  **TL 2**

**Personaje:** Mikazuki Augus

**Código de carta:** ST01-003

## Descripción visual

El Barbatos Lupus Rex tiene una apariencia extremadamente agresiva y salvaje. Combina placas blancas con zonas negras, azul oscuro, detalles rojos y elementos dorados o naranjas en la cabeza. Su cabeza presenta una cresta prominente; sus extremidades tienen formas afiladas y elementos similares a garras. La ilustración lo muestra en una postura ofensiva que recuerda a una bestia mecánica.

## Armamento principal

### Rex Claws

**[CRONÓMETRO] 2**  ·  **[FLECHAS] 1**  ·  **[PUÑO / IMPACTO] 3**

**CRITICAL:** [Slow] the target.

### Tail Blade

**[CRONÓMETRO] 4**  ·  **[FLECHAS] 2**  ·  **[PUÑO / IMPACTO] 7**

**BEFORE ATTACK ROLL:** Pull 1 the target.

**CRITICAL:** Damage +1.

## Habilidades especiales

### Annihilate

**COMMAND   •   Energy 1**

**Texto de la carta:** *“If this unit made a Tail Blade attack this activation, it makes an additional Rex Claws attack at Timeline 0.”*

**Interpretación:** Si esta unidad ha realizado un ataque con Tail Blade durante esta activación, realiza un ataque adicional con Rex Claws en Timeline 0.

### Alaya-Vijnana Exertion

**COMMAND**

**Texto de la carta:** *“Deal [Damage 3] to this unit. Move 2.”*

**Interpretación:** Inflige 3 puntos de daño a la propia unidad y después puede moverse dos unidades.

### Fight to the End

**ONGOING**

**Texto de la carta:** *“While this unit has 6 or more [Damage]: Its attacks gain [Strength +1]. 12 or more [Damage]: Its attacks gain an additional [Strength +1].”*

**Interpretación:** Con 6 o más puntos de daño acumulado, sus ataques obtienen Strength +1. Con 12 o más puntos de daño acumulado, obtiene un Strength +1 adicional (Strength +2 total).

## Resumen táctico

> Unidad de combate directo con el mayor HP de esta colección. Aplica Slow, atrae objetivos y encadena ataques. Fight to the End convierte el daño acumulado en fuerza ofensiva; Alaya-Vijnana Exertion sacrifica vida para ganar movilidad.

# PARTE II — TRANSFORMERS

Las siguientes seis cartas son diseños originales fan-made inspirados en la estructura y los arquetipos de las cartas Gundam. Las estadísticas y las habilidades no son oficiales ni pretenden reproducir reglas publicadas de Transformers.

## FACTION: AUTOBOTS

# OPTIMUS PRIME

**Autobot Leader | Prime Leader | Autobots**

**HP 16**  ·  **VP 9**  ·  **TL 2**

**Personaje:** Optimus Prime

## Descripción visual

Optimus Prime es un robot humanoide grande y robusto, con armadura principalmente roja y azul. El pecho presenta las ventanas azules de la cabina de un camión; hombros y brazos son predominantemente rojos, y las piernas combinan azul oscuro y metal. Su cabeza es plateada, con máscara facial y antenas laterales. Su silueta transmite liderazgo, resistencia y autoridad. Puede aparecer sujetando un rifle de energía y un hacha de energón.

## Armamento principal

### Ion Blaster

**[CRONÓMETRO] 3**  ·  **[FLECHAS] 2**  ·  **[PUÑO / IMPACTO] 5**

**CRITICAL — AFTER ATTACK ROLL:** Deactivate 1 [Shield] Upgrade on the target.

### Energon Axe

**[CRONÓMETRO] 3**  ·  **[FLECHAS] 1**  ·  **[PUÑO / IMPACTO] 7**

**CRITICAL:** Damage +2.

## Habilidades especiales

### Roll Out!

**COMMAND   •   Energy 1**

**Texto de la carta:** *“Move 2. This unit's Ion Blaster gains [Accuracy +1] this activation.”*

**Interpretación:** Optimus se mueve dos unidades y su Ion Blaster obtiene Accuracy +1 durante esta activación.

### Matrix of Leadership

**RESPONSE**

**Texto de la carta:** *“After an adjacent allied unit is targeted by an attack: This unit may become the target instead and gains [Shield 1] against that attack.”*

**Interpretación:** Cuando un aliado adyacente es objetivo de un ataque, Optimus puede convertirse en el objetivo en su lugar. Si lo hace, obtiene Shield 1 contra ese ataque.

## Resumen táctico

> Unidad de liderazgo equilibrada. No destaca por tener el mayor daño ni la mayor movilidad, pero ofrece protección a los aliados y mantiene una capacidad ofensiva considerable.

# BUMBLEBEE

**Scout | Recon Specialist | Autobots**

**HP 12**  ·  **VP 8**  ·  **TL 3**

**Personaje:** Bumblebee

## Descripción visual

Bumblebee es un robot humanoide de menor tamaño que Optimus Prime. Su armadura es amarilla, con detalles negros, grises y metálicos. La cabeza es compacta y tiene dos antenas que recuerdan a las partes laterales de un automóvil. Su cuerpo es ligero y aerodinámico. La ilustración debe mostrarlo inclinado hacia delante, listo para correr o disparar, transmitiendo velocidad, agilidad e infiltración.

## Armamento principal

### Twin Stingers

**[CRONÓMETRO] 2**  ·  **[FLECHAS] 3**  ·  **[PUÑO / IMPACTO] 3**

**CRITICAL:** [Slow] the target.

### Energon Blaster

**[CRONÓMETRO] 3**  ·  **[FLECHAS] 2**  ·  **[PUÑO / IMPACTO] 5**

**CRITICAL:** Damage +1.

## Habilidades especiales

### Hit and Run

**COMMAND   •   Energy 1**

**Texto de la carta:** *“Move 2. After this unit attacks this activation, it may Dash 1 at Timeline 0.”*

**Interpretación:** Bumblebee puede moverse dos unidades. Después de atacar durante esta activación, puede realizar un Dash adicional de una unidad en Timeline 0.

### Speedster

**ONGOING**

**Texto de la carta:** *“This unit Moves 1 additional hex when Dashing.”*

**Interpretación:** Bumblebee se desplaza un hexágono adicional cuando realiza un Dash.

## Resumen táctico

> Unidad extremadamente móvil, diseñada para capturar objetivos, flanquear enemigos y escapar de enfrentamientos desfavorables. Tiene resistencia y daño moderados, pero puede desplazarse repetidamente.

# GRIMLOCK

**Dinobot Leader | King of the Dinobots | Autobots**

**HP 18**  ·  **VP 9**  ·  **TL 2**

**Personaje:** Grimlock

## Descripción visual

Grimlock es un robot enorme, con armadura robusta y apariencia salvaje. Su cuerpo puede combinar tonos metálicos grises, dorados, verdes y rojos según la versión. La cabeza tiene mandíbula mecánica y estructura de dinosaurio; brazos grandes, garras y placas prominentes. Su forma alternativa es un tiranosaurio mecánico. La ilustración debe transmitir fuerza bruta y agresividad, por ejemplo rugiendo con las mandíbulas abiertas.

## Armamento principal

### Energon Sword

**[CRONÓMETRO] 2**  ·  **[FLECHAS] 1**  ·  **[PUÑO / IMPACTO] 7**

**CRITICAL:** Damage +2.

### Tail Sweep

**[CRONÓMETRO] 3**  ·  **[FLECHAS] 2**  ·  **[PUÑO / IMPACTO] 6**

**BEFORE ATTACK ROLL:** Push 1 the target.

## Habilidades especiales

### Dinobot Rampage

**COMMAND   •   Energy 1**

**Texto de la carta:** *“This unit takes [Damage 1]. Move 2. Its Energon Sword gains [Strength +2] this activation.”*

**Interpretación:** Grimlock recibe un punto de daño, puede moverse dos unidades y obtiene Strength +2 con su Energon Sword durante esta activación.

### King of the Dinobots

**ONGOING**

**Texto de la carta:** *“While this unit has 6 or more [Damage]: Its attacks gain [Strength +1]. 12 or more [Damage]: Its attacks gain an additional [Strength +1].”*

**Interpretación:** Con 6 o más puntos de daño acumulado, sus ataques obtienen Strength +1. Con 12 o más puntos de daño acumulado, obtiene Strength +1 adicional (Strength +2 total).

## Resumen táctico

> Principal combatiente pesado de los Autobots. Tiene mucha resistencia y daño elevado cuerpo a cuerpo, pero movilidad limitada. King of the Dinobots recompensa que permanezca combatiendo incluso cuando está gravemente herido.

## FACTION: DECEPTICONS

# MEGATRON

**Decepticon Commander | Tyrant of Cybertron | Decepticons**

**HP 16**  ·  **VP 10**  ·  **TL 3**

**Personaje:** Megatron

## Descripción visual

Megatron tiene una armadura predominantemente gris metálica, con zonas plateadas oscuras y detalles negros. Su cabeza es angular, con casco característico y expresión amenazante. El pecho es voluminoso y sus extremidades están protegidas por placas gruesas. Su arma más reconocible es el Fusion Cannon, un enorme cañón integrado en uno de sus brazos. También puede portar una espada, maza o arma de energón. Su postura transmite superioridad y brutalidad.

## Armamento principal

### Fusion Cannon

**[CRONÓMETRO] 4**  ·  **[FLECHAS] 3**  ·  **[PUÑO / IMPACTO] 8**

**CRITICAL:** Damage +2.

### Energon Flail

**[CRONÓMETRO] 3**  ·  **[FLECHAS] 1**  ·  **[PUÑO / IMPACTO] 7**

**BEFORE ATTACK ROLL:** Pull 1 the target.

**CRITICAL:** [Disarm] the target.

## Habilidades especiales

### Crush the Weak

**COMMAND   •   Energy 1**

**Texto de la carta:** *“Pull 1 an enemy within Range 2 and deal [Damage 1] to it. If the target has a status effect, this unit gains [Strength +2] this activation.”*

**Interpretación:** Atrae una unidad enemiga situada dentro de Range 2, le inflige 1 punto de daño y, si tiene algún efecto de estado, Megatron obtiene Strength +2 durante esta activación.

### Gladiator's Tyranny

**ONGOING**

**Texto de la carta:** *“This unit's attacks gain [Strength +2] against enemies with status effects.”*

**Interpretación:** Sus ataques obtienen Strength +2 contra enemigos afectados por estados.

## Resumen táctico

> Combatiente dominante, capaz de atraer enemigos, debilitarlos y castigarlos con ataques potentes. Sus habilidades recompensan atacar unidades previamente afectadas por estados.

# STARSCREAM

**Seeker Commander | Air Superiority | Decepticons**

**HP 12**  ·  **VP 9**  ·  **TL 3**

**Personaje:** Starscream

## Descripción visual

Starscream es un robot humanoide esbelto, con armadura gris y zonas rojas y azules. Su cabeza es puntiaguda, con una corona o cresta angular. Tiene grandes alas mecánicas en la espalda, con detalles rojos y azules, y piezas que recuerdan a motores y estabilizadores de un avión de combate. Su forma alternativa es un caza militar. La ilustración debe mostrarlo en una postura aérea, inclinado hacia delante y listo para disparar.

## Armamento principal

### Null Rays

**[CRONÓMETRO] 3**  ·  **[FLECHAS] 3**  ·  **[PUÑO / IMPACTO] 4**

**CRITICAL — AFTER COMBAT DAMAGE:** This unit Moves 2, ignoring Engagement.

### Cluster Missiles

**[CRONÓMETRO] 4**  ·  **[FLECHAS] SP**  ·  **[PUÑO / IMPACTO] 7**

**CRITICAL:** Damage +1 for each Critical rolled (max. +3).

## Habilidades especiales

### Jet Thrusters

**ONGOING**

**Texto de la carta:** *“This unit Moves 1 additional hex when Dashing.”*

**Interpretación:** Se mueve un hexágono adicional cuando realiza un Dash.

### Coward's Escape

**RESPONSE**

**Texto de la carta:** *“After this unit takes Combat Damage: It may Dash 1 at Timeline 0.”*

**Interpretación:** Después de recibir daño de combate, puede realizar un Dash de una unidad en Timeline 0.

## Resumen táctico

> Unidad aérea de gran movilidad. Puede atacar y retirarse rápidamente, evitando que los enemigos lo atrapen. Tiene resistencia reducida y depende de sus desplazamientos para hostigar desde posiciones ventajosas.

# SOUNDWAVE

**Communications Officer | Superior Intelligence | Decepticons**

**HP 14**  ·  **VP 9**  ·  **TL 1**

**Personaje:** Soundwave

## Descripción visual

Soundwave es un robot robusto, con armadura azul oscuro y detalles plateados, grises y negros. Su cabeza tiene una estructura rectangular y plana, con una pantalla facial oscura en lugar de rostro humanoide. El pecho presenta un compartimento donde almacena cassettes que pueden convertirse en robots independientes. Sus acompañantes visuales pueden ser Ravage, un robot felino negro y alargado, y Laserbeak, un robot volador con aspecto de ave mecánica. Su diseño transmite precisión, frialdad e inteligencia tecnológica.

## Armamento principal

### Sonic Cannon

**[CRONÓMETRO] 3**  ·  **[FLECHAS] 2**  ·  **[PUÑO / IMPACTO] 5**

**CRITICAL — AFTER ATTACK ROLL:** Deactivate 1 [Shield] Upgrade on the target.

### Concussion Blaster

**[CRONÓMETRO] 4**  ·  **[FLECHAS] 1**  ·  **[PUÑO / IMPACTO] 7**

**CRITICAL:** Damage +1.

## Habilidades especiales

### Cassette Deployment

**COMMAND   •   Energy 1**

**Texto de la carta:** *“Choose Laserbeak or Ravage and mark an enemy within Range 3. Laserbeak: This unit gains [Accuracy +2] against the marked target this activation. Ravage: The marked target gains [Slow] after this unit deals Combat Damage to it.”*

**Interpretación:** Soundwave elige un cassette y marca un enemigo dentro de Range 3. Laserbeak mejora Accuracy +2 contra el objetivo durante esta activación. Ravage aplica Slow al objetivo después de que Soundwave le inflija daño de combate. El cassette forma parte de la habilidad y no necesita ocupar una casilla como unidad independiente.

### Superior Intelligence

**ONGOING**

**Texto de la carta:** *“If you control 2 or more Objectives, this unit's attacks gain [Strength +1] against enemies with status effects.”*

**Interpretación:** Si Soundwave controla dos o más Objectives, sus ataques obtienen Strength +1 contra enemigos afectados por estados.

### Signal Jamming

**RESPONSE**

**Texto de la carta:** *“After an enemy within Range 2 attacks: Apply [Slow] to that enemy.”*

**Interpretación:** Cuando un enemigo dentro de Range 2 realiza un ataque, Soundwave puede ralentizarlo mediante interferencias.

**RESUMEN TÁCTICO:** Unidad de control y apoyo táctico. Puede ralentizar enemigos, mejorar sus ataques mediante cassettes y desorganizar formaciones rivales. No iguala la potencia de Megatron ni la movilidad de Starscream, pero aporta herramientas de control.

# PARTE III — COMPARATIVA Y ROLES

## Comparativa de estadísticas

| **Unidad** | **HP** | **VP** | **TL** |
| --- | --- | --- | --- |
| **RX-78-2 Gundam** | 15 | 8 | 2 |
| **Gundam Vidar** | 13 | 7 | 1 |
| **Wing Gundam Zero (EW)** | 12 | 9 | 3 |
| **Char's Zaku II** | 12 | 7 | 2 |
| **Gundam Epyon (EW)** | 15 | 9 | 3 |
| **Barbatos Lupus Rex** | 17 | 10 | 2 |

## Transformers — Autobots

| **Unidad** | **HP** | **VP** | **TL** |
| --- | --- | --- | --- |
| **Optimus Prime** | 16 | 9 | 2 |
| **Bumblebee** | 12 | 8 | 3 |
| **Grimlock** | 18 | 9 | 2 |

## Transformers — Decepticons

| **Unidad** | **HP** | **VP** | **TL** |
| --- | --- | --- | --- |
| **Megatron** | 16 | 10 | 3 |
| **Starscream** | 12 | 9 | 3 |
| **Soundwave** | 14 | 9 | 1 |

## Identidad táctica de cada facción

### Autobots

Los Autobots tienen una filosofía de combate basada en la cooperación y la resistencia. Optimus Prime protege y coordina al equipo; Bumblebee explora, captura objetivos y ejecuta ataques rápidos; Grimlock absorbe daño y domina los enfrentamientos cuerpo a cuerpo. La facción debe sentirse equilibrada, resistente y orientada a la cooperación.

### Decepticons

Los Decepticons tienen una filosofía de combate basada en la superioridad ofensiva y el control del enemigo. Megatron domina los enfrentamientos directos; Starscream utiliza su movilidad para hostigar y escapar; Soundwave desorganiza al enemigo mediante comunicaciones, interferencias y cassettes. La facción debe sentirse agresiva, oportunista y especializada en explotar debilidades rivales.

## Correspondencia de arquetipos Gundam → Transformers

| **Arquetipo Gundam** | **Transformers** | **Lógica de adaptación** |
| --- | --- | --- |
| **RX-78-2 Gundam** | Optimus Prime | Líder equilibrado, protección y versatilidad |
| **Char's Zaku II** | Bumblebee / Starscream | Movilidad, Dash, ataque y retirada |
| **Barbatos Lupus Rex** | Grimlock | Combate pesado y beneficios por daño acumulado |
| **Gundam Epyon** | Megatron | Duelista dominante y control de enemigos |
| **Gundam Vidar** | Soundwave | Control táctico; reinterpretado con cassettes |
| **Wing Gundam Zero (EW)** | Sin equivalente directo | Puede reservarse para una futura unidad aérea o de gran alcance |

# PARTE IV — PROMPT PARA OPENCODE

El siguiente prompt está preparado para copiarse en OpenCode junto con este documento. Su objetivo es que el agente estudie primero la arquitectura del proyecto Godot 4.7 y después adapte las doce unidades a los sistemas existentes, sin reescribir innecesariamente el combate.

```text
Utiliza este documento como referencia de diseño para trabajar con las cartas de Gundam y Transformers en mi proyecto de Godot 4.7.

Quiero que estudies e integres las unidades descritas en este documento, respetando la diferencia entre las cartas Gundam de referencia y las cartas Transformers fan-made.

UNIDADES:

GUNDAM:
- RX-78-2 Gundam
- Gundam Vidar
- Wing Gundam Zero (EW)
- Char's Zaku II
- Gundam Epyon (EW)
- Gundam Barbatos Lupus Rex

TRANSFORMERS — AUTOBOTS:
- Optimus Prime
- Bumblebee
- Grimlock

TRANSFORMERS — DECEPTICONS:
- Megatron
- Starscream
- Soundwave

INSTRUCCIONES DE ANÁLISIS:

1. Analiza la estructura completa del proyecto y localiza los scripts, recursos y datos relacionados con unidades, armas, habilidades, estados, movimiento, turnos, energía, objetivos y efectos de combate.
2. Identifica cómo se definen actualmente las estadísticas HP, VP y TL, así como los tres valores numéricos de cada arma.
3. Averigua cómo se implementan actualmente las habilidades COMMAND, RESPONSE, ONGOING y CRITICAL, y en qué momentos del flujo de combate se ejecutan.
4. Comprueba cómo se gestionan los efectos de estado, como Slow, Fracture y Disarm, además de Shield, Strength, Accuracy, Damage, Range, Dash, Move, Timeline y Engagement.
5. Comprueba cómo se representan los Garrisons, Objectives, Upgrades y otros elementos mencionados por las cartas.
6. No supongas el significado de una estadística o símbolo si el proyecto no lo define. Conserva los tres valores de las armas como datos separados hasta confirmar su uso en el código.
7. Detecta qué habilidades de las cartas ya pueden construirse con sistemas existentes y cuáles requieren lógica nueva.

INSTRUCCIONES DE IMPLEMENTACIÓN:

1. Adapta las unidades a la arquitectura existente del proyecto. No reescribas el sistema de combate si no es necesario.
2. Conserva las estadísticas HP, VP y TL y los tres valores de cada arma exactamente como aparecen en el documento.
3. Mantén separados los ataques, habilidades COMMAND, RESPONSE, ONGOING y efectos CRITICAL.
4. Respeta los momentos de activación de cada habilidad, especialmente BEFORE ATTACK ROLL, AFTER ATTACK ROLL y AFTER COMBAT DAMAGE.
5. No conviertas todas las unidades en personajes de daño elevado. Conserva sus diferencias tácticas.
6. Optimus Prime debe poder proteger a otros Autobots.
7. Bumblebee debe destacar por movilidad, captura de objetivos y retirada.
8. Grimlock debe destacar por combate pesado y beneficiarse de acumular daño.
9. Megatron debe destacar por potencia y control de enemigos.
10. Starscream debe destacar por movilidad, Dash y evasión.
11. Soundwave debe conservar su mecánica de cassettes, con Laserbeak y Ravage como opciones de apoyo.
12. Conserva los textos originales de las habilidades cuando sea posible y separa el texto descriptivo de la lógica ejecutable.
13. No inventes nuevos significados para los iconos estadísticos ni reglas que no aparezcan en las cartas.
14. No elimines ni modifiques habilidades existentes del proyecto sin justificarlo.
15. No cambies el comportamiento de las unidades actuales ni rompas la compatibilidad con los datos ya existentes.

PROCESO DE TRABAJO:

FASE 1 — AUDITORÍA:
- Inspecciona los archivos relevantes.
- Explica cómo se relacionan los scripts y recursos.
- Presenta una lista de los archivos que habría que crear o modificar.
- Señala incompatibilidades entre las cartas y los sistemas actuales.
- No modifiques nada todavía.

FASE 2 — PLAN:
- Propón una implementación concreta y mínima.
- Explica cómo se implementará cada habilidad nueva.
- Identifica qué habilidades pueden reutilizar código existente.
- Espera mi aprobación antes de hacer cambios.

FASE 3 — IMPLEMENTACIÓN:
- Implementa las unidades y habilidades aprobadas.
- Mantén el código compatible con GDScript de Godot 4.7.
- Evita asignaciones incompatibles entre Array y Array[Tipo], comprobando siempre los tipos de retorno.
- No introduzcas dependencias innecesarias.
- Comenta únicamente la lógica que necesite explicación.

FASE 4 — VERIFICACIÓN:
- Revisa los errores de sintaxis y tipos.
- Comprueba las referencias a recursos y rutas res://.
- Comprueba que las habilidades se disparan en el momento correcto.
- Comprueba que las unidades pueden seleccionarse, moverse, atacar y recibir efectos.
- Verifica que las unidades existentes siguen funcionando.
- Informa de los archivos modificados y de cualquier funcionalidad que no haya podido probarse.

IMPORTANTE:
No empieces modificando archivos. Primero realiza la auditoría y presenta el plan. No inventes APIs, propiedades, clases o funciones que no existan sin comprobar antes la estructura del proyecto.
```

# Notas de diseño y cautelas

1. Las seis cartas Gundam son una transcripción textual de las imágenes facilitadas. Los nombres de las habilidades, estadísticas y efectos se han mantenido en inglés para que coincidan con las cartas.

2. Las seis cartas Transformers son diseños fan-made propuestos durante la conversación. Sus cifras, nombres de habilidades y efectos son material de prototipado, no datos oficiales.

3. En las cartas Gundam, el significado exacto de los tres iconos numéricos de cada arma no se ha inferido. Se han transcrito sus valores y descrito sus símbolos visuales.

4. Antes de implementar cualquier regla, el agente debe contrastarla con las clases y sistemas reales del proyecto. El texto de una carta no garantiza que exista ya una mecánica equivalente en el código.

5. Soundwave utiliza Laserbeak y Ravage como opciones representadas dentro de Cassette Deployment. Esta propuesta no define todavía unidades independientes para ellos.

6. La equivalencia de arquetipos es orientativa: Char’s Zaku II se relaciona con Bumblebee/Starscream por movilidad, Megatron con Epyon por control y dominio del combate, y Soundwave con Vidar solo como adaptación funcional de control táctico.
