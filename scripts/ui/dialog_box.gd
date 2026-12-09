class_name DialogBox
extends CanvasLayer
## Fase 8A: caja de diálogo (inspirada en el estilo de Omori, dibujo propio):
## caja negra con borde blanco abajo de la pantalla y una etiqueta con el nombre
## de quien habla. El texto aparece letra a letra.
##   - say(nombre, frases): conversación. {enter}/{e}/clic avanza, {esc} la salta.
##   - ask(nombre, pregunta, opciones): elegir con arriba/abajo y confirmar.
## Mientras está abierta, el juego queda en pausa.
## Fase 8D: say() puede llevar el retrato de quien habla (jefes) y un estilo:
## "altavoz" = caja roja que tiembla, con el texto sacudiéndose (ruido fuerte).
## Corrección 8C: ask() puede mostrar los íconos de las opciones en grande en una
## franja encima de la caja (al elegir qué objeto dejar en el suelo).

signal finished
signal chosen(index: int)

const BOX_RECT := Rect2(48, 276, 544, 72)
const CHARS_PER_SECOND := 60.0
const BORDER := Color(1, 1, 1)
const FILL := Color(0, 0, 0, 1)

var lines: Array[String] = []
var line_index: int = 0
var speaker: String = ""
var options: Array[String] = []
## Texto extra de cada opción (se ve debajo de la pregunta al elegirla).
var option_details: Array[String] = []
var option_index: int = 0
## Ícono de cada opción (null = sin ícono) y el del objeto nuevo.
var option_icons: Array = []
## Retrato de quien habla (null = sin retrato) y estilo de la caja ("" o "altavoz").
var portrait: Texture2D = null
var style_name: String = ""
const PORTRAIT_SIZE := 64.0
const NAME_TAG_H := 20.0
const ALTAVOZ_FILL := Color(0.32, 0.03, 0.06, 1)
const ALTAVOZ_BORDER := Color(1, 0.45, 0.45)
var new_icon: Texture2D = null
const ICON_SCALE := 3
const ICON_SLOT := 56.0
const ICON_STRIP_H := 76.0
## Para pruebas: true mientras se escribe la frase actual.
var typing: bool = false

var _box: Panel
var _name_tag: Panel
var _name_label: Label
var _text: RichTextLabel
var _options_label: RichTextLabel
var _next_icon: TextureRect
var _shown: float = 0.0
var _time: float = 0.0
var _paused_by_me: bool = false
var _icon_strip: Panel
var _portrait_rect: TextureRect
## Casillas de la franja de íconos (para pruebas): [nuevo, opción 0, opción 1...]
var icon_slots: Array[Panel] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 12
	_box = Panel.new()
	_box.position = BOX_RECT.position
	_box.size = BOX_RECT.size
	_box.add_theme_stylebox_override("panel", _style())
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_name_tag = Panel.new()
	_name_tag.add_theme_stylebox_override("panel", _style())
	_name_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name_tag)
	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 10)
	_name_label.add_theme_color_override("font_color", Color.WHITE)
	_name_label.position = Vector2(7, 2)
	_name_tag.add_child(_name_label)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.position = Vector2(12, 8)
	_text.size = BOX_RECT.size - Vector2(24, 14)
	_text.add_theme_font_size_override("normal_font_size", 10)
	_text.add_theme_color_override("default_color", Color.WHITE)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_text)
	_options_label = RichTextLabel.new()
	_options_label.bbcode_enabled = true
	_options_label.scroll_active = false
	_options_label.position = Vector2(BOX_RECT.size.x - 186, 8)
	_options_label.size = Vector2(178, BOX_RECT.size.y - 14)
	_options_label.add_theme_font_size_override("normal_font_size", 10)
	_options_label.add_theme_color_override("default_color", Color.WHITE)
	_options_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_options_label)
	_next_icon = TextureRect.new()
	_next_icon.texture = KeyCaps.texture("enter")
	_next_icon.position = BOX_RECT.size - Vector2(36, 20)
	_box.add_child(_next_icon)
	_portrait_rect = TextureRect.new()
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_portrait_rect.size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait_rect.position = Vector2(4, 4)
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_portrait_rect)
	_icon_strip = Panel.new()
	_icon_strip.add_theme_stylebox_override("panel", _style())
	_icon_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon_strip)
	_set_visible(false)


