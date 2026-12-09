class_name Companion
extends Node2D
## Compañero de "Trabajo en grupo": flota junto al jugador y dispara al
## enemigo activo más cercano. Usa el mismo proyectil que el jugador (capa de
## proyectiles del jugador), con 1 de daño fijo.

@export var fire_interval: float = 0.9
@export var damage: int = 1
@export var shot_speed: float = 240.0
@export var shot_range: float = 260.0
@export var sight_range: float = 240.0

var owner_player: Player
## Posición en el grupo (0, 1, 2...) para que no se encimen.
var slot: int = 0
var _cooldown: float = 0.5
var _time: float = 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	var side := -1.0 if slot % 2 == 0 else 1.0
	position = Vector2(side * (20.0 + 8.0 * floorf(slot / 2.0)), -12.0 + sin(_time * 3.0 + slot) * 3.0)
	_cooldown -= delta
	if _cooldown > 0.0 or owner_player == null or owner_player.health.is_dead:
		return
	var enemy := find_target()
	if enemy == null:
		return
	_cooldown = fire_interval
	var dir := global_position.direction_to(enemy.global_position)
	var shot: Projectile = owner_player.projectile_scene.instantiate()
	shot.setup(dir, shot_speed, damage, shot_range)
	var container: Node = owner_player.projectile_container if owner_player.projectile_container else owner_player.get_parent()
	container.add_child(shot)
	shot.global_position = global_position + dir * 6.0


func find_target() -> Enemy:
	var best: Enemy = null
	var best_distance := sight_range
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_active or not enemy.is_tangible or enemy.health.is_dead:
			continue
		var distance := global_position.distance_to(enemy.global_position)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best
