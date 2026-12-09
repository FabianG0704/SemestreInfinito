class_name EndScreen
extends CanvasLayer
## Pantalla de fin de intento (derrota o bloque aprobado).
## Funciona aunque el juego esté en pausa (process_mode = Always).
## Fase 8D: al perder, todo se pone oscuro, se ve el cuerpo caído del
## personaje bajo un halo de luz y «SEMESTRE REPROBADO» se escribe a lápiz.
## Correcciones 8D: los datos van en una hoja de cuaderno escrita a mano, con
## un sello y los íconos del morral (como la nota de resultados de Isaac, con
## diseño propio). Al aprobar o cancelar, la hoja sale primero con
## [ VER EL FINAL ]; después de las escenas vuelve con los botones de siempre.

signal restart_requested
## Fase 8C: seguir desde el punto de guardado (solo al perder y si hay uno).
signal continue_requested
signal title_requested
## Correcciones 8D: el jugador pulsó [ VER EL FINAL ] en la hoja de resumen.
signal ending_requested

@onready var title_label: Label = $Panel/Box/Title
@onready var subtitle_label: Label = $Panel/Box/Subtitle
@onready var body_label: Label = $Panel/Box/Body
@onready var quote_label: Label = $Panel/Box/Quote
@onready var restart_button: Button = $Panel/Box/RestartButton
@onready var title_button: Button = $Panel/Box/TitleButton
@onready var progress_label: Label = $Panel/Box/Progress
var continue_button: Button
const HAND_FONT := preload("res://assets/fonts/GochiHand-Regular.ttf")
const HALO := preload("res://assets/ui/defeat_halo.png")
const DEFEAT_COLUMN := 290.0
## Escena de la derrota (lo leen las pruebas).
var defeat_art: Control
var lost_label: Label
var fallen_body: TextureRect
var fallen_accessory: TextureRect
var _tween: Tween
## Hoja de resumen (correcciones 8D). Lo leen las pruebas.
const SHEET_FONT := preload("res://assets/fonts/PatrickHand-Regular.ttf")
const SHEET_PAPER := Color(0.96, 0.94, 0.87)
const SHEET_LINE := Color(0.55, 0.68, 0.86, 0.45)
const SHEET_MARGIN := Color(0.85, 0.4, 0.4, 0.55)
const SHEET_INK := Color(0.14, 0.16, 0.3)
const STAMP_COLORS := {"APROBADO": Color(0.2, 0.55, 0.3, 0.8), "CANCELADO": Color(0.35, 0.4, 0.6, 0.8),
		"REPROBADO": Color(0.75, 0.15, 0.15, 0.8)}
var sheet: PanelContainer
var sheet_box: VBoxContainer
var items_row: HBoxContainer
var stamp_text: String = ""
## true mientras la hoja espera [ VER EL FINAL ].
var ending_pending: bool = false
var _items: Array = []
var _run_seconds: float = 0.0


func _ready() -> void:
	continue_button = Button.new()
	continue_button.name = "ContinueButton"
	continue_button.icon = KeyCaps.texture("enter")
	continue_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	continue_button.add_theme_font_size_override("font_size", restart_button.get_theme_font_size("font_size"))
	continue_button.visible = false
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_button.pressed.connect(_request_continue)
	$Panel/Box.add_child(continue_button)
	$Panel/Box.move_child(continue_button, restart_button.get_index())
	_build_defeat_art()
	_build_sheet()
	restart_button.pressed.connect(_request_restart)
	title_button.pressed.connect(_request_title)
	# Fase 8A: la tecla se ve como tecla, no como texto.
	title_button.text = "[ VOLVER AL MENÚ ]"
	for pair in [[restart_button, "r"], [title_button, "esc"]]:
		var button: Button = pair[0]
		button.icon = KeyCaps.texture(pair[1])
		button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hide()