func _style(border: Color = BORDER, width: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = FILL
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(0)
	return style


func is_open() -> bool:
	return _box.visible


## Muestra una conversación. Cada elemento de `p_lines` es una caja.
func say(p_speaker: String, p_lines: Array, p_portrait: Texture2D = null, p_style: String = "") -> void:
	portrait = p_portrait
	style_name = p_style
	lines.clear()
	for line in p_lines:
		lines.append(str(line))
	options.clear()
	option_details.clear()
	option_icons.clear()
	new_icon = null
	speaker = p_speaker
	line_index = 0
	_open()
	_show_line()


## Pregunta con opciones. Emite chosen(índice). {esc} elige la última opción
## (que debe ser la de «no hacer nada»).
## p_icons: un Texture2D (o null) por opción; p_new_icon: el objeto que llega.
## Si hay íconos se ven en grande encima de la caja.
func ask(p_speaker: String, question: String, p_options: Array, p_details: Array = [],
		p_icons: Array = [], p_new_icon: Texture2D = null, p_portrait: Texture2D = null) -> void:
	option_icons = p_icons.duplicate()
	new_icon = p_new_icon
	portrait = p_portrait
	style_name = ""
	lines.assign([question])
	options.clear()
	for o in p_options:
		options.append(str(o))
	option_details.clear()
	for d in p_details:
		option_details.append(str(d))
	option_index = 0
	speaker = p_speaker
	line_index = 0
	_open()
	_show_line()


func current_text() -> String:
	return lines[line_index] if line_index < lines.size() else ""


## Avanza: completa la frase si aún se escribe, o pasa a la siguiente.
func advance() -> void:
	if not is_open():
		return
	if typing:
		_shown = float(_text.get_total_character_count())
		_text.visible_characters = -1
		typing = false
		return
	if not options.is_empty():
		choose(option_index)
		return
	line_index += 1
	if line_index >= lines.size():
		_close()
		finished.emit()
	else:
		_show_line()


func choose(index: int) -> void:
	if not is_open():
		return
	_close()
	chosen.emit(index)
	finished.emit()


func skip() -> void:
	if not is_open():
		return
	if not options.is_empty():
		choose(options.size() - 1)
		return
	_close()
	finished.emit()


func _open() -> void:
	_set_visible(true)
	if style_name == "altavoz":
		Audio.sfx(self, "altavoz")
	_name_tag.visible = speaker != ""
	_name_label.text = speaker
	var font := _name_label.get_theme_font("font")
	var w := font.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	# Con muchas opciones la caja crece hacia arriba.
	var height := maxf(BOX_RECT.size.y, 18.0 + options.size() * 15.0)
	_box.size = Vector2(BOX_RECT.size.x, height)
	_box.position = Vector2(BOX_RECT.position.x, BOX_RECT.end.y - height)
	_text.size.y = height - 14
	_options_label.size.y = height - 14
	_next_icon.position = _box.size - Vector2(36, 20)
	# 2.ª ronda 8D: la etiqueta se mide con la altura real del texto (antes
	# 18 px fijos y los nombres largos de los jefes quedaban cortados).
	var label_size := _name_label.get_minimum_size()
	_name_tag.size = Vector2(maxf(w, label_size.x) + 18, maxf(NAME_TAG_H, label_size.y + 6))
	_name_label.position = Vector2(9, floorf((_name_tag.size.y - label_size.y) / 2.0))
	_name_tag.position = _box.position + Vector2(0, -_name_tag.size.y - 3)
	_build_icon_strip()
	# Retrato y estilo
	var with_portrait := portrait != null
	_portrait_rect.texture = portrait
	_portrait_rect.visible = with_portrait
	_text.position.x = 12.0 + (PORTRAIT_SIZE + 6.0 if with_portrait else 0.0)
	if with_portrait and _box.size.y < PORTRAIT_SIZE + 8.0:
		_box.size.y = PORTRAIT_SIZE + 8.0
		_box.position.y = BOX_RECT.end.y - _box.size.y
		_name_tag.position = _box.position + Vector2(0, -_name_tag.size.y - 3)
	var altavoz := style_name == "altavoz"
	_box.add_theme_stylebox_override("panel", _style(ALTAVOZ_BORDER, 3) if altavoz else _style())
	(_box.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = ALTAVOZ_FILL if altavoz else FILL
	_name_tag.add_theme_stylebox_override("panel", _style(ALTAVOZ_BORDER, 2) if altavoz else _style())
	(_name_tag.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = ALTAVOZ_FILL if altavoz else FILL
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_me = true


func _close() -> void:
	_set_visible(false)
	if _paused_by_me:
		get_tree().paused = false
		_paused_by_me = false


func _set_visible(value: bool) -> void:
	_box.visible = value
	_name_tag.visible = value and speaker != ""
	_icon_strip.visible = value and not option_icons.is_empty()


## Franja con los íconos en grande: a la izquierda el objeto NUEVO y luego lo que
## llevas en el morral. La opción elegida se marca con un borde amarillo.
func _build_icon_strip() -> void:
	for child in _icon_strip.get_children():
		child.queue_free()
	icon_slots.clear()
	_icon_strip.visible = not option_icons.is_empty()
	if option_icons.is_empty():
		return
	var count := option_icons.size() + 1
	var gap := 8.0
	var width := 24.0 + count * ICON_SLOT + (count - 1) * gap + 16.0
	_icon_strip.size = Vector2(width, ICON_STRIP_H)
	_icon_strip.position = Vector2(BOX_RECT.position.x + (BOX_RECT.size.x - width) / 2.0,
			_name_tag.position.y - ICON_STRIP_H - 6.0)
	var x := 12.0
	for i in count:
		var icon: Texture2D = new_icon if i == 0 else option_icons[i - 1]
		var slot := Panel.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.position = Vector2(x, 15)
		slot.size = Vector2(ICON_SLOT, ICON_SLOT)
		_icon_strip.add_child(slot)
		icon_slots.append(slot)
		var caption := Label.new()
		caption.text = "NUEVO" if i == 0 else ("NADA" if icon == null else str(i))
		caption.add_theme_font_size_override("font_size", 8)
		caption.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
		caption.position = Vector2(x, 2)
		caption.size = Vector2(ICON_SLOT, 12)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_icon_strip.add_child(caption)
		slot.set_meta("caption", caption)
		if icon:
			# Un TextureRect por ícono (dibujarlos en _draw a veces salía en blanco).
			var rect := TextureRect.new()
			rect.texture = icon
			rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			rect.stretch_mode = TextureRect.STRETCH_SCALE
			rect.size = Vector2(16, 16) * ICON_SCALE
			rect.position = (Vector2(ICON_SLOT, ICON_SLOT) - rect.size) / 2.0
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(rect)
		elif i > 0:
			var none := Label.new()
			none.text = "X"
			none.add_theme_font_size_override("font_size", 20)
			none.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))
			none.size = Vector2(ICON_SLOT, ICON_SLOT)
			none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			slot.add_child(none)
		x += ICON_SLOT + gap
		if i == 0:
			var arrow := Label.new()
			arrow.text = ">"
			arrow.add_theme_font_size_override("font_size", 14)
			arrow.add_theme_color_override("font_color", Color.WHITE)
			arrow.position = Vector2(x - 2, 15 + ICON_SLOT / 2.0 - 10)
			_icon_strip.add_child(arrow)
			x += 16.0
	_highlight_icons()


func _highlight_icons() -> void:
	for i in icon_slots.size():
		var selected := i == option_index + 1
		var border := Color(1, 0.95, 0.63) if selected else (Color(0.55, 0.85, 1.0) if i == 0 else Color(0.45, 0.45, 0.5))
		icon_slots[i].add_theme_stylebox_override("panel", _style(border, 3 if selected else 1))


func _show_line() -> void:
	_text.text = _line_bbcode()
	_text.size.x = BOX_RECT.size.x - (206 if not options.is_empty() else 24) - (PORTRAIT_SIZE + 6.0 if portrait else 0.0)
	_shown = 0.0
	_text.visible_characters = 0
	typing = true
	_update_options()


func _line_bbcode() -> String:
	var text := KeyCaps.bbcode(current_text())
	if style_name == "altavoz":
		text = "[shake rate=10.0 level=2 connected=1]%s[/shake]" % text
	if option_index < option_details.size() and option_details[option_index] != "":
		text += "\n[color=#b4b4c4]%s[/color]" % option_details[option_index]
	return text


func _update_options() -> void:
	_options_label.visible = not options.is_empty()
	if not typing and not option_details.is_empty():
		_text.text = _line_bbcode()
		_text.visible_characters = -1
	var text := ""
	for i in options.size():
		var mark := "> " if i == option_index else "   "
		var color := "#fff3a0" if i == option_index else "#ffffff"
		text += "[color=%s]%s%s[/color]\n" % [color, mark, options[i]]
	_options_label.text = text
	if not icon_slots.is_empty():
		_highlight_icons()


func _process(delta: float) -> void:
	if not is_open():
		return
	_time += delta
	if typing:
		var before := int(_shown)
		_shown += delta * CHARS_PER_SECOND
		if int(_shown) / 3 != before / 3:
			Audio.sfx(self, "letra", 0.1)  # Fase 8E: «voz» mientras se escribe
		var total := _text.get_total_character_count()
		_text.visible_characters = int(_shown)
		if _shown >= total:
			_text.visible_characters = -1
			typing = false
	_next_icon.visible = not typing and options.is_empty() and fmod(_time, 1.0) < 0.6
	# Altavoz: la caja tiembla (más fuerte mientras se escribe el texto).
	if style_name == "altavoz":
		var amount := 1.5 if typing else 0.75
		_box.position = Vector2(BOX_RECT.position.x, BOX_RECT.end.y - _box.size.y) \
				+ Vector2(randf_range(-amount, amount), randf_range(-amount, amount))
		_name_tag.position = _box.position + Vector2(0, -_name_tag.size.y - 3)


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var handled := true
	if not options.is_empty() and event.is_action_pressed("ui_up"):
		option_index = wrapi(option_index - 1, 0, options.size())
		_update_options()
	elif not options.is_empty() and event.is_action_pressed("ui_down"):
		option_index = wrapi(option_index + 1, 0, options.size())
		_update_options()
	elif event.is_action_pressed("ui_accept") or (InputMap.has_action("interact") and event.is_action_pressed("interact")) \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		advance()
	elif event.is_action_pressed("ui_cancel") or (InputMap.has_action("pause") and event.is_action_pressed("pause")):
		skip()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()
