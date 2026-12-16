extends Resource
class_name WeaponData

## Datos estáticos de un arma (extraídos de las cartas).
## Los tres valores icónicos se conservan TAL CUAL vienen en la carta:
##   cronometro   -> coste en Timeline (TL) al usar el arma
##   flechas      -> rango máximo en hexágonos
##   punio_impacto -> fuerza (número de dados de ataque)
## critical_text conserva el texto original del crítico (aún sin lógica asociada).

@export var weapon_id: String = ""
@export var display_name: String = "Arma"
@export var cronometro: int = 0
@export var flechas: int = 1
## Algunas cartas usan valores no numéricos (p.ej. "SP" en [FLECHAS]).
## Se conserva el texto crudo; el sistema no inventa su mecánica.
## Mientras flechas_text no esté vacío, el arma no es seleccionable para atacar.
@export var flechas_text: String = ""
@export var punio_impacto: int = 1
@export var critical_text: String = ""

func get_summary() -> String:
	var range_text := flechas_text if flechas_text != "" else "%d hex" % flechas
	return "%s (Rango %s | Fuerza %d dados | Coste TL %d)" % [
		display_name, range_text, punio_impacto, cronometro
	]