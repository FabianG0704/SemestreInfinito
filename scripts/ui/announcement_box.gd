class_name AnnouncementBox
extends CanvasLayer
## Fase 8D: aviso que NO pausa el juego, arriba de la pantalla, con retrato.
##   - Altavoz (style "altavoz"): caja roja que tiembla y texto que se sacude,
##     como un altavoz a todo volumen.
##   - Jefes al cambiar de fase: caja negra con su retrato.
## Se cierra solo pasados unos segundos.

const BOX_RECT := Rect2(110, 44, 420, 60)
const PORTRAIT_SIZE := 52.0
const FILL := Color(0, 0, 0, 0.92)
const BORDER := Color(1, 1, 1)
const ALTAVOZ_FILL := Color(0.32, 0.03, 0.06, 0.95)
const ALTAVOZ_BORDER := Color(1, 0.45, 0.45)

## Lo leen las pruebas.
var speaker: String = ""
var text: String = ""
var style_name: String = ""
var time_left: float = 0.0

var _box: Panel
var _portrait: TextureRect
var _name: Label
var _label: RichTextLabel
var _shown: float = 0.0


func _ready() -> void:
	layer = 11
	_box = Panel.new()
	_box.size = BOX_RECT.size
	_box.position = BOX_RECT.position
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_portrait = TextureRect.new()
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.stretch_mode = TextureRect.STRETCH_SCALE
	_portrait.size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait.position = Vector2(4, 4)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_portrait)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 9)
	_name.position = Vector2(PORTRAIT_SIZE + 12, 3)
	_box.add_child(_name)
	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.scroll_active = false
	_label.position = Vector2(PORTRAIT_SIZE + 12, 17)
	_label.size = Vector2(BOX_RECT.size.x - PORTRAIT_SIZE - 20, BOX_RECT.size.y - 20)
	_label.add_theme_font_size_override("normal_font_size", 10)
	_label.add_theme_color_override("default_color", Color.WHITE)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_label)
	hide()


func announce(p_speaker: String, p_text: String, portrait: Texture2D = null, p_style: String = "", seconds: float = 4.0) -> void:
	speaker = p_speaker
	text = p_text
	style_name = p_style
	if p_style == "altavoz":
		Audio.sfx(self, "altavoz")
	time_left = seconds
	_shown = 0.0
	var altavoz := style_name == "altavoz"
	var style := StyleBoxFlat.new()
	style.bg_color = ALTAVOZ_FILL if altavoz else FILL
	style.border_color = ALTAVOZ_BORDER if altavoz else BORDER
	style.set_border_width_all(3 if altavoz else 2)
	_box.add_theme_stylebox_override("panel", style)
	_portrait.texture = portrait
	_portrait.visible = portrait != null
	var left := (PORTRAIT_SIZE + 12.0) if portrait else 10.0
	_name.position.x = left
	_label.position.x = left
	_label.size.x = BOX_RECT.size.x - left - 8.0
	_name.text = speaker.to_upper()
	_name.add_theme_color_override("font_color", Color(1, 0.75, 0.75) if altavoz else Color(1, 0.93, 0.6))
	_label.text = "[shake rate=10.0 level=2 connected=1]%s[/shake]" % p_text if altavoz else p_text
	_label.visible_characters = 0
	show()


func is_showing() -> bool:
	return visible


func _process(delta: float) -> void:
	if not visible:
		return
	time_left -= delta
	_shown += delta * 50.0
	_label.visible_characters = int(_shown)
	if style_name == "altavoz":
		var amount := 1.5 if _shown < text.length() else 0.75
		_box.position = BOX_RECT.position + Vector2(randf_range(-amount, amount), randf_range(-amount, amount))
	else:
		_box.position = BOX_RECT.position
	if time_left <= 0.0:
		hide()
