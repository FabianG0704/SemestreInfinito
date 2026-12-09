class_name Projectile
extends Area2D
## Proyectil genérico: avanza en línea recta, daña al primer cuerpo que toca
## (si tiene el método take_hit) y desaparece al impactar o al agotar su alcance.
## Importante: el Area2D debe tener "Monitorable" activado. Con Monitorable
## desactivado, el motor de física 2D de Godot no detecta paredes estáticas
## (StaticBody2D ni TileMapLayer) y el proyectil las atraviesa.

## Explotó al impactar (Partícula inestable). Útil para pruebas.
signal exploded

const EXPLOSION := preload("res://scenes/effects/explosion.tscn")

var direction: Vector2 = Vector2.RIGHT
var speed: float = 260.0
var damage: int = 1
var is_crit: bool = false
const CRIT_TEXTURE := preload("res://assets/sprites/projectiles/lapiz_critico.png")
## Fase 8C: lo que lanza el personaje (piercing, laptop, billete o lápiz).
var skin_texture: Texture2D
var skin_crit_texture: Texture2D
## Probabilidad de envenenar al impactar (Memoria USB infectada).
var poison_chance: float = 0.0
## Enemigos que todavía puede atravesar (Clave primaria).
var pierce: int = 0
## Probabilidad de explotar al impactar a un enemigo (Partícula inestable).
var explode_chance: float = 0.0
## Radio y daño de esa explosión.
var explode_radius: float = 36.0
var explode_damage: int = 1
var _hit_bodies: Array[Node] = []
var _distance_left: float = 220.0
var _spent: bool = false


func setup(dir: Vector2, shot_speed: float, shot_damage: int, shot_range: float) -> void:
	direction = dir.normalized()
	speed = shot_speed
	damage = shot_damage
	_distance_left = shot_range


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	rotation = direction.angle()
	var skin := get_node_or_null("Visual") as Sprite2D
	if skin and skin_texture:
		skin.texture = skin_texture
		skin.flip_v = direction.x < 0.0  # que la laptop o el billete no vuelen de cabeza
	if is_crit:
		# Fase 8B: el crítico es un lápiz rojo, más grande.
		scale = Vector2(1.4, 1.4)
		var sprite := get_node_or_null("Visual") as Sprite2D
		if sprite:
			sprite.texture = skin_crit_texture if skin_crit_texture else CRIT_TEXTURE
		else:
			modulate = Color(1.0, 0.55, 0.2)
	elif poison_chance > 0.0:
		modulate = Color(0.6, 1.0, 0.5)


func _physics_process(delta: float) -> void:
	var step := speed * delta
	position += direction * step
	_distance_left -= step
	if _distance_left <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _spent or body in _hit_bodies:
		return
	if body.has_method("take_hit"):
		_hit_bodies.append(body)
		body.take_hit(damage, direction)
		if poison_chance > 0.0 and body.has_method("apply_poison") and randf() < poison_chance:
			body.apply_poison(1, 3.0)
		if explode_chance > 0.0 and body is Enemy and randf() < explode_chance:
			_explode(body)
		if pierce > 0 and body is Enemy:
			pierce -= 1  # Clave primaria: lo atraviesa y sigue
			return
	_spent = true
	queue_free()


## Partícula inestable: pequeña explosión que daña a los enemigos cercanos
## (el enemigo impactado ya recibió el disparo y no se daña dos veces).
func _explode(hit: Node2D) -> void:
	var boom: Explosion = EXPLOSION.instantiate()
	boom.radius = explode_radius
	boom.color = Color(0.75, 0.45, 1.0)
	boom.position = position
	get_parent().add_child.call_deferred(boom)
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy == hit or enemy.health.is_dead:
			continue
		if enemy.global_position.distance_to(global_position) <= explode_radius:
			enemy.take_hit(explode_damage, global_position.direction_to(enemy.global_position))
	exploded.emit()
