extends Resource
class_name UnitData

## Datos estáticos de una unidad (carta de unidad / "Unit Card").
## Se usa como plantilla para instanciar nodos Unit en escena.
## Cuando lleguen las cartas reales de Transformers/Gundam, basta con crear
## archivos .tres con este recurso o cargarlos desde JSON/CSV.

@export var unit_id: String = ""
@export var display_name: String = "Unidad"
@export var faction: int = 0  # 0 = Autobots, 1 = Decepticons (ver GameSettings.Faction)
@export var signature_tag: String = ""
@export var traits: Array[String] = []

@export var hp_max: int = 10
@export var vp_value: int = 5
@export var timeline_start: int = 2

## Armas (WeaponData): los tres valores icónicos vienen de la carta.
## Habilidades (COMMAND/RESPONSE/ONGOING): textos pendientes de implementación.
@export var weapons: Array[WeaponData] = []
@export var abilities: Array[String] = []

func _init(p_unit_id: String = "", p_display_name: String = "Unidad",
           p_faction: int = 0, p_hp_max: int = 10, p_vp_value: int = 5,
           p_timeline_start: int = 2) -> void:
	unit_id = p_unit_id
	display_name = p_display_name
	faction = p_faction
	hp_max = p_hp_max
	vp_value = p_vp_value
	timeline_start = p_timeline_start

func get_summary() -> String:
	return "[%s] %s (HP %d, VP %d, TL start %d)" % [
		unit_id, display_name, hp_max, vp_value, timeline_start
	]
