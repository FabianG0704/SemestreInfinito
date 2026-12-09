class_name PlayerLook
extends RefCounted
## Personalización del protagonista (personaje, color, nombre y accesorio).
## Se guarda en el perfil.
##
## Fase 8C: además de la estudiante original se puede jugar con los 8
## estudiantes dibujados por el equipo. Cada grupo lanza algo distinto:
## góticos piercings, nerds laptops, puppys billetes; los ñeros y la original,
## lápices. El color cambia la ropa con un shader.
## Corrección 8C: todos usan hojas de cuadros de 40×48 del mismo tamaño
## (tools/normalize_students.py), y la estudiante original se redibujó con ese
## estilo (tools/make_estudiante.py). Los accesorios son hojas que se dibujan
## encima y solo existen para ella (están dibujados para su cabeza).

const COLORS: Array[Dictionary] = [
	{"name": "Celeste", "color": Color(0.36, 0.72, 0.98)},
	{"name": "Rosado", "color": Color(0.98, 0.52, 0.76)},
	{"name": "Menta", "color": Color(0.42, 0.9, 0.68)},
	{"name": "Amarillo", "color": Color(0.98, 0.86, 0.32)},
	{"name": "Naranja", "color": Color(0.98, 0.58, 0.26)},
	{"name": "Lila", "color": Color(0.7, 0.56, 0.98)},
	{"name": "Rojo", "color": Color(0.9, 0.28, 0.3)},
	{"name": "Gris", "color": Color(0.72, 0.74, 0.78)},
	{"name": "Original", "color": Color(1, 1, 1)},
]
## Índice de "Original": la ropa con sus colores de siempre.
const ORIGINAL_COLOR := 8
const ACCESSORIES: Array[String] = ["Ninguno", "Gorra", "Lentes", "Audífonos"]
## Peinados de la estudiante original (pedido tras la 8C). El 0 usa idle.png;
## los demás, idle_<id>.png (tools/make_estudiante.py).
const HAIRS: Array[Dictionary] = [
	{"id": "trenzas", "name": "Trenzas"},
	{"id": "rizado", "name": "Rizado"},
	{"id": "corto", "name": "Corto"},
	{"id": "coleta", "name": "Coleta"},
]
const DEFAULT_NAME := "Estudiante"
const MAX_NAME_LENGTH := 12
const DEFAULT_CHARACTER := "nicolas"

## Qué lanza cada grupo.
const SHOTS := {
	"lapiz": ["res://assets/sprites/projectiles/lapiz.png", "res://assets/sprites/projectiles/lapiz_critico.png"],
	"piercing": ["res://assets/sprites/projectiles/piercing.png", "res://assets/sprites/projectiles/piercing_critico.png"],
	"laptop": ["res://assets/sprites/projectiles/laptop.png", "res://assets/sprites/projectiles/laptop_critico.png"],
	"billete": ["res://assets/sprites/projectiles/billete.png", "res://assets/sprites/projectiles/billete_critico.png"],
}

## Personajes. "recolor": qué píxeles son la ropa (tono 0..360, saturación y
## brillo 0..1). hue [a, b] con a > b da la vuelta por el rojo.
const CHARACTERS: Array[Dictionary] = [
	{"id": "nicolas", "name": "Nicolas", "group": "Gótico", "shot": "piercing",
		"recolor": {"hue": [0, 360], "sat": [0.0, 0.3], "val": [0.12, 0.42]}},
	{"id": "morgan", "name": "Morgan", "group": "Gótica", "shot": "piercing",
		"recolor": {"hue": [0, 360], "sat": [0.0, 0.3], "val": [0.12, 0.42]}},
	{"id": "json", "name": "JSON", "group": "Nerd", "shot": "laptop",
		"recolor": {"hue": [120, 200], "sat": [0.15, 1.0], "val": [0.15, 0.9]}},
	{"id": "python", "name": "Python", "group": "Nerd", "shot": "laptop",
		"recolor": {"hue": [28, 70], "sat": [0.1, 0.6], "val": [0.25, 0.8]}},
	{"id": "jonatan", "name": "Jonatan", "group": "Puppy", "shot": "billete",
		"recolor": {"hue": [195, 250], "sat": [0.25, 1.0], "val": [0.15, 1.0]}},
	{"id": "vale", "name": "Vale", "group": "Puppy", "shot": "billete",
		"recolor": {"hue": [310, 352], "sat": [0.3, 1.0], "val": [0.3, 1.0]}},
	{"id": "kevin", "name": "Kevin", "group": "Ñero", "shot": "lapiz",
		"recolor": {"hue": [340, 12], "sat": [0.45, 1.0], "val": [0.3, 1.0]}},
	{"id": "yuleisy", "name": "Yuleisy", "group": "Ñera", "shot": "lapiz",
		"recolor": {"hue": [290, 345], "sat": [0.3, 1.0], "val": [0.3, 1.0]}},
	{"id": "estudiante", "name": "Estudiante", "group": "Original", "shot": "lapiz",
		"recolor": {"hue": [200, 235], "sat": [0.3, 1.0], "val": [0.25, 1.0]}},
]
const SHEET_ANIMS := ["idle", "walk", "attack", "pickup"]
const RECOLOR_SHADER := preload("res://assets/shaders/recolor.gdshader")


static func default_look() -> Dictionary:
	return {"color": ORIGINAL_COLOR, "name": DEFAULT_NAME, "accessory": 0, "hair": 0, "character": DEFAULT_CHARACTER}


