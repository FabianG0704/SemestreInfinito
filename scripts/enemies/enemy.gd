class_name Enemy
extends CharacterBody2D
## Base reutilizable de todos los enemigos comunes.
## Ya resuelve: aviso visual de aparición, vida (HealthComponent), parpadeo al
## recibir daño, retroceso, daño por contacto y muerte.
## Cada enemigo concreto solo sobrescribe los "ganchos" (_desired_velocity,
## _behaviour_process, _on_activated, _on_death) para definir su patrón.

signal died(enemy: Enemy)
## Pide a la sala que añada un nodo nuevo (enemigo hijo, proyectil o explosión).
## La sala decide dónde vive; el enemigo no necesita conocer su estructura.
signal spawn_requested(node: Node2D)

const ENEMY_PROJECTILE := preload("res://scenes/enemies/enemy_projectile.tscn")

@export var display_name: String = "Enemigo"
@export var move_speed: float = 60.0
@export var contact_damage: int = 1
## Tiempo de aviso (parpadeo) antes de activarse. No hace ni recibe daño mientras tanto.
@export var spawn_delay: float = 0.8
@export var knockback_force: float = 160.0
## Usa la búsqueda de caminos de la sala para rodear pupitres y paredes.
@export var use_pathfinding: bool = true

## Cada cuánto se recalcula el camino (segundos).
const REPATH_INTERVAL := 0.2

## Objetivo (el jugador). Lo asigna la sala.
var target: Node2D
## La sala donde vive. Se usa solo a través de métodos públicos
## (por ejemplo get_random_floor_position), sin rutas de nodos.
var arena: Node2D
## Generador aleatorio de la sala: así los patrones son reproducibles por semilla.
var rng: RandomNumberGenerator

var is_active: bool = false
## false = intangible (no hace daño por contacto ni recibe disparos).
var is_tangible: bool = true
## true = murió sin efectos (no se divide, no explota).
var silent_death: bool = false
var _spawn_left: float = 0.0
var _flash_left: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _repath_left: float = 0.0
var _waypoint: Vector2 = Vector2.ZERO
var _body_radius: float = 8.0
## Veneno (Memoria USB infectada): daño por segundo y segundos restantes.
var _poison_dps: int = 0
var _poison_left: float = 0.0
var _poison_tick: float = 0.0

@onready var health: HealthComponent = $HealthComponent
@onready var visual: Node2D = $Visual
@onready var hitbox: Area2D = $Hitbox


func setup(p_target: Node2D, p_arena: Node2D, p_rng: RandomNumberGenerator) -> void:
	target = p_target
	arena = p_arena
	rng = p_rng


func _ready() -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
	add_to_group("enemies")  # lo usan, por ejemplo, los compañeros para apuntar
	health.died.connect(_on_health_died)
	_spawn_left = spawn_delay
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node and shape_node.shape is CircleShape2D:
		_body_radius = (shape_node.shape as CircleShape2D).radius


func _physics_process(delta: float) -> void:
	if not is_active:
		_spawn_left -= delta
		_spawn_telegraph(_spawn_left)
		if _spawn_left <= 0.0:
			is_active = true
			visual.modulate = Color.WHITE
			_on_activated()
		return

	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			visual.modulate = Color(1, 1, 1, visual.modulate.a)

	velocity = _desired_velocity(delta) * get_speed_multiplier() + _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()
	_behaviour_process(delta)
	_process_poison(delta)

	if is_tangible and contact_damage > 0:
		for body in hitbox.get_overlapping_bodies():
			if body.has_method("take_hit"):
				body.take_hit(contact_damage, global_position.direction_to(body.global_position))


func take_hit(amount: int, from_direction: Vector2 = Vector2.ZERO) -> bool:
	if not is_active or not is_tangible:
		return false
	var applied := health.take_damage(amount)
	if applied:
		Audio.sfx(self, "enemigo_muere" if health.is_dead else "golpe", 0.1)
	if applied and not health.is_dead:
		_knockback = from_direction.normalized() * knockback_force
		flash()
	return applied


func flash(color: Color = Color(3.0, 3.0, 3.0), seconds: float = 0.08) -> void:
	_flash_left = seconds
	visual.modulate = Color(color.r, color.g, color.b, visual.modulate.a)


