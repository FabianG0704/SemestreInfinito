extends SceneTree
## Herramienta: genera la textura provisional de baldosas y el TileSet del aula.
## Solo hace falta volver a ejecutarla si cambias los colores o los tipos de baldosa.
##   Paso 1: godot --headless --path . -s res://tools/generar_tileset.gd -- textura
##   Paso 2: godot --headless --path . --import
##   Paso 3: godot --headless --path . -s res://tools/generar_tileset.gd -- tileset
##
## Baldosas del atlas (x, 0):  0 suelo · 1 pared · 2 pupitre · 3 suelo de puerta

const TILE := 32
const TEXTURE_PATH := "res://assets/tilesets/aula_tiles.png"
const TILESET_PATH := "res://resources/tilesets/aula_tileset.tres"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "textura" in args:
		_make_texture()
	elif "tileset" in args:
		_make_tileset()
	else:
		push_error("Indica 'textura' o 'tileset' después de --")
	quit()


func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), c)


func _make_texture() -> void:
	var img := Image.create(TILE * 4, TILE, false, Image.FORMAT_RGBA8)
	var floor_c := Color(0.14, 0.15, 0.2)
	var line_c := Color(0.17, 0.18, 0.24)
	# 0: suelo con junta de baldosa
	_rect(img, 0, 0, TILE, TILE, floor_c)
	_rect(img, 31, 0, 1, TILE, line_c)
	_rect(img, 0, 31, TILE, 1, line_c)
	_rect(img, 9, 13, 1, 1, line_c)
	_rect(img, 22, 24, 1, 1, line_c)
	# 1: pared de ladrillo
	var ox := TILE
	_rect(img, ox, 0, TILE, TILE, Color(0.27, 0.27, 0.34))
	_rect(img, ox, 0, TILE, 2, Color(0.36, 0.36, 0.44))
	_rect(img, ox, 30, TILE, 2, Color(0.19, 0.19, 0.25))
	for row in [10, 20]:
		_rect(img, ox, row, TILE, 1, Color(0.22, 0.22, 0.28))
	_rect(img, ox + 15, 2, 1, 8, Color(0.22, 0.22, 0.28))
	_rect(img, ox + 7, 11, 1, 9, Color(0.22, 0.22, 0.28))
	_rect(img, ox + 23, 11, 1, 9, Color(0.22, 0.22, 0.28))
	_rect(img, ox + 15, 21, 1, 9, Color(0.22, 0.22, 0.28))
	# 2: pupitre sobre suelo
	ox = TILE * 2
	_rect(img, ox, 0, TILE, TILE, floor_c)
	_rect(img, ox + 2, 6, 28, 20, Color(0.45, 0.32, 0.2))
	_rect(img, ox + 2, 22, 28, 4, Color(0.33, 0.22, 0.13))
	_rect(img, ox + 4, 26, 2, 4, Color(0.2, 0.14, 0.09))
	_rect(img, ox + 26, 26, 2, 4, Color(0.2, 0.14, 0.09))
	# 3: suelo oscuro bajo las puertas
	ox = TILE * 3
	_rect(img, ox, 0, TILE, TILE, Color(0.1, 0.1, 0.14))
	var err := img.save_png(ProjectSettings.globalize_path(TEXTURE_PATH))
	print("Textura guardada: ", TEXTURE_PATH, " (", error_string(err), ")")


func _make_tileset() -> void:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, 1)  # capa "mundo"
	tile_set.set_physics_layer_collision_mask(0, 0)

	var source := TileSetAtlasSource.new()
	source.texture = load(TEXTURE_PATH)
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, 0)
	for x in 4:
		source.create_tile(Vector2i(x, 0))

	var half := TILE / 2.0
	var square := PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	for x in [1, 2]:  # pared y pupitre bloquean
		var data := source.get_tile_data(Vector2i(x, 0), 0)
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, square)

	var err := ResourceSaver.save(tile_set, TILESET_PATH)
	print("TileSet guardado: ", TILESET_PATH, " (", error_string(err), ")")
