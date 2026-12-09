class_name EnemyQuiz
extends Enemy
## Fase 8C: minijefe «Quiz» (idea del profesor). Aparece con cierta
## probabilidad en una sala de cada materia y, al vencerlo, deja un punto de
## guardado. Mantiene la distancia y alterna 3 preguntas; antes de cada una se
## infla y cambia el «?» por «!» (aviso). Todo se puede esquivar:
##   0 Pregunta abierta: 3 disparos apuntados en abanico.
##   1 Opción múltiple: anillo con un hueco de 3 balas justo hacia ti.
##   2 Verdadero o falso: espiral lenta de 12 balas.

signal attack_started(index: int)

@export var preferred_distance: float = 140.0
@export var attack_interval: float = 1.7
@export var telegraph_time: float = 0.7
@export var bullet_speed: float = 105.0

const RING_BULLETS := 16
const RING_GAP := 3
const SPIRAL_BULLETS := 12
const SPIRAL_TIME := 1.2

var attack_index: int = 0
var attacks_done: int = 0
var _attack_left: float = 0.0
var _telegraphing: bool = false
var _spiral_left: int = 0
var _spiral_tick: float = 0.0
var _spiral_angle: float = 0.0

@onready var art: Sprite2D = $Visual/Art


func _on_activated() -> void:
	_attack_left = attack_interval


func _desired_velocity(_delta: float) -> Vector2:
	if _telegraphing or _spiral_left > 0:
		return Vector2.ZERO
	var to_target := direction_to_target()
	var dist := distance_to_target()
	if dist < preferred_distance - 24.0:
		return -to_target * move_speed
	if dist > preferred_distance + 40.0:
		return path_to_target() * move_speed
	return to_target.orthogonal() * move_speed * 0.6


func _behaviour_process(delta: float) -> void:
	if _spiral_left > 0:
		_spiral_tick -= delta
		if _spiral_tick <= 0.0:
			_spiral_tick = SPIRAL_TIME / SPIRAL_BULLETS
			fire_projectile(Vector2.RIGHT.rotated(_spiral_angle), bullet_speed * 0.8)
			_spiral_angle += TAU / SPIRAL_BULLETS * 1.5
			_spiral_left -= 1
		return
	_attack_left -= delta
	if not _telegraphing and _attack_left <= telegraph_time:
		_telegraphing = true
		art.frame = 1  # «!»: aviso
	if _telegraphing:
		var t := 1.0 - clampf(_attack_left / telegraph_time, 0.0, 1.0)
		visual.scale = Vector2.ONE * (1.0 + 0.2 * t)
	if _attack_left <= 0.0:
		_telegraphing = false
		visual.scale = Vector2.ONE
		art.frame = 0
		_attack(attack_index)
		attack_index = (attack_index + 1) % 3
		_attack_left = attack_interval


func _attack(index: int) -> void:
	attack_started.emit(index)
	attacks_done += 1
	var aim := direction_to_target()
	if aim == Vector2.ZERO:
		aim = Vector2.DOWN
	match index:
		0:
			for angle in [-0.22, 0.0, 0.22]:
				fire_projectile(aim.rotated(angle), bullet_speed * 1.15)
		1:
			# Anillo con un hueco centrado en el jugador: quedarse quieto o
			# moverse hacia el hueco siempre salva.
			var step := TAU / RING_BULLETS
			var base := aim.angle()
			for i in RING_BULLETS:
				if absi(i) <= RING_GAP / 2 or absi(i - RING_BULLETS) <= RING_GAP / 2:
					continue
				fire_projectile(Vector2.RIGHT.rotated(base + i * step), bullet_speed * 0.85)
		2:
			_spiral_left = SPIRAL_BULLETS
			_spiral_tick = 0.0
			_spiral_angle = aim.angle() + PI  # empieza de espaldas a ti


## Ángulos (desde la dirección al jugador) de las balas del anillo. Para las pruebas.
static func ring_offsets() -> Array[int]:
	var result: Array[int] = []
	for i in RING_BULLETS:
		if absi(i) <= RING_GAP / 2 or absi(i - RING_BULLETS) <= RING_GAP / 2:
			continue
		result.append(i)
	return result