func _build_defeat_art() -> void:
	defeat_art = Control.new()
	defeat_art.name = "DefeatArt"
	defeat_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	defeat_art.size = Vector2(DEFEAT_COLUMN, 360)
	$Panel.add_child(defeat_art)
	$Panel.move_child(defeat_art, 0)
	var halo := TextureRect.new()
	halo.texture = HALO
	halo.position = Vector2(DEFEAT_COLUMN / 2.0 - 120, 0)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	defeat_art.add_child(halo)
	for i in 2:
		var rect := TextureRect.new()
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.size = Vector2(40, 48) * 2.5
		rect.pivot_offset = rect.size / 2.0
		rect.rotation = -PI / 2.0  # tendido en el suelo, con la cabeza a la izquierda
		rect.position = Vector2(DEFEAT_COLUMN / 2.0, 292) - rect.size / 2.0
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		defeat_art.add_child(rect)
		if i == 0:
			fallen_body = rect
		else:
			fallen_accessory = rect
	lost_label = Label.new()
	lost_label.text = "SEMESTRE\nREPROBADO"
	lost_label.add_theme_font_override("font", HAND_FONT)
	lost_label.add_theme_font_size_override("font_size", 44)
	lost_label.add_theme_constant_override("line_spacing", -14)
	lost_label.add_theme_color_override("font_color", Color(0.86, 0.86, 0.82))
	lost_label.size = Vector2(DEFEAT_COLUMN, 110)
	lost_label.position = Vector2(0, 24)
	lost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	defeat_art.add_child(lost_label)
	defeat_art.visible = false


## La hoja de cuaderno con el resumen. Se mueven a ella las etiquetas de la
## escena (las pruebas siguen leyendo title_label, body_label...).
func _build_sheet() -> void:
	var box := $Panel/Box as VBoxContainer
	sheet = PanelContainer.new()
	sheet.name = "Sheet"
	var style := StyleBoxFlat.new()
	style.bg_color = SHEET_PAPER
	style.border_color = Color(0.7, 0.66, 0.56)
	style.set_border_width_all(1)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_offset = Vector2(4, 5)
	style.shadow_size = 1
	style.content_margin_left = 40
	style.content_margin_right = 18
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	sheet.add_theme_stylebox_override("panel", style)
	sheet.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.draw.connect(_draw_sheet)
	box.add_child(sheet)
	box.move_child(sheet, 0)
	sheet_box = VBoxContainer.new()
	sheet_box.add_theme_constant_override("separation", 2)
	sheet.add_child(sheet_box)
	var system := $Panel/Box/System as Label
	for label: Label in [system, title_label, subtitle_label, body_label]:
		box.remove_child(label)
		sheet_box.add_child(label)
	items_row = HBoxContainer.new()
	items_row.add_theme_constant_override("separation", 4)
	sheet_box.add_child(items_row)
	for label: Label in [quote_label, progress_label]:
		box.remove_child(label)
		sheet_box.add_child(label)
	for label: Label in [system, title_label, subtitle_label, body_label, quote_label, progress_label]:
		label.add_theme_font_override("font", SHEET_FONT)
		label.add_theme_constant_override("line_spacing", -2)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	system.add_theme_font_size_override("font_size", 11)
	system.add_theme_color_override("font_color", Color(SHEET_INK, 0.55))
	title_label.add_theme_font_override("font", HAND_FONT)
	title_label.add_theme_font_size_override("font_size", 24)
	title_label.add_theme_color_override("font_color", SHEET_INK)
	subtitle_label.add_theme_font_size_override("font_size", 14)
	subtitle_label.add_theme_color_override("font_color", Color(SHEET_INK, 0.75))
	body_label.add_theme_font_size_override("font_size", 13)
	body_label.add_theme_color_override("font_color", SHEET_INK)
	quote_label.add_theme_font_size_override("font_size", 13)
	quote_label.add_theme_color_override("font_color", Color(0.45, 0.25, 0.2))
	progress_label.add_theme_font_size_override("font_size", 13)
	progress_label.add_theme_color_override("font_color", Color(0.15, 0.45, 0.25))


