extends Resource
class_name TacticsCardData

## Carta de táctica. Datos de `IdeaBase/RefTacticsCards/TACTICS_CARDS_IA.md`
## (15 cartas; efectos conservados en inglés tal cual vienen en la fuente).
##
## MODELO DE CARTAS (regla del proyecto, del usuario):
## - Command y Response: GRATIS (0 TL) y SIN límite de usos -> no salen de la mano.
## - Attack: coste de TL impreso + UN SOLO uso (se añadirán cuando lleguen sus
##   datos: Epic Shot / War Edge / Claiming Vengeance, ahora solo como imagen).
## Nota: el manual limita a 1 carta por activación; el prototipo sigue la regla
## del usuario para Command/Response (documentado en BITACORA.md).
##
## effect_kind (máquina) para las Command implementadas:
##   repair / upgrade_shield / upgrade_speed / upgrade_strength / energy
## Las Response (ventanas de combate) llegan en el núcleo D-2.

@export var card_id: String = ""
@export var display_name: String = "Card"
@export var effect_type: String = "command"  # "command" | "response"
## Ventana de respuesta: "" (command) / before_attack_roll / after_attack_roll / after_combat_damage
@export var window: String = ""
@export var effect_text: String = ""  # texto original de la carta (inglés)
@export var effect_kind: String = ""  # repair | upgrade_shield | upgrade_speed | upgrade_strength | energy | (D-2: damage_mod / strength_mod)
@export var amount: int = 0
## Condición opcional (Hero's Might: requiere 3+ Garrisons rescatados).
@export var condition_rescues: int = 0
@export var signature_tag: String = ""  # si no está vacío, solo con esa unidad

## Texto corto para el botón de la mano.
func get_short_text() -> String:
	var kind := effect_kind
	var short := ""
	if kind == "repair":
		short = "Repara %d daño" % amount
	elif kind == "upgrade_shield":
		short = "+1 Shield Upgrade"
	elif kind == "upgrade_speed":
		short = "+1 Speed Upgrade"
	elif kind == "upgrade_strength":
		short = "+1 Strength Upgrade"
	elif kind == "energy":
		short = "+%d Energy" % amount
	else:
		short = "efecto pendiente"
	var tag := "Command" if effect_type == "command" else "Response"
	return "%s [%s] %s" % [display_name, tag, short]


## Base de datos: las 12 cartas NO signature de la referencia (las 3 restantes
## son de unidades específicas que no están en la build 1.0 del prototipo).
static func get_card(card_id: String) -> TacticsCardData:
	return build_database().get(card_id, null)

