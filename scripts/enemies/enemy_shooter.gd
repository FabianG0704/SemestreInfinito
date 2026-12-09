class_name EnemyShooter
extends Enemy
## "Estrés": sombra que mantiene la distancia y dispara ráfagas en varias
## direcciones. Antes de cada ráfaga se infla y se pone roja (aviso).
## Patrón: cada ráfaga gira medio paso respecto a la anterior.

@export var preferred_distance: float = 130.0
@export var attack_interval: float = 2.2
@export var telegraph_time: float = 0.5
@export var bullets_per_burst: int = 8
@export var bullet_speed: float = 100.0

var bursts_fired: int = 0
var _attack_left: float = 0.0
var _telegraphing: bool = false


func _on_activated() -> void:
	_attack_left = attack_interval * rng.randf_range(0.5, 1.0)


func _desired_velocity(_delta: float) -> Vector2:
	if _telegraphing:
		return Vector2.ZERO
	var to_target := direction_to_target()
	var dist := distance_to_target()
	if dist < preferred_distance - 20.0:
		return -to_target * move_speed
	if dist > preferred_distance + 40.0:
		return path_to_target() * move_speed
	return to_target.orthogonal() * move_speed * 0.5  # rodea al jugador


func _behaviour_process(delta: float) -> void:
	_attack_left -= delta
	if not _telegraphing and _attack_left <= telegraph_time:
		_telegraphing = true
	if _telegraphing:
		var t := 1.0 - clampf(_attack_left / telegraph_time, 0.0, 1.0)
		visual.scale = Vector2.ONE * (1.0 + 0.35 * t)
		visual.modulate = Color(1.0 + t, 1.0 - 0.5 * t, 1.0 - 0.5 * t, visual.modulate.a)
	if _attack_left <= 0.0:
		_fire_burst()
		_telegraphing = false
		visual.scale = Vector2.ONE
		visual.modulate = Color.WHITE
		_attack_left = attack_interval


func _fire_burst() -> void:
	var offset := (PI / bullets_per_burst) * (bursts_fired % 2)
	for i in bullets_per_burst:
		fire_projectile(Vector2.RIGHT.rotated(offset + TAU * i / bullets_per_burst), bullet_speed)
	bursts_fired += 1
