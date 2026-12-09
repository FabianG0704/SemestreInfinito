class_name EnemyNetNode
extends Enemy
## "Nodo de red": dispositivo (router) que invoca El Nodo Maestro. No se
## mueve ni hace daño por contacto, pero sostiene los rayos y las rutas del
## jefe, y mientras quede alguno en pie el jefe recibe la mitad de daño
## (cortafuegos). Se puede destruir.
## Fase 7B: dispara hacia ti cada pocos segundos. Antes de disparar, sus luces
## se quedan encendidas en rojo (aviso).

## Segundos entre disparos (0 = no dispara).
@export var shot_interval: float = 3.2
@export var shot_warning: float = 0.5
@export var shot_speed: float = 95.0

var _blink: float = 0.0
var _shot_left: float = 0.0
var shots_fired: int = 0

@onready var lights: Node2D = $Visual/Lights


func _desired_velocity(_delta: float) -> Vector2:
	return Vector2.ZERO


func _on_activated() -> void:
	_shot_left = shot_interval * rng.randf_range(0.6, 1.0)  # no todos a la vez


func _behaviour_process(delta: float) -> void:
	_blink += delta
	lights.visible = int(_blink * 4.0) % 2 == 0
	lights.modulate = Color.WHITE
	if shot_interval <= 0.0 or not is_instance_valid(target):
		return
	_shot_left -= delta
	if _shot_left <= shot_warning:
		lights.visible = true  # aviso: luces fijas en rojo
		lights.modulate = Color(2.0, 0.4, 0.4)
	if _shot_left <= 0.0:
		_shot_left = shot_interval
		shots_fired += 1
		fire_projectile(direction_to_target(), shot_speed)
