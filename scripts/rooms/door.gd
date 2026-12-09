class_name Door
extends StaticBody2D
## Puerta de habitación. Cerrada: bloquea el paso. Abierta: el jugador puede
## cruzarla y se emite player_exited (la sala decide a dónde lleva).

signal player_exited

@export var starts_open: bool = false

@onready var blocker: CollisionShape2D = $CollisionShape2D
@onready var closed_visual: Node2D = $ClosedVisual
@onready var open_visual: Node2D = $OpenVisual
@onready var exit_area: Area2D = $ExitArea

var is_open: bool = false


func _ready() -> void:
	exit_area.body_entered.connect(_on_exit_area_body_entered)
	set_open(starts_open)


func set_open(value: bool) -> void:
	is_open = value
	# set_deferred: puede llamarse dentro de un callback de física.
	blocker.set_deferred("disabled", is_open)
	closed_visual.visible = not is_open
	open_visual.visible = is_open


## Estilo de la puerta que lleva al aula de parciales (marco dorado).
func set_boss_style() -> void:
	closed_visual.modulate = Color(1.6, 1.3, 0.4)
	open_visual.modulate = Color(1.6, 1.3, 0.4)


func _on_exit_area_body_entered(body: Node2D) -> void:
	if is_open and body is Player:
		player_exited.emit()