## Renglones, margen rojo y el sello en diagonal.
func _draw_sheet() -> void:
	var size := sheet.size
	var y := 26.0
	while y < size.y - 4:
		sheet.draw_line(Vector2(2, y), Vector2(size.x - 2, y), SHEET_LINE, 1.0)
		y += 16.0
	sheet.draw_line(Vector2(30, 1), Vector2(30, size.y - 1), SHEET_MARGIN, 1.0)
	sheet.draw_line(Vector2(32, 1), Vector2(32, size.y - 1), SHEET_MARGIN, 1.0)
	if stamp_text == "":
		return
	var color: Color = STAMP_COLORS.get(stamp_text, Color(0.75, 0.15, 0.15, 0.8))
	var font := HAND_FONT
	var width := font.get_string_size(stamp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 16
	sheet.draw_set_transform(Vector2(size.x - width / 2.0 - 14, 30), -0.22)
	sheet.draw_rect(Rect2(-width / 2.0, -16, width, 28), color, false, 2.0)
	sheet.draw_string(font, Vector2(-width / 2.0 + 8, 6), stamp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color)
	sheet.draw_set_transform(Vector2.ZERO)


## Datos del intento que no van en el texto: objetos del morral y tiempo.
func set_run_info(items: Array, seconds: float) -> void:
	_items = items.duplicate()
	_run_seconds = seconds


static func format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d" % [total / 60, total % 60]


func _fill_items() -> void:
	for child in items_row.get_children():
		items_row.remove_child(child)
		child.queue_free()
	if _items.is_empty():
		items_row.visible = false
		return
	items_row.visible = true
	var label := Label.new()
	label.text = "Morral:"
	label.add_theme_font_override("font", SHEET_FONT)
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", SHEET_INK)
	items_row.add_child(label)
	for item in _items:
		var icon: Texture2D = item.get_icon() if item and item.has_method("get_icon") else null
		if icon == null:
			continue
		var rect := TextureRect.new()
		rect.texture = icon
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.custom_minimum_size = Vector2(16, 16)
		rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		rect.tooltip_text = item.display_name
		items_row.add_child(rect)


## El personaje caído (con su color y su accesorio), de frente en reposo.
func _set_fallen_body(look: Dictionary) -> void:
	var sheet: Texture2D = load(PlayerLook.sheet_path(look, "idle"))
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0, 0, sheet.get_width() / 4.0, sheet.get_height() / 8.0)
	fallen_body.texture = atlas
	fallen_body.material = PlayerLook.recolor_material(look)
	var path := PlayerLook.accessory_sheet_path(look, "idle")
	fallen_accessory.visible = path != ""
	if path != "":
		var acc := AtlasTexture.new()
		acc.atlas = load(path)
		acc.region = atlas.region
		fallen_accessory.texture = acc


func show_defeat(attempt: int, rooms_cleared: int, combat_rooms: int, seed_value: int,
		subject_name: String = "Prototipo", progress: String = "", checkpoint_text: String = "",
		look: Dictionary = {}) -> void:
	title_label.text = "SEMESTRE REPROBADO"
	subtitle_label.text = "Intento N.º %02d" % attempt
	body_label.text = "%s\n%s" % [_status(subject_name, "REPROBADA"), _stats(rooms_cleared, combat_rooms, seed_value)]
	quote_label.text = "«Tranquilo, estudiante. Siempre puedes volver a matricular la materia»."
	restart_button.text = "[ REINICIAR SEMESTRE ]"
	Audio.music(self, "")
	Audio.sfx(self, "reprobado")
	_open(progress, "REPROBADO")
	continue_button.visible = checkpoint_text != ""
	# Con el botón extra no cabe todo: se quita la frase.
	quote_label.visible = not continue_button.visible
	if continue_button.visible:
		continue_button.text = "[ CONTINUAR DESDE %s ]" % checkpoint_text.to_upper()
		continue_button.grab_focus()
	_play_defeat(PlayerLook.sanitize(look))


## Fase 8D: oscuridad → cuerpo bajo el halo → «SEMESTRE REPROBADO» a lápiz →
## la hoja con los datos y los botones. Los botones funcionan desde el
## principio (solo aparecen poco a poco).
func _play_defeat(look: Dictionary) -> void:
	_set_fallen_body(look)
	defeat_art.visible = true
	title_label.visible = false  # el título va a la izquierda, a lápiz
	var box := $Panel/Box as VBoxContainer
	box.offset_left = DEFEAT_COLUMN
	box.offset_right = -12
	_set_sheet_width(300)
	var panel := $Panel as ColorRect
	panel.color = Color(0, 0, 0, 0)
	defeat_art.modulate.a = 0.0
	lost_label.visible_ratio = 0.0
	box.modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(panel, "color:a", 1.0, 0.8)
	_tween.tween_property(defeat_art, "modulate:a", 1.0, 0.6)
	_tween.tween_property(lost_label, "visible_ratio", 1.0, 0.9)
	_tween.tween_property(box, "modulate:a", 1.0, 0.4)


