class_name EnemyBug
extends Enemy
## "Bug": criatura digital que avanza en zigzag y se divide al morir.

## Escena de los bugs pequeños que aparecen al morir (vacío = no se divide).
@export var split_scene: PackedScene
@export var split_count: int = 2
@export var zigzag_strength: float = 0.7

var _time: float = 0.0


func _desired_velocity(delta: float) -> Vector2:
	_time += delta
	var dir := path_to_target().rotated(sin(_time * 9.0) * zigzag_strength)
	return dir * move_speed


func _on_death() -> void:
	if split_scene == null:
		return
	for i in split_count:
		var child: Enemy = split_scene.instantiate()
		var angle := TAU * i / split_count + rng.randf_range(-0.4, 0.4)
		child.position = position + Vector2.RIGHT.rotated(angle) * 10.0
		child.setup(target, arena, rng)
		spawn_requested.emit(child)
