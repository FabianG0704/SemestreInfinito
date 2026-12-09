class_name CancelWindow
extends Area2D
## Fase 7B: «Ventanilla de cancelaciones», escondida en una sala secreta.
## Solo atiende a quien ya leyó el informe del bucle (final alternativo, GDD 2).
## Fase 8A: con E se abre una caja de diálogo que pregunta si firmas
## (la partida la muestra y, si eliges «Firmar», llama a confirm()).

## El jugador pulsó E: la partida debe preguntar.
signal opened
signal cancel_confirmed

var asked: bool = false
var _player_inside: Player = null

@onready var bubble: RichTextLabel = $Bubble


func _ready() -> void:
	add_to_group("interactable")
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0.88)
	box.border_color = Color(1, 1, 1)
	box.set_border_width_all(1)
	box.content_margin_left = 5
	box.content_margin_right = 5
	box.content_margin_top = 2
	box.content_margin_bottom = 3
	bubble.add_theme_stylebox_override("normal", box)
	bubble.text = "[center]%s[/center]" % KeyCaps.bbcode("{e} Ventanilla de cancelaciones")
	body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			_player_inside = body
			bubble.visible = true)
	body_exited.connect(func(body: Node2D) -> void:
		if body == _player_inside:
			_player_inside = null
			asked = false
			bubble.visible = false)
	bubble.visible = false


func can_interact(player: Player) -> bool:
	return _player_inside == player


func interact(_player: Player) -> bool:
	asked = true
	opened.emit()
	return true


## Se eligió «Firmar» en la pregunta.
func confirm() -> void:
	cancel_confirmed.emit()
