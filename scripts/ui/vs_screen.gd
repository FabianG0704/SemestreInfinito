class_name VsScreen
extends CanvasLayer
## Presentación de jefe "Protagonista VS Jefe" (GDD 12: introducción de jefe).
## Fondo negro, nombres con letras beige dibujadas a mano que "hierven", y
## cada personaje sobre un óvalo marrón, como un foco en el suelo.
## Inspiración de estilo solamente: composición, letras y figuras son propias.

const BEIGE := Color(0.93, 0.86, 0.7)
const BEIGE_DARK := Color(0.62, 0.55, 0.42)
const SPOT := Color(0.33, 0.2, 0.11)
const SPOT_RIM := Color(0.45, 0.29, 0.16)
const BOIL_TIME := 0.12
const SLIDE_TIME := 0.35
const LEFT_X := 165.0
const RIGHT_X := 475.0
const FLOOR_Y := 262.0
## Correcciones 8D: el jefe se ve más grande que el estudiante.
const PLAYER_SCALE := 2.0
const BOSS_HEIGHT := 160.0
const NAME_Y := 70.0

var player_name: String = ""
var boss_name: String = ""
var subject_name: String = ""
var quote: String = ""
var _time: float = 0.0
var _boil_seed: int = 0
var _canvas: Control
var _figures: Node2D
var _player_copy: Node2D
var _boss_copy: Node2D
var _player_feet: float = 46.0
var _boss_feet: float = 52.0


func _ready() -> void:
	layer = 8
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)
	_figures = Node2D.new()
	add_child(_figures)
	hide()


## Muestra la presentación. Copia el aspecto actual del jugador (con su color
## y accesorio) y del jefe, ampliados.
func show_vs(player: Player, boss: Node2D, p_subject: String, p_boss_name: String, p_quote: String,
		_seconds: float) -> void:
	Audio.sfx(self, "vs")
	player_name = player.get_display_name().to_upper()
	boss_name = p_boss_name.to_upper()
	subject_name = p_subject.to_upper()
	quote = p_quote
	_time = 0.0
	for child in _figures.get_children():
		_figures.remove_child(child)
		child.queue_free()
	_player_copy = _copy_visual(player.get_node("Visual"), 4.0)
	_boss_copy = _copy_visual(boss.get_node("Visual"), 1.6)
	_fit_boss(boss)
	if _player_copy.get_node_or_null("Sheet") is Sprite2D and (_player_copy.get_node("Sheet") as Sprite2D).visible:
		_player_feet = 11.0 * PLAYER_SCALE  # pies en la fila 44 del cuadro de 48 (offset -9)
	else:
		_player_feet = 46.0
	_layout_figures()
	show()
	_canvas.queue_redraw()


func _copy_visual(source: Node2D, scale_factor: float) -> Node2D:
	var copy := source.duplicate() as Node2D
	copy.set_script(null)
	copy.visible = true
	copy.modulate = Color.WHITE
	copy.position = Vector2.ZERO
	copy.scale = Vector2.ONE * scale_factor
	# Fase 8B: en la presentación el protagonista sale de frente, sin el objeto
	# que estuviera levantando.
	var held := copy.get_node_or_null("HeldItem") as CanvasItem
	if held:
		held.visible = false
	var sheet := copy.get_node_or_null("Sheet") as Sprite2D
	if sheet and sheet.visible:
		# Fase 8C: el protagonista (hoja de 40×48) a ×3, de frente y en reposo.
		var path_now := sheet.texture.resource_path
		for anim in ["walk", "attack", "pickup"]:  # misma hoja (y mismo peinado), en reposo
			path_now = path_now.replace("/%s." % anim, "/idle.").replace("/%s_" % anim, "/idle_")
		sheet.texture = load(path_now)
		sheet.frame = 0
		var accessory := sheet.get_node_or_null("Accessory") as Sprite2D
		if accessory and accessory.texture:
			var path := accessory.texture.resource_path
			accessory.texture = load(path.replace("_walk.png", "_idle.png").replace("_attack.png", "_idle.png"))
			accessory.frame = 0
		copy.scale = Vector2.ONE * PLAYER_SCALE
	_figures.add_child(copy)
	return copy


