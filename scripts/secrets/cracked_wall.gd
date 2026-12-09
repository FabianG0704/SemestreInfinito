class_name CrackedWall
extends StaticBody2D
## Fase 7B: pared agrietada que esconde un pasadizo secreto. Está en un lado
## de la sala sin puerta. Si le disparas `hits_needed` veces, se derrumba y la
## sala abre una puerta hacia la sala secreta.

signal broken

@export var hits_needed: int = 3

var hits: int = 0
var is_broken: bool = false
var _shake: float = 0.0


## Tamaño del tramo de pared: las 2 baldosas del hueco de una puerta
## (eje x local = a lo largo de la pared; +y local = hacia dentro de la sala).
const SIZE := Vector2(64, 32)


func _ready() -> void:
	collision_layer = 1  # como las paredes: los disparos del jugador chocan con ella
	collision_mask = 0
	z_index = 1  # se dibuja encima de las baldosas de la pared
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	# Sobresale 3 px hacia la sala para que los disparos la toquen a ella
	# antes que a la pared normal que tiene detrás.
	rect.size = SIZE + Vector2(0, 6)
	shape.shape = rect
	add_child(shape)


## Interfaz de daño (la usan los proyectiles). Cada disparo la agrieta más.
func take_hit(_amount: int, _from_direction: Vector2 = Vector2.ZERO) -> bool:
	if is_broken:
		return false
	hits += 1
	_shake = 0.15
	queue_redraw()
	if hits >= hits_needed:
		is_broken = true
		broken.emit()
		queue_free()
	return true


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake -= delta
		queue_redraw()  # el temblor se dibuja en _draw


func _draw() -> void:
	var jitter := Vector2(randf_range(-1.5, 1.5), 0) if _shake > 0.0 else Vector2.ZERO
	var dark := Color(0.04, 0.03, 0.05, 0.95)
	var edge := Color(0.85, 0.8, 0.72, 0.35)
	# Grietas que recorren la cara de la pared de borde a borde (dentro de las
	# 2 baldosas). Cada disparo abre una más.
	var cracks := [
		[Vector2(-30, -14), Vector2(-20, -6), Vector2(-23, 2), Vector2(-12, 9), Vector2(-14, 15)],
		[Vector2(2, -15), Vector2(-3, -6), Vector2(5, 0), Vector2(1, 8), Vector2(7, 15)],
		[Vector2(29, -12), Vector2(20, -4), Vector2(24, 4), Vector2(15, 15)],
		[Vector2(-20, -6), Vector2(-8, -9), Vector2(-3, -6)],
		[Vector2(5, 0), Vector2(14, -2), Vector2(20, -4)],
	]
	for i in mini(2 + hits, cracks.size()):
		var pts := PackedVector2Array()
		for p: Vector2 in cracks[i]:
			pts.append(p + jitter)
		draw_polyline(pts, edge, 3.0)
		draw_polyline(pts, dark, 1.6)
	# Escombros al pie de la pared, del lado de la sala.
	for i in hits + 1:
		var x := -22.0 + i * 17.0
		draw_rect(Rect2(Vector2(x, 13) + jitter, Vector2(4, 3)), Color(0.35, 0.33, 0.32))
