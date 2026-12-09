class_name HomingProjectile
extends Projectile
## Proyectil pequeño teledirigido (Núcleo neuronal): gira poco a poco hacia
## el enemigo activo más cercano dentro de su radio de búsqueda.

@export var turn_rate: float = 5.0
@export var seek_radius: float = 200.0


func _physics_process(delta: float) -> void:
	var enemy := _find_target()
	if enemy:
		var wanted := global_position.direction_to(enemy.global_position)
		var angle := direction.angle_to(wanted)
		direction = direction.rotated(clampf(angle, -turn_rate * delta, turn_rate * delta))
		rotation = direction.angle()
	super._physics_process(delta)


func _find_target() -> Enemy:
	var best: Enemy = null
	var best_distance := seek_radius
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_active or not enemy.is_tangible or enemy.health.is_dead:
			continue
		var d := global_position.distance_to(enemy.global_position)
		if d < best_distance:
			best_distance = d
			best = enemy
	return best