## Multiplicador de velocidad que imponen los objetos del jugador (Plazo extendido).
func get_speed_multiplier() -> float:
	if is_instance_valid(target) and target.get("stats") is PlayerStats:
		return target.stats.get_value(&"enemy_speed_mult")
	return 1.0


## Envenena: `dps` de daño por segundo durante `seconds` (no se acumula, se renueva).
func apply_poison(dps: int, seconds: float) -> void:
	if health.is_dead or not is_active:
		return
	if _poison_left <= 0.0:
		_poison_tick = 1.0
	_poison_dps = maxi(_poison_dps, dps)
	_poison_left = maxf(_poison_left, seconds)


func is_poisoned() -> bool:
	return _poison_left > 0.0


func _process_poison(delta: float) -> void:
	if _poison_left <= 0.0:
		return
	_poison_left -= delta
	_poison_tick -= delta
	if _flash_left <= 0.0:
		visual.modulate = Color(0.6, 1.0, 0.5, visual.modulate.a)
	if _poison_tick <= 0.0:
		_poison_tick = 1.0
		health.take_damage(_poison_dps)
	if _poison_left <= 0.0:
		_poison_dps = 0
		visual.modulate = Color(1, 1, 1, visual.modulate.a)


## Mata al enemigo sin importar su vida (por ejemplo, al explotar).
## silent = true: sin efectos de muerte (por ejemplo, un bug que no se divide
## cuando su jefe muere y se lleva a todos sus invocados).
func die(silent: bool = false) -> void:
	silent_death = silent
	if not health.is_dead:
		health.current_health = 1
		health.take_damage(1)


## Dirección para avanzar hacia `goal` (global) rodeando obstáculos.
## Si la sala no ofrece búsqueda de caminos, va en línea recta.
func steer_towards(goal: Vector2) -> Vector2:
	if not use_pathfinding or arena == null or not arena.has_method("get_next_waypoint"):
		return global_position.direction_to(goal)
	_repath_left -= get_physics_process_delta_time()
	if _repath_left <= 0.0:
		_repath_left = REPATH_INTERVAL
		_waypoint = arena.to_global(arena.get_next_waypoint(
				arena.to_local(global_position), arena.to_local(goal), _body_radius + 1.0))
	if global_position.distance_to(_waypoint) < 4.0:
		_repath_left = 0.0  # llegó al punto intermedio: recalcular ya
		return global_position.direction_to(goal)
	return global_position.direction_to(_waypoint)


## Dirección hacia el objetivo rodeando obstáculos.
func path_to_target() -> Vector2:
	if is_instance_valid(target):
		return steer_towards(target.global_position)
	return Vector2.ZERO


func direction_to_target() -> Vector2:
	if is_instance_valid(target):
		return global_position.direction_to(target.global_position)
	return Vector2.ZERO


func distance_to_target() -> float:
	if is_instance_valid(target):
		return global_position.distance_to(target.global_position)
	return INF


## Dispara un proyectil enemigo en la dirección indicada.
func fire_projectile(dir: Vector2, speed: float = 110.0, damage: int = 1, shot_range: float = 420.0) -> void:
	var shot: Projectile = ENEMY_PROJECTILE.instantiate()
	shot.setup(dir, speed, damage, shot_range)
	shot.position = position + dir.normalized() * 12.0
	spawn_requested.emit(shot)


# --- Ganchos para los enemigos concretos -------------------------------------

## Velocidad deseada en este fotograma. Por defecto: perseguir al objetivo
## rodeando obstáculos.
func _desired_velocity(_delta: float) -> Vector2:
	return path_to_target() * move_speed


## Aviso visual mientras aparece. Por defecto: parpadeo.
func _spawn_telegraph(time_left: float) -> void:
	visual.modulate.a = 0.25 if int(time_left * 12.0) % 2 == 0 else 0.8


## Lógica extra por fotograma (temporizadores, ataques...).
func _behaviour_process(_delta: float) -> void:
	pass


## Se llama una vez, cuando termina el aviso de aparición.
func _on_activated() -> void:
	pass


## Se llama justo antes de emitir died (por ejemplo, para dividirse).
func _on_death() -> void:
	pass


func _on_health_died() -> void:
	if not silent_death:
		_on_death()
	died.emit(self)
	queue_free()
