class_name EnemyCorruptData
extends Enemy
## "Dato corrupto" (Bases de Datos, GDD 9): un bloque de datos dañado que se
## desliza en diagonal y rebota contra paredes y pupitres. Cada cierto tiempo
## se "corrompe": se detiene parpadeando y cambia de rumbo hacia ti.
## Resistente pero predecible.
## Fase 7B (más amenaza): más rápido y, al terminar de corromperse, dispara
## 4 fragmentos en diagonal (en X) antes de salir hacia ti.

@export var glitch_every: float = 3.0
@export var glitch_time: float = 0.6
## Fragmentos en X al terminar la corrupción (0 = ninguno).
@export var shard_count: int = 4
@export var shard_speed: float = 95.0

var bounces: int = 0
var is_glitching: bool = false
var _dir: Vector2 = Vector2(1, 1).normalized()
var _glitch_cd: float = 0.0
var _glitch_left: float = 0.0


func _on_activated() -> void:
	_dir = Vector2(1.0 if rng.randf() < 0.5 else -1.0, 1.0 if rng.randf() < 0.5 else -1.0).normalized()
	_glitch_cd = glitch_every


func _desired_velocity(delta: float) -> Vector2:
	if is_glitching:
		_glitch_left -= delta
		visual.position = Vector2(rng.randf_range(-2, 2), 0)
		if _glitch_left <= 0.0:
			is_glitching = false
			visual.position = Vector2.ZERO
			var to := direction_to_target()
			_dir = Vector2(signf(to.x) if to.x != 0.0 else 1.0, signf(to.y) if to.y != 0.0 else 1.0).normalized()
			for i in shard_count:  # fragmentos en las 4 diagonales
				fire_projectile(Vector2(1, 1).rotated(PI / 2.0 * i).normalized(), shard_speed)
		return Vector2.ZERO
	_glitch_cd -= delta
	if _glitch_cd <= 0.0:
		_glitch_cd = glitch_every
		is_glitching = true
		_glitch_left = glitch_time
		return Vector2.ZERO
	return _dir * move_speed


func _behaviour_process(_delta: float) -> void:
	# Rebote: si chocó, refleja la dirección sobre la normal de la pared.
	for i in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		if _dir.dot(normal) < 0.0:
			_dir = _dir.bounce(normal).normalized()
			bounces += 1
	visual.rotation = 0.0
