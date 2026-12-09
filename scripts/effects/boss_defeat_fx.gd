class_name BossDefeatFx
extends Node2D
## Fase 8D: animación al vencer a un jefe.
##   0.0–0.9 s  tiembla y parpadea en blanco, saltan trozos de papel
##   0.6 s      sale el sello rojo «APROBADO»
##   0.9–1.9 s  se hunde y se desvanece
##   hasta 3 s  el sello se desvanece
## Sigue aunque el juego esté en pausa (mientras el jefe dice su frase).

const DURATION := 3.0
const STAMP_FONT := preload("res://assets/fonts/GochiHand-Regular.ttf")

var time: float = 0.0
var sprite: Sprite2D
var stamp: Label
var _pieces: Array = []  # [posición, velocidad, color, giro]
var _rng := RandomNumberGenerator.new()


func setup(art: Sprite2D, at: Vector2) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 5
	global_position = at
	sprite = Sprite2D.new()
	sprite.texture = art.texture
	sprite.hframes = art.hframes
	sprite.vframes = art.vframes
	sprite.frame = art.frame
	sprite.position = art.position
	sprite.offset = art.offset
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	stamp = Label.new()
	stamp.text = "APROBADO"
	stamp.add_theme_font_override("font", STAMP_FONT)
	stamp.add_theme_font_size_override("font_size", 26)
	stamp.add_theme_color_override("font_color", Color(0.85, 0.1, 0.15))
	stamp.add_theme_color_override("font_outline_color", Color(1, 0.95, 0.9))
	stamp.add_theme_constant_override("outline_size", 4)
	stamp.size = Vector2(140, 40)
	stamp.position = Vector2(-70, -20)
	stamp.pivot_offset = Vector2(70, 20)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.rotation = deg_to_rad(-12)
	stamp.visible = false
	add_child(stamp)
	_rng.seed = 8
	for i in 22:
		var angle := _rng.randf() * TAU
		_pieces.append([Vector2.ZERO, Vector2.from_angle(angle) * _rng.randf_range(50, 130) + Vector2(0, -40),
				[Color(0.95, 0.93, 0.85), Color(0.85, 0.2, 0.25), Color(0.7, 0.75, 0.9)][i % 3], _rng.randf() * TAU])


func _process(delta: float) -> void:
	time += delta
	if time < 0.9:
		sprite.position.x = sin(time * 70.0) * 3.0
		sprite.modulate = Color(4, 4, 4) if int(time / 0.08) % 2 == 0 else Color.WHITE
	elif time < 1.9:
		var t := (time - 0.9) / 1.0
		sprite.modulate = Color(1, 1, 1, 1.0 - t)
		sprite.scale = Vector2(1.0 + t * 0.3, 1.0 - t * 0.8)
	else:
		sprite.visible = false
	if time >= 0.6:
		if not stamp.visible:
			Audio.sfx(self, "sello")
		stamp.visible = true
		var s := clampf((time - 0.6) / 0.15, 0.0, 1.0)
		stamp.scale = Vector2.ONE * lerpf(2.2, 1.0, s)
		stamp.modulate.a = clampf((DURATION - time) / 0.6, 0.0, 1.0)
	for piece in _pieces:
		piece[1].y += 160.0 * delta
		piece[0] += piece[1] * delta
		piece[3] += delta * 6.0
	queue_redraw()
	if time >= DURATION:
		queue_free()


func _draw() -> void:
	var alpha := clampf(1.6 - time * 0.8, 0.0, 1.0)
	for piece in _pieces:
		var c: Color = piece[2]
		c.a = alpha
		draw_set_transform(piece[0], piece[3])
		draw_rect(Rect2(-2, -1.5, 4, 3), c)
	draw_set_transform(Vector2.ZERO)