## Corrige valores fuera de rango (por ejemplo, de un guardado editado a mano).
static func sanitize(look: Dictionary) -> Dictionary:
	var result := default_look()
	result["color"] = clampi(int(look.get("color", ORIGINAL_COLOR)), 0, COLORS.size() - 1)
	result["accessory"] = clampi(int(look.get("accessory", 0)), 0, ACCESSORIES.size() - 1)
	result["hair"] = clampi(int(look.get("hair", 0)), 0, HAIRS.size() - 1)
	var name := str(look.get("name", DEFAULT_NAME)).strip_edges().left(MAX_NAME_LENGTH)
	result["name"] = name if name != "" else DEFAULT_NAME
	var character := str(look.get("character", DEFAULT_CHARACTER))
	result["character"] = character if character_index(character) >= 0 else DEFAULT_CHARACTER
	return result


static func character_index(id: String) -> int:
	for i in CHARACTERS.size():
		if CHARACTERS[i]["id"] == id:
			return i
	return -1


static func character_data(look: Dictionary) -> Dictionary:
	var index := character_index(str(look.get("character", DEFAULT_CHARACTER)))
	return CHARACTERS[index if index >= 0 else 0]


## Solo la estudiante original tiene accesorios (gorra, lentes, audífonos).
static func has_accessories(look: Dictionary) -> bool:
	return character_data(look)["id"] == "estudiante"


## Hoja del accesorio elegido para una animación ("" si no lleva).
static func accessory_sheet_path(look: Dictionary, anim: String) -> String:
	var index := clampi(int(look.get("accessory", 0)), 0, ACCESSORIES.size() - 1)
	if index == 0 or not has_accessories(look):
		return ""
	var kind: String = ["", "gorra", "lentes", "audifonos"][index]
	return "res://assets/sprites/students/estudiante/acc_%s_%s.png" % [kind, anim]


static func sheet_path(look: Dictionary, anim: String) -> String:
	var id: String = character_data(look)["id"]
	var hair := hair_index(look)
	if id == "estudiante" and hair > 0:
		return "res://assets/sprites/students/estudiante/%s_%s.png" % [anim, HAIRS[hair]["id"]]
	return "res://assets/sprites/students/%s/%s.png" % [id, anim]


static func hair_index(look: Dictionary) -> int:
	return clampi(int(look.get("hair", 0)), 0, HAIRS.size() - 1)


static func hair_name(look: Dictionary) -> String:
	if not has_accessories(look):
		return "Solo la Estudiante"
	return HAIRS[hair_index(look)]["name"]


## Nombre para PERSONALIZAR (sin el grupo: pedido tras la 8C).
static func character_label(look: Dictionary) -> String:
	return character_data(look)["name"]


## [textura normal, textura del crítico] de lo que lanza este personaje.
static func shot_textures(look: Dictionary) -> Array:
	var paths: Array = SHOTS[character_data(look)["shot"]]
	return [load(paths[0]), load(paths[1])]


## Nombre de lo que lanza, para la pantalla de PERSONALIZAR.
static func shot_name(look: Dictionary) -> String:
	return {"lapiz": "lápices", "piercing": "piercings", "laptop": "laptops", "billete": "billetes"}[character_data(look)["shot"]]


static func body_color(look: Dictionary) -> Color:
	return COLORS[clampi(int(look.get("color", 0)), 0, COLORS.size() - 1)]["color"]


static func color_name(look: Dictionary) -> String:
	return COLORS[clampi(int(look.get("color", 0)), 0, COLORS.size() - 1)]["name"]


static func accessory_name(look: Dictionary) -> String:
	if not has_accessories(look):
		return "Solo la Estudiante"
	return ACCESSORIES[clampi(int(look.get("accessory", 0)), 0, ACCESSORIES.size() - 1)]


## Pone el personaje en un nodo Visual: la hoja (Sheet) en reposo de frente,
## con el color de ropa, y encima el accesorio (Sheet/Accessory).
static func apply(visual: Node2D, look: Dictionary) -> void:
	var sheet := visual.get_node("Sheet") as Sprite2D
	sheet.visible = true
	sheet.texture = load(sheet_path(look, "idle"))
	sheet.frame = 0
	sheet.material = recolor_material(look)
	var accessory := sheet.get_node_or_null("Accessory") as Sprite2D
	if accessory:
		var path := accessory_sheet_path(look, "idle")
		accessory.texture = load(path) if path != "" else null
		accessory.frame = 0


## Material que cambia el color de la ropa (null con el color Original).
static func recolor_material(look: Dictionary) -> ShaderMaterial:
	var rule: Dictionary = character_data(look)["recolor"]
	var color_index := clampi(int(look.get("color", ORIGINAL_COLOR)), 0, COLORS.size() - 1)
	if rule.is_empty() or color_index == ORIGINAL_COLOR:
		return null
	var material := ShaderMaterial.new()
	material.shader = RECOLOR_SHADER
	material.set_shader_parameter("enabled", true)
	material.set_shader_parameter("target_hue", body_color(look).h)
	material.set_shader_parameter("hue_range", Vector2(rule["hue"][0] / 360.0, rule["hue"][1] / 360.0))
	material.set_shader_parameter("sat_range", Vector2(rule["sat"][0], rule["sat"][1]))
	material.set_shader_parameter("val_range", Vector2(rule["val"][0], rule["val"][1]))
	# El gris no tiene tono: la ropa queda sin color.
	material.set_shader_parameter("min_sat_out", -1.0 if COLORS[color_index]["name"] == "Gris" else 0.45)
	return material