## Escala el jefe para que mida unos BOSS_HEIGHT px y apoye los pies en el foco.
func _fit_boss(boss: Node2D) -> void:
	var art := boss.get_node_or_null("Visual/Art") as Sprite2D
	if art == null or art.texture == null:
		_boss_feet = 52.0
		return
	var h := float(art.texture.get_height()) / float(maxi(art.vframes, 1))
	# 2.ª ronda 8D: cuenta la escala del dibujo y dónde están los pies en el
	# cuadro (meta "feet_row"; si no, abajo del todo). Tu reflejo salía hundido.
	var s := absf(art.scale.y)
	var factor := clampf(BOSS_HEIGHT / (h * s), 1.4, 2.6)
	_boss_copy.scale = Vector2.ONE * factor
	var feet_row := float(art.get_meta("feet_row", h))
	_boss_feet = (art.position.y + (feet_row - h / 2.0) * s) * factor


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var seed_now := int(_time / BOIL_TIME)
	if seed_now != _boil_seed:
		_boil_seed = seed_now
		_canvas.queue_redraw()
	_layout_figures()


## Entrada deslizándose desde los lados durante SLIDE_TIME.
func _slide() -> float:
	var t := clampf(_time / SLIDE_TIME, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)


func _layout_figures() -> void:
	var offset := (1.0 - _slide()) * 260.0
	var bob := sin(_time * 5.0) * 1.5
	if is_instance_valid(_player_copy):
		_player_copy.position = Vector2(LEFT_X - offset, FLOOR_Y - _player_feet + 4.0 + bob)
	if is_instance_valid(_boss_copy):
		_boss_copy.position = Vector2(RIGHT_X + offset, FLOOR_Y - _boss_feet + 6.0 - bob)


func _draw_canvas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _boil_seed * 7919 + 17
	var font := ThemeDB.fallback_font
	var size := _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var offset := (1.0 - _slide()) * 260.0
	# Focos marrones en el suelo
	for x in [LEFT_X - offset, RIGHT_X + offset]:
		SketchDraw.filled_ellipse(_canvas, Vector2(x, FLOOR_Y), Vector2(96, 22), SPOT, rng, 1.2)
		SketchDraw.ellipse(_canvas, Vector2(x, FLOOR_Y), Vector2(96, 22), SPOT_RIM, 2.0, rng, 1.2)
	# Encabezado
	SketchDraw.text(_canvas, font, Vector2(size.x / 2.0, 34), "PARCIAL DE " + subject_name, 12, BEIGE_DARK, rng, 0.8, true, false)
	# Nombres
	var name_size := 22 if maxf(SketchDraw.text_width(font, boss_name, 22), SketchDraw.text_width(font, player_name, 22)) < 250.0 else 16
	SketchDraw.text(_canvas, font, Vector2(LEFT_X - offset, NAME_Y), player_name, name_size, BEIGE, rng, 1.4)
	SketchDraw.text(_canvas, font, Vector2(RIGHT_X + offset, NAME_Y), boss_name, name_size, BEIGE, rng, 1.4)
	# VS grande en el centro, con subrayado a mano
	var vs_scale := 1.0 + 0.25 * (1.0 - clampf((_time - SLIDE_TIME) / 0.2, 0.0, 1.0)) if _time > SLIDE_TIME else 0.0
	if vs_scale > 0.0:
		SketchDraw.text(_canvas, font, Vector2(size.x / 2.0, 150), "VS", int(40 * vs_scale), BEIGE, rng, 1.8)
		SketchDraw.line(_canvas, Vector2(size.x / 2.0 - 30, 160), Vector2(size.x / 2.0 + 30, 158), BEIGE, 2.0, rng, 1.2)
	# Frase del jefe
	if quote != "" and _time > SLIDE_TIME:
		SketchDraw.text(_canvas, font, Vector2(size.x / 2.0, 330), quote, 10, BEIGE_DARK, rng, 0.5, true, false)
