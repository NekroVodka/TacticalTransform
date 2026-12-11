# Gundam Assemble — Tactics Cards

> **Tipo de documento:** referencia estructurada de cartas de táctica  
> **Fuente:** `TACTICS CARD.txt` proporcionado por el usuario  
> **Idioma de las cartas:** inglés (texto de efectos conservado)  
> **Alcance:** este documento organiza las 15 cartas presentes en el archivo fuente. No añade reglas que no aparezcan en él.

## Cómo interpretar este documento

- Cada encabezado de segundo nivel representa una carta independiente.
- **Effect Type** indica si la carta es `Command` o `Response`.
- **Signature Tag**, **Trait** y **Critical** se conservan como campos separados.
- El guion (`—`) indica que el archivo fuente no proporciona ningún valor para ese campo.
- Los términos entre corchetes, como `[Timeline 0]`, `[Damage +1]` o `[Strength]`, se mantienen literalmente porque pueden ser términos reglamentarios del juego.
- Los efectos se reproducen en inglés para evitar alterar su significado mecánico mediante una traducción.

## Índice de cartas

| # | Carta | Effect Type | Signature Tag |
|---:|---|---|---|
| 1 | Strikethrough | Response | — |
| 2 | Neutralize | Response | — |
| 3 | Limiter Release | Response | — |
| 4 | Renewed Power | Command | — |
| 5 | Ghost Step | Command | — |
| 6 | Armor Upgrade | Command | — |
| 7 | Crimson Execution | Command | Fast Encounter |
| 8 | Quick Block | Response | — |
| 9 | Breaking Blow | Response | — |
| 10 | Thrust Boosters | Command | — |
| 11 | Hero's Might | Command | — |
| 12 | Field Engineers | Command | — |
| 13 | Armor Shatter | Command | — |
| 14 | Iron-Blooded Tenacity | Response | Final Stand |
| 15 | Sacrificial Overload | Response | Wing of Destruction |

---

## 1. Strikethrough

- **Effect Type:** Response
- **Signature Tag:** —
- **Trait:** —
- **Effect:** `[After Attack Roll]` This attack deals `[Damage +1]`.
- **Critical:** —

## 2. Neutralize

- **Effect Type:** Response
- **Signature Tag:** —
- **Trait:** —
- **Effect:** `[Before Attack Roll]` A defender is dealt `[Damage -2]` this attack and destroys 1 Upgrade on the attacker.
- **Critical:** —

## 3. Limiter Release

- **Effect Type:** Response
- **Signature Tag:** —
- **Trait:** —
- **Effect:** `[Before Attack Roll]` The attacker gains `[Strength +3]` this attack.
- **Critical:** —

## 4. Renewed Power

- **Effect Type:** Command
- **Signature Tag:** —
- **Trait:** —
- **Effect:** Your active unit gains 1 `[Strength]` Upgrade.
- **Critical:** —

## 5. Ghost Step

- **Effect Type:** Command
- **Signature Tag:** —
- **Trait:** —
- **Effect:** Your active unit Moves 2.
- **Critical:** —

## 6. Armor Upgrade

- **Effect Type:** Command
- **Signature Tag:** —
- **Trait:** —
- **Effect:** Your active unit gains 1 `[Shield]` Upgrade.
- **Critical:** —

## 7. Crimson Execution

- **Effect Type:** Command
- **Signature Tag:** Fast Encounter
- **Trait:** —
- **Effect:** Char's Zaku II makes an additional Dash at `[Timeline 0]`. Then, it makes an additional Heat Hawk attack at `[Timeline 0]`.
- **Critical:** —

## 8. Quick Block

- **Effect Type:** Response
- **Signature Tag:** —
- **Trait:** —
- **Effect:** `[After Attack Roll]` A defender is dealt `[Damage -3]` this attack.
- **Critical:** —

## 9. Breaking Blow

- **Effect Type:** Response
- **Signature Tag:** —
- **Trait:** —
- **Effect:** `[Before Attack Roll]` The attacker gains `[Strength +2]` this attack. Destroy 1 Upgrade on each of the targets.
- **Critical:** —

## 10. Thrust Boosters

- **Effect Type:** Command
- **Signature Tag:** —
- **Trait:** —
- **Effect:** Your active unit gains 1 `[Speed]` Upgrade.
- **Critical:** —

## 11. Hero's Might

- **Effect Type:** Command
- **Signature Tag:** —
- **Trait:** —
- **Effect:** If you've Rescued 3 or more Garrisons, your active unit gains `[Energy 2]`.
- **Critical:** —

## 12. Field Engineers

- **Effect Type:** Command
- **Signature Tag:** —
- **Trait:** —
- **Effect:** Your active unit Repairs `[Damage 4]`.
- **Critical:** —

## 13. Armor Shatter

- **Effect Type:** Command
- **Signature Tag:** —
- **Trait:** —
- **Effect:** Your active unit `[Fractures]` an adjacent enemy unit.
- **Critical:** —

## 14. Iron-Blooded Tenacity

- **Effect Type:** Response
- **Signature Tag:** Final Stand
- **Trait:** —
- **Effect:** When Gundam Barbatos Lupus Rex would be defeated: Set its HP to 1 instead. It Moves 2 and makes a Rex Claws attack at `[Timeline 0]`.
- **Critical:** —

## 15. Sacrificial Overload

- **Effect Type:** Response
- **Signature Tag:** Wing of Destruction
- **Trait:** —
- **Effect:** `[After Combat Damage]` If Wing Gundam Zero attacked, deal `[Damage 2]` to it and to each target.
- **Critical:** —

---

## Resumen estructural

- **Total de cartas:** 15
- **Command:** 8
- **Response:** 7
- **Cartas con Signature Tag:** 3
  - Crimson Execution — `Fast Encounter`
  - Iron-Blooded Tenacity — `Final Stand`
  - Sacrificial Overload — `Wing of Destruction`
- **Cartas con Trait indicado:** 0
- **Cartas con Critical indicado:** 0

## Límites de la fuente

El archivo fuente no incluye imágenes de las cartas, costes, restricciones de uso, frecuencia de inclusión en mazos ni reglas generales para jugar o responder con cartas. Tampoco define aquí los términos reglamentarios que aparecen entre corchetes. Para implementar o adaptar estas cartas en un videojuego, la IA debe consultar el reglamento principal y las reglas de construcción de mazos antes de inferir esos detalles.