static func build_database() -> Dictionary:
	var cards := {}
	# 1. Strikethrough — Response [After Attack Roll]: Damage +1
	var c := TacticsCardData.new()
	c.card_id = "strikethrough"; c.display_name = "Strikethrough"
	c.effect_type = "response"; c.window = "after_attack_roll"; c.effect_kind = "damage_mod"; c.amount = 1
	c.effect_text = "[After Attack Roll] This attack deals [Damage +1]."
	cards["strikethrough"] = c
	# 2. Neutralize — Response [Before Attack Roll]: Damage -2 + destruir 1 mejora
	c = TacticsCardData.new()
	c.card_id = "neutralize"; c.display_name = "Neutralize"
	c.effect_type = "response"; c.window = "before_attack_roll"; c.effect_kind = "damage_mod"; c.amount = -2
	c.effect_text = "[Before Attack Roll] A defender is dealt [Damage -2] this attack and destroys 1 Upgrade on the attacker."
	cards["neutralize"] = c
	# 3. Limiter Release — Response [Before Attack Roll]: Strength +3
	c = TacticsCardData.new()
	c.card_id = "limiter_release"; c.display_name = "Limiter Release"
	c.effect_type = "response"; c.window = "before_attack_roll"; c.effect_kind = "strength_mod"; c.amount = 3
	c.effect_text = "[Before Attack Roll] The attacker gains [Strength +3] this attack."
	cards["limiter_release"] = c
	# 4. Renewed Power — Command: +1 Strength Upgrade
	c = TacticsCardData.new()
	c.card_id = "renewed_power"; c.display_name = "Renewed Power"
	c.effect_type = "command"; c.effect_kind = "upgrade_strength"; c.amount = 1
	c.effect_text = "Your active unit gains 1 [Strength] Upgrade."
	cards["renewed_power"] = c
	# 5. Ghost Step — Command: tu unidad activa se mueve 2 (D-1: requiere selector de destino)
	c = TacticsCardData.new()
	c.card_id = "ghost_step"; c.display_name = "Ghost Step"
	c.effect_type = "command"; c.effect_kind = "move"; c.amount = 2
	c.effect_text = "Your active unit Moves 2."
	cards["ghost_step"] = c
	# 6. Armor Upgrade — Command: +1 Shield Upgrade
	c = TacticsCardData.new()
	c.card_id = "armor_upgrade"; c.display_name = "Armor Upgrade"
	c.effect_type = "command"; c.effect_kind = "upgrade_shield"; c.amount = 1
	c.effect_text = "Your active unit gains 1 [Shield] Upgrade."
	cards["armor_upgrade"] = c
	# 8. Quick Block — Response [After Attack Roll]: Damage -3 al defensor
	c = TacticsCardData.new()
	c.card_id = "quick_block"; c.display_name = "Quick Block"
	c.effect_type = "response"; c.window = "after_attack_roll"; c.effect_kind = "damage_mod"; c.amount = -3
	c.effect_text = "[After Attack Roll] A defender is dealt [Damage -3] this attack."
	cards["quick_block"] = c
	# 9. Breaking Blow — Response [Before Attack Roll]: Strength +2 + destruir 1 mejora a cada objetivo
	c = TacticsCardData.new()
	c.card_id = "breaking_blow"; c.display_name = "Breaking Blow"
	c.effect_type = "response"; c.window = "before_attack_roll"; c.effect_kind = "strength_mod"; c.amount = 2
	c.effect_text = "[Before Attack Roll] The attacker gains [Strength +2] this attack. Destroy 1 Upgrade on each of the targets."
	cards["breaking_blow"] = c
	# 10. Thrust Boosters — Command: +1 Speed Upgrade
	c = TacticsCardData.new()
	c.card_id = "thrust_boosters"; c.display_name = "Thrust Boosters"
	c.effect_type = "command"; c.effect_kind = "upgrade_speed"; c.amount = 1
	c.effect_text = "Your active unit gains 1 [Speed] Upgrade."
	cards["thrust_boosters"] = c
	# 11. Hero's Might — Command: +2 Energy si has rescatado 3+ Garrisons
	c = TacticsCardData.new()
	c.card_id = "heros_might"; c.display_name = "Hero's Might"
	c.effect_type = "command"; c.effect_kind = "energy"; c.amount = 2; c.condition_rescues = 3
	c.effect_text = "If you've Rescued 3 or more Garrisons, your active unit gains [Energy 2]."
	cards["heros_might"] = c
	# 12. Field Engineers — Command: repara 4 de daño
	c = TacticsCardData.new()
	c.card_id = "field_engineers"; c.display_name = "Field Engineers"
	c.effect_type = "command"; c.effect_kind = "repair"; c.amount = 4
	c.effect_text = "Your active unit Repairs [Damage 4]."
	cards["field_engineers"] = c
	# 13. Armor Shatter — Command: [Fractures] a un enemigo adyacente (requiere estados: D-3)
	c = TacticsCardData.new()
	c.card_id = "armor_shatter"; c.display_name = "Armor Shatter"
	c.effect_type = "command"; c.effect_kind = "fracture"; c.amount = 0
	c.effect_text = "Your active unit [Fractures] an adjacent enemy unit."
	cards["armor_shatter"] = c
	return cards