## Fase 7B: final alternativo «Cancelación» (no es una derrota).
func show_cancelled(attempt: int, rooms_cleared: int, combat_rooms: int, seed_value: int,
		status: String, progress: String = "") -> void:
	title_label.text = "SEMESTRE CANCELADO"
	subtitle_label.text = "Intento N.º %02d" % attempt
	body_label.text = "%s\n%s" % [status, _stats(rooms_cleared, combat_rooms, seed_value)]
	quote_label.text = "Escapaste... por ahora. El bucle sigue ahí."
	restart_button.text = "[ MATRICULAR DE NUEVO ]"
	Audio.music(self, "")
	Audio.sfx(self, "sello")
	_open(progress, "CANCELADO")


func show_victory(attempt: int, rooms_cleared: int, combat_rooms: int, seed_value: int,
		subject_name: String = "Prototipo", reward_text: String = "", progress: String = "",
		epilogue: String = "") -> void:
	var semester := subject_name.contains("\n")
	title_label.text = "SEMESTRE APROBADO" if semester else "MATERIA APROBADA"
	subtitle_label.text = "Intento N.º %02d" % attempt
	body_label.text = "%s\n%s" % [_status(subject_name, "APROBADA"), _stats(rooms_cleared, combat_rooms, seed_value)]
	if reward_text != "":
		body_label.text += "\nRecompensa: " + reward_text
	quote_label.text = epilogue
	restart_button.text = "[ MATRICULAR DE NUEVO ]"
	Audio.music(self, "")
	Audio.sfx(self, "aprobado")
	_open(progress, "APROBADO")


## Correcciones 8D: la hoja espera [ VER EL FINAL ] (las escenas van después).
func wait_for_ending() -> void:
	ending_pending = true
	restart_button.visible = false
	title_button.visible = false
	continue_button.text = "[ VER EL FINAL ]"
	continue_button.visible = true
	continue_button.grab_focus()


## Después de las escenas: la hoja vuelve con los botones de siempre y el
## nombre del final que se vio.
func finish_ending(ending_text: String) -> void:
	ending_pending = false
	continue_button.visible = false
	restart_button.visible = true
	title_button.visible = true
	if ending_text != "":
		quote_label.text = ending_text
		quote_label.visible = true
	show()
	restart_button.grab_focus()


func _stats(rooms_cleared: int, combat_rooms: int, seed_value: int) -> String:
	var text := "Salas completadas: %d/%d   ·   Semilla: %d" % [rooms_cleared, combat_rooms, seed_value]
	if _run_seconds > 0.0:
		text += "\nTiempo: %s" % format_time(_run_seconds)
	return text


## subject_name puede ser un nombre ("Matemáticas") o el estado del semestre
## ya armado por la partida ("Matemáticas — APROBADA\nProgramación — ...").
func _status(subject_name: String, verdict: String) -> String:
	if subject_name.contains("—"):
		return subject_name
	return "%s    —    %s" % [subject_name, verdict]


func _set_sheet_width(width: float) -> void:
	sheet.custom_minimum_size.x = width
	for label: Label in [title_label, subtitle_label, body_label, quote_label, progress_label]:
		label.custom_minimum_size.x = width - 60
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _open(progress: String = "", stamp: String = "") -> void:
	# Pantallas normales (aprobado, cancelado): sin la escena de la derrota.
	if _tween:
		_tween.kill()
	ending_pending = false
	defeat_art.visible = false
	title_label.visible = true
	var box := $Panel/Box as VBoxContainer
	box.offset_left = 0
	box.offset_right = 0
	box.modulate.a = 1.0
	_set_sheet_width(400)
	stamp_text = stamp
	_fill_items()
	# Fondo apagado (azul grisáceo), sin colores fuertes.
	($Panel as ColorRect).color = Color(0.09, 0.1, 0.14, 0.94)
	continue_button.visible = false
	restart_button.visible = true
	title_button.visible = true
	quote_label.visible = quote_label.text != ""
	$Panel/Box.add_theme_constant_override("separation", 6)
	progress_label.text = progress
	progress_label.visible = progress != ""
	show()
	sheet.queue_redraw()
	restart_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and ending_pending:
		if event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_request_continue()
		return
	if visible and event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		_request_restart()
	elif visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_request_title()


func _request_title() -> void:
	hide()
	title_requested.emit()


func _request_continue() -> void:
	if ending_pending:
		ending_pending = false
		hide()
		ending_requested.emit()
		return
	hide()
	continue_requested.emit()


func _request_restart() -> void:
	hide()
	restart_requested.emit()
