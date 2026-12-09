class_name ElDeRojo
extends Area2D
## El de Rojo (GDD 8): estudiante ficticio, carismático y amistoso, con
## camiseta roja. No es jugable, ni enemigo, ni jefe, ni obligatorio.
## Aparece pocas veces. Al acercarte conversa y, a veces, regala algo
## (un café o unos créditos). Recuerda los reinicios, pero nunca explica por qué.

signal talked(gift: Gift, line: String)

## Fase 8A: se llama Felipe Portilla; en los juegos usa el usuario Porti_lla.
const FULL_NAME := "Felipe Portilla"
const DISPLAY_NAME := "Porti_lla"
## La primera vez que lo ves (en todos tus semestres) se presenta.
const INTRO_LINE := "¡Quiubo! Me dicen Porti. Bueno, Porti_lla, con guion bajo. Mi nombre completo se borró de las listas hace varios semestres; el usuario sí quedó."

enum Gift { NONE, COFFEE, CREDITS }

const LINES: Array[String] = [
	"¿También estás viendo esa materia? Uy, hermano...",
	"Yo conozco a alguien que la pasó. Creo.",
	"Eso está fácil, lo difícil es lo que viene.",
	"Yo solo vine a saludar.",
]
## Frases cuando ya se vieron en otro semestre (recuerda los reinicios).
const REMEMBER_LINES: Array[String] = [
	"¿Otra vez por aquí? Si nos vimos hace un semestre.",
	"Tranqui, parcero. Todavía puedes cancelar.",
]
const CREDITS_GIFT := 3

var gift: Gift = Gift.NONE
var line: String = ""
var has_talked: bool = false
var _time: float = 0.0

@onready var bubble: Label = $Bubble
@onready var visual: Node2D = $Visual


## Decide qué dirá y qué regalará (con el generador de la sala).
func choose(rng: RandomNumberGenerator, remembers: bool) -> void:
	var pool: Array[String] = []
	pool.assign(REMEMBER_LINES if remembers else LINES)
	line = pool[rng.randi_range(0, pool.size() - 1)]
	var roll := rng.randf()
	gift = Gift.COFFEE if roll < 0.4 else (Gift.CREDITS if roll < 0.75 else Gift.NONE)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# Fase 8A: lo que dice sale en la caja de diálogo; encima solo su usuario.
	bubble.text = DISPLAY_NAME
	bubble.visible = true


func _process(delta: float) -> void:
	_time += delta
	visual.position.y = absf(sin(_time * 2.5)) * -1.5  # se balancea tranquilo


func _on_body_entered(body: Node2D) -> void:
	if has_talked or not body is Player:
		return
	has_talked = true
	var art := get_node_or_null("Visual/Art") as FrameAnim
	if art:
		art.fps = 0.0
		art.frame = 2  # saluda con la mano
	var player := body as Player
	var text := line
	match gift:
		Gift.COFFEE:
			if player.health.current_health < player.health.max_health:
				player.health.heal(1)
				text += "\nToma, un tinto. Te hace falta."
			else:
				player.credits += 2
				player.credits_changed.emit(player.credits)
				text += "\nToma, para las fotocopias."
		Gift.CREDITS:
			player.credits += CREDITS_GIFT
			player.credits_changed.emit(player.credits)
			text += "\nToma, para las fotocopias."
	talked.emit(gift, text)
