class_name EnemyDeadline
extends Enemy
## "Fecha límite": reloj que se acerca despacio. Cuando está cerca (o pasa
## demasiado tiempo) inicia una cuenta regresiva visible y explota.

const EXPLOSION := preload("res://scenes/effects/explosion.tscn")

@export var trigger_distance: float = 64.0
@export var max_wander_time: float = 7.0
@export var countdown_time: float = 1.5
## Mayor que trigger_distance: si te quedas quieto, te alcanza. Hay que alejarse.
@export var explosion_radius: float = 80.0
@export var explosion_damage: int = 2

var is_counting: bool = false
var _countdown_left: float = 0.0
var _alive_time: float = 0.0

@onready var countdown_label: Label = $CountdownLabel


func _ready() -> void:
	super._ready()
	countdown_label.visible = false


func _desired_velocity(delta: float) -> Vector2:
	if is_counting:
		return Vector2.ZERO
	return super._desired_velocity(delta)


func _behaviour_process(delta: float) -> void:
	_alive_time += delta
	if not is_counting:
		if distance_to_target() <= trigger_distance or _alive_time >= max_wander_time:
			is_counting = true
			_countdown_left = countdown_time
			countdown_label.visible = true
		return
	_countdown_left -= delta
	countdown_label.text = "%d" % ceili(_countdown_left)
	# Señal visual: parpadeo rojo cada vez más rápido.
	var speed := lerpf(6.0, 20.0, 1.0 - _countdown_left / countdown_time)
	visual.modulate = Color(2.0, 0.5, 0.5) if int(_countdown_left * speed) % 2 == 0 else Color.WHITE
	if _countdown_left <= 0.0:
		_explode()


func _explode() -> void:
	var boom: Explosion = EXPLOSION.instantiate()
	boom.radius = explosion_radius
	boom.position = position
	spawn_requested.emit(boom)
	if distance_to_target() <= explosion_radius and target.has_method("take_hit"):
		target.take_hit(explosion_damage, direction_to_target())
	die()
