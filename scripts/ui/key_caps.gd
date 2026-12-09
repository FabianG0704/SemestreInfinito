class_name KeyCaps
extends RefCounted
## Fase 8A: muestra las teclas como teclas de verdad (iconos de pixel art en
## assets/ui/keys/, generados con tools/make_keycaps.py) en vez de escribir
## «ENTER» o «ESC».
##
## En los textos se escribe la tecla entre llaves: "{enter} continuar · {esc} saltar".
##   - RichTextLabel: usa KeyCaps.bbcode(texto).
##   - Dibujo propio (_draw): usa KeyCaps.draw_line_with_keys(...).
##   - Botones: KeyCaps.texture("r") como icono.

const DIR := "res://assets/ui/keys/"
const NAMES: Array[String] = ["e", "r", "p", "w", "a", "s", "d", "up", "down", "left", "right", "esc", "enter", "space", "x"]
## Separación entre una tecla y el texto que la sigue.
const GAP := 3.0

static var _cache: Dictionary = {}


static func texture(key_name: String) -> Texture2D:
	var key := key_name.to_lower()
	if not key in NAMES:
		return null
	if not _cache.has(key):
		_cache[key] = load(DIR + key + ".png")
	return _cache[key]


## Convierte "{e} Recoger" en BBCode con la imagen de la tecla.
static func bbcode(text: String) -> String:
	var result := text
	for key in NAMES:
		result = result.replace("{%s}" % key, "[img=center]%s%s.png[/img]" % [DIR, key])
	return result


## Quita las llaves y deja el nombre de la tecla en texto plano (para registros y pruebas).
static func plain(text: String) -> String:
	var result := text
	for key in NAMES:
		result = result.replace("{%s}" % key, "[%s]" % key.to_upper())
	return result


## Parte un texto en trozos: [["texto", null], ["", textura], ...].
static func split(text: String) -> Array:
	var parts: Array = []
	var rest := text
	while rest != "":
		var open := rest.find("{")
		var close := rest.find("}", open) if open >= 0 else -1
		if open < 0 or close < 0:
			parts.append([rest, null])
			break
		var key := rest.substr(open + 1, close - open - 1)
		var tex := texture(key)
		if tex == null:
			parts.append([rest.substr(0, close + 1), null])
		else:
			if open > 0:
				parts.append([rest.substr(0, open), null])
			parts.append(["", tex])
		rest = rest.substr(close + 1)
	return parts


## Ancho en píxeles de un texto con teclas.
static func width(font: Font, text: String, font_size: int) -> float:
	var w := 0.0
	for part: Array in split(text):
		if part[1] != null:
			w += (part[1] as Texture2D).get_width() + GAP
		else:
			w += font.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return w


## Dibuja una línea con teclas. `pos` es la línea base del texto (como draw_string).
static func draw_line_with_keys(canvas: CanvasItem, font: Font, pos: Vector2, text: String,
		font_size: int, color: Color, centered: bool = false) -> void:
	var x := pos.x - (width(font, text, font_size) / 2.0 if centered else 0.0)
	for part: Array in split(text):
		if part[1] != null:
			var tex: Texture2D = part[1]
			canvas.draw_texture(tex, Vector2(x, pos.y - font_size * 0.5 - tex.get_height() * 0.5 - 1.0).round())
			x += tex.get_width() + GAP
		else:
			canvas.draw_string(font, Vector2(x, pos.y), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
			x += font.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
