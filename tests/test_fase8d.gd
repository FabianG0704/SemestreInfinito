extends SceneTree
## Prueba automática de la Fase 8D: jefes en pixel art con animación de
## derrota y retrato, Altavoz en caja roja que tiembla, pantalla PERDISTE y
## salones con aspecto de aula.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase8d.gd

const BOSSES := {
	"retono_de_zeus": "res://scenes/bosses/retono_de_zeus/retono_de_zeus.tscn",
	"el_experimentalista": "res://scenes/bosses/experimentalista/el_experimentalista.tscn",
	"guardian_del_registro": "res://scenes/bosses/guardian_del_registro/guardian_del_registro.tscn",
	"nodo_maestro": "res://scenes/bosses/nodo_maestro/nodo_maestro.tscn",
	"el_arquitecto": "res://scenes/bosses/el_arquitecto/el_arquitecto.tscn",
	"el_mariscal": "res://scenes/bosses/mariscal/el_mariscal.tscn",
}

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("  [OK]    ", description)
	else:
		_failures += 1
		print("  [FALLA] ", description)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _seconds(value: float) -> void:
	await _frames(int(value * 60.0))


func _run() -> void:
	print("\n=== Prueba Fase 8D: jefes, Altavoz, PERDISTE y salones ===")
	_test_files()
	await _test_boss_art()
	await _test_boss_defeat()
	await _test_altavoz()
	await _test_defeat_screen()
	await _test_classroom()
	await _test_hair()
	await _test_boss_bar_marks()
	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


func _new_game(seed_value: int, story: bool = false) -> Game:
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = ProfileStore.new()
	game.fixed_seed = seed_value
	game.rojo_chance = 0.0
	game.story_enabled = story
	root.add_child(game)
	return game


func _close_story(game: Game) -> void:
	for i in 20:
		await _frames(2)
		if game.story_overlay.is_open():
			game.story_overlay.skip()
		elif i > 2:
			break


# --- 1. Archivos -----------------------------------------------------------------------------------
func _test_files() -> void:
	print("\n1. Archivos")
	var bad: Array[String] = []
	for id: String in BOSSES:
		var sheet: Texture2D = load("res://assets/sprites/bosses/%s.png" % id) if ResourceLoader.exists("res://assets/sprites/bosses/%s.png" % id) else null
		var portrait: Texture2D = load("res://assets/sprites/portraits/%s.png" % id) if ResourceLoader.exists("res://assets/sprites/portraits/%s.png" % id) else null
		if sheet == null or int(sheet.get_width()) % 4 != 0 or portrait == null or portrait.get_size() != Vector2(64, 64):
			bad.append(id)
	_check(bad.is_empty(), "Los 6 jefes tienen su dibujo (4 fotogramas) y su retrato de 64×64 %s" % [bad])
	var missing: Array[String] = []
	for path in ["res://assets/sprites/portraits/altavoz.png", "res://assets/ui/defeat_halo.png", "res://assets/sprites/props/pizarra.png",
			"res://assets/sprites/props/reloj.png", "res://assets/sprites/props/ventana.png", "res://assets/fonts/GochiHand-Regular.ttf"]:
		if not ResourceLoader.exists(path):
			missing.append(path)
	_check(missing.is_empty(), "Existen el retrato del Altavoz, el halo, la pizarra, el reloj, la ventana y la letra a lápiz %s" % [missing])
	var tiles: Texture2D = load("res://assets/tilesets/aula_tiles.png")
	_check(tiles.get_size() == Vector2(128, 32), "Las baldosas del aula siguen siendo 4 de 32×32 (el TileSet no cambia)")


# --- 2. Dibujo de los jefes ------------------------------------------------------------------------
func _test_boss_art() -> void:
	print("\n2. Jefes en pixel art")
	var bad: Array[String] = []
	for id: String in BOSSES:
		var boss: Boss = load(BOSSES[id]).instantiate()
		root.add_child(boss)
		var art := boss.get_node_or_null("Visual/Art") as FrameAnim
		var others_hidden := true
		for child in boss.get_node("Visual").get_children():
			if child != art and child.name != "Definitiva" and (child as CanvasItem).visible:
				others_hidden = false
		if art == null or not art.visible or art.texture == null or art.hframes != 4 or not others_hidden \
				or not art.texture.resource_path.ends_with("%s.png" % id):
			bad.append(id)
		boss.queue_free()
	await _frames(2)
	_check(bad.is_empty(), "Cada jefe se dibuja con su sprite (los polígonos viejos quedan ocultos) %s" % [bad])
	var game := _new_game(42)
	await _frames(3)
	game._load_room(game.layout.boss_cell, Vector2i.ZERO)
	await _seconds(2.8)
	var boss: Boss = game.room.get_boss()
	var art := boss.get_node("Visual/Art") as FrameAnim
	var frames_seen := {}
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 1500:  # tiempo real: la animación va a 2 fps
		await process_frame
		frames_seen[art.frame] = true
	_check(frames_seen.keys().all(func(f: int) -> bool: return f < 2) and frames_seen.size() == 2,
			"En la fase 1 alterna sus 2 fotogramas (%s)" % [frames_seen.keys()])
	boss.is_transitioning = false
	boss.take_hit(int(boss.health.max_health * 0.6), Vector2.ZERO)
	await _frames(30)
	_check(boss.phase == 2 and art.first_frame == 2 and art.frame >= 2, "En la fase 2 cambia al dibujo furioso (fotograma %d)" % art.frame)
	_check(game.announcer.is_showing() and game.announcer.speaker == game.subject.boss_name
			and game.announcer._portrait.visible and game.announcer._portrait.texture == game.subject.get_boss_portrait()
			and not paused, "Al cambiar de fase, el jefe habla con su retrato (sin pausar el combate)")
	game.queue_free()
	await _frames(2)


# --- 3. Derrota del jefe: animación y retrato ------------------------------------------------------
func _test_boss_defeat() -> void:
	print("\n3. Animación al vencer a un jefe")
	var game := _new_game(42, true)
	await _close_story(game)
	game.player.health.set_max_health(999)
	game._load_room(game.layout.boss_cell, Vector2i.ZERO)
	await _seconds(2.8)
	await _close_story(game)
	var boss: Boss = game.room.get_boss()
	var boss_art_texture := (boss.get_node("Visual/Art") as Sprite2D).texture
	boss.is_transitioning = false
	boss.take_hit(99999, Vector2.ZERO)
	await _frames(4)
	var fx: BossDefeatFx = null
	for child in game.room.get_children():
		if child is BossDefeatFx:
			fx = child
	_check(fx != null and fx.sprite.texture == (boss_art_texture as Texture2D),
			"Al vencerlo queda su animación de derrota en la sala")
	_check(game.dialog.is_open() and game.dialog.speaker == game.subject.boss_name and game.dialog._portrait_rect.visible
			and game.dialog._portrait_rect.texture == game.subject.get_boss_portrait(),
			"Dice su frase en la caja de diálogo, con su retrato")
	var t0 := fx.time if fx else 0.0
	await _frames(40)
	_check(paused and fx != null and fx.time > t0 + 0.4 and fx.stamp.visible, "La animación sigue con el juego en pausa y sale el sello «APROBADO»")
	game.dialog.skip()
	await _seconds(3.2)
	_check(not is_instance_valid(fx), "La animación termina y desaparece")
	game.queue_free()
	paused = false
	await _frames(2)


# --- 4. Altavoz ------------------------------------------------------------------------------------
func _test_altavoz() -> void:
	print("\n4. Altavoz")
	var game := _new_game(42, true)
	await _close_story(game)
	game._start_block(1)
	await _frames(3)
	var box := game.announcer
	_check(box.is_showing() and box.speaker == "Altavoz" and box.style_name == "altavoz" and box.text == game.announcement(1)
			and box._portrait.visible and box._portrait.texture == Game.ALTAVOZ_PORTRAIT and not paused,
			"Al empezar el bloque 2, el Altavoz habla con su retrato (sin pausar)")
	var style := box._box.get_theme_stylebox("panel") as StyleBoxFlat
	var positions := {}
	for i in 10:
		await process_frame
		positions[box._box.position] = true
	_check(style.bg_color.r > style.bg_color.g * 3.0 and positions.size() > 3 and box._label.text.begins_with("[shake"),
			"La caja es roja, tiembla y el texto se sacude")
	await _seconds(6.0)
	_check(not box.is_showing(), "Se cierra sola a los pocos segundos")
	# En las escenas de historia
	game.story_overlay.play([{"style": "altavoz", "kind": "Altavoces", "title": "ATENCIÓN", "body": "Prueba"}])
	await _frames(3)
	var overlay := game.story_overlay
	var panel_positions := {}
	for i in 10:
		await process_frame
		panel_positions[overlay._panel.position] = true
	_check(overlay._portrait.visible and overlay._style_box.bg_color.r > overlay._style_box.bg_color.g * 3.0 and panel_positions.size() > 3,
			"En las escenas de historia el Altavoz también es rojo, con retrato, y tiembla")
	overlay.skip()
	await _frames(2)
	# Caja de diálogo con estilo altavoz
	game.dialog.say("Altavoz", ["¡Atención!"], Game.ALTAVOZ_PORTRAIT, "altavoz")
	var dialog_positions := {}
	for i in 10:
		await process_frame
		dialog_positions[game.dialog._box.position] = true
	_check(game.dialog._portrait_rect.visible and dialog_positions.size() > 3, "La caja de diálogo también sabe temblar con el retrato del Altavoz")
	game.dialog.skip()
	await _frames(2)
	game.dialog.say("Porti_lla", ["Hola"])
	await _frames(2)
	_check(not game.dialog._portrait_rect.visible and (game.dialog._box.get_theme_stylebox("panel") as StyleBoxFlat).bg_color == DialogBox.FILL,
			"Sin retrato ni estilo, la caja sigue siendo la negra de siempre")
	game.dialog.skip()
	game.queue_free()
	paused = false
	await _frames(2)


# --- 5. PERDISTE -----------------------------------------------------------------------------------
func _test_defeat_screen() -> void:
	print("\n5. Pantalla SEMESTRE REPROBADO")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = ProfileStore.new()
	game.profile.set_look({"character": "vale", "color": 1})
	game.fixed_seed = 21
	game.rojo_chance = 0.0
	game.story_enabled = false
	root.add_child(game)
	await _frames(3)
	game.player.health.take_damage(99)
	await _frames(2)
	var screen := game.end_screen
	var atlas := screen.fallen_body.texture as AtlasTexture
	_check(screen.visible and screen.defeat_art.visible and screen.lost_label.text.replace("\n", " ") == "SEMESTRE REPROBADO"
			and screen.lost_label.get_theme_font("font") == EndScreen.HAND_FONT,
			"Al perder sale «SEMESTRE REPROBADO» con letra a lápiz (antes «PERDISTE»)")
	_check(atlas != null and atlas.atlas.resource_path.contains("vale") and screen.fallen_body.material is ShaderMaterial
			and is_equal_approx(screen.fallen_body.rotation, -PI / 2.0),
			"Se ve el cuerpo caído de tu personaje (Vale, con su color)")
	_check(_Panel_color_alpha(screen) < 0.5 and screen.lost_label.visible_ratio < 0.5, "Empieza transparente: la pantalla se va oscureciendo")
	await _seconds(3.0)
	_check(is_equal_approx(_Panel_color_alpha(screen), 1.0) and is_equal_approx(screen.lost_label.visible_ratio, 1.0)
			and is_equal_approx(_Box_alpha(screen), 1.0), "Luego todo queda oscuro, el título escrito y aparecen los datos y botones")
	_check(screen.restart_button.visible and screen.title_button.visible, "Los botones de siempre siguen ahí")
	screen.show_victory(1, 1, 1, 1, "Matemáticas")
	_check(not screen.defeat_art.visible and screen.title_label.visible and is_equal_approx(_Box_alpha(screen), 1.0),
			"Las pantallas de aprobado no usan la escena de la derrota")
	game.queue_free()
	paused = false
	await _frames(2)


func _Panel_color_alpha(screen: EndScreen) -> float:
	return (screen.get_node("Panel") as ColorRect).color.a


func _Box_alpha(screen: EndScreen) -> float:
	return (screen.get_node("Panel/Box") as Control).modulate.a


# --- 6. Salones tipo aula ---------------------------------------------------------------------------
func _test_classroom() -> void:
	print("\n6. Salones tipo aula")
	var game := _new_game(42)
	await _frames(3)
	var room := game.room
	var has_board := false
	for child in room.decor.get_children():
		if child is Sprite2D and (child as Sprite2D).texture == Room.BOARD_TEXTURE:
			has_board = true
	_check(has_board and room.decor.get_parent() == room.tiles, "La sala tiene pizarra en la pared de arriba (y toma el color de la materia)")
	_check(room.board_label.text == "Bienvenido (otra vez)", "En la sala inicial la pizarra dice «%s»" % room.board_label.text)
	game._load_room(game.layout.boss_cell, Vector2i.ZERO)
	await _frames(3)
	_check(game.room.board_label.text == "PARCIAL: %s" % game.subject.display_name, "En el Aula de parciales: «%s»" % game.room.board_label.text)
	# El hueco de la puerta de arriba va de x = 288 a x = 352.
	var covers_door := false
	for child in game.room.decor.get_children():
		if child is Sprite2D:
			var sprite := child as Sprite2D
			var left := sprite.position.x - (0.0 if not sprite.centered else sprite.texture.get_width() / 2.0)
			var right := left + sprite.texture.get_width()
			covers_door = covers_door or (right > 288 and left < 352)
	_check(not covers_door, "La decoración no tapa los huecos de las puertas")
	game.queue_free()
	await _frames(2)


# --- 7. Peinado editable de la estudiante original (pedido tras la 8C) -------------------------------
func _test_hair() -> void:
	print("\n7. Peinado de la estudiante original")
	var missing: Array[String] = []
	for hair in PlayerLook.HAIRS.slice(1):
		for anim in PlayerLook.SHEET_ANIMS:
			var path := "res://assets/sprites/students/estudiante/%s_%s.png" % [anim, hair["id"]]
			var tex := load(path) as Texture2D
			if tex == null or tex.get_size() != Vector2(160, 384):
				missing.append(path.get_file())
	_check(missing.is_empty(), "Hay hoja (idle/walk/attack, 40×48 × 4×8) para cada peinado %s" % [missing])
	var title: TitleScreen = load("res://scenes/ui/title_screen.tscn").instantiate()
	title.profile = ProfileStore.new()
	root.add_child(title)
	await process_frame
	title.choose(1)
	_check(TitleScreen.CUSTOM_ROWS[4] == "PELO" and TitleScreen.CUSTOM_ROWS[TitleScreen.ROW_DONE] == "LISTO",
			"PERSONALIZAR tiene la fila PELO (antes de LISTO)")
	title.change_custom(4, 1)
	_check(int(title.look.get("hair", 0)) == 0 and PlayerLook.hair_name(title.look) == "Solo la Estudiante",
			"Con otro personaje el peinado no cambia (es solo de la original)")
	title.look["character"] = "estudiante"
	title.change_custom(4, 1)
	var sheet := title._preview.get_node("Sheet") as Sprite2D
	_check(PlayerLook.hair_name(title.look) == "Rizado" and sheet.texture.resource_path.ends_with("idle_rizado.png"),
			"Con la estudiante, izquierda/derecha cambia el peinado a Rizado y la vista previa lo muestra")
	title.change_custom(4, 2)
	_check(PlayerLook.hair_name(title.look) == "Coleta", "Recorre los 4 peinados (Trenzas, Rizado, Corto, Coleta)")
	title.change_custom(4, 1)
	_check(int(title.look["hair"]) == 0 and sheet.texture.resource_path.ends_with("/idle.png"), "Y vuelve a Trenzas (la hoja de siempre)")
	title.change_custom(4, 1)
	title.close_subview()
	_check(int(title.profile.get_look().get("hair", -1)) == 1, "El peinado elegido se guarda en el perfil")
	title.queue_free()
	await process_frame
	_check(PlayerLook.sanitize({"character": "estudiante", "hair": 99})["hair"] == PlayerLook.HAIRS.size() - 1
			and PlayerLook.sanitize({})["hair"] == 0, "Un guardado viejo (sin peinado) o roto se corrige solo")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = ProfileStore.new()
	game.profile.set_look({"character": "estudiante", "hair": 1, "accessory": 1, "color": 0, "name": "Prueba"})
	game.fixed_seed = 3
	root.add_child(game)
	await _frames(3)
	var player_sheet := game.player.get_node("Visual/Sheet") as Sprite2D
	_check(player_sheet.texture.resource_path.ends_with("_rizado.png")
			and game.player._sheet_textures["walk"].resource_path.ends_with("walk_rizado.png")
			and (player_sheet.get_node("Accessory") as Sprite2D).texture != null,
			"En la partida la estudiante sale con el pelo rizado (y su gorra encima)")
	game.queue_free()
	await _frames(2)
	var copy_look := {"character": "estudiante", "hair": 3}
	var end_atlas: Texture2D = load(PlayerLook.sheet_path(copy_look, "idle"))
	_check(end_atlas != null and end_atlas.resource_path.ends_with("idle_coleta.png"), "PERDISTE y la presentación usan la misma hoja del peinado")


# --- 8. Barra de vida del jefe con una marca por fase -------------------------------------------------
func _test_boss_bar_marks() -> void:
	print("\n8. Marcas de fase en la barra del jefe")
	var expected := {}
	for id: String in BOSSES:
		var boss: Boss = load(BOSSES[id]).instantiate()
		expected[id] = boss.phase_thresholds.size()
		boss.free()
	_check(expected["el_mariscal"] == 2 and expected["retono_de_zeus"] == 1, "Fases por jefe: %s" % [expected])
	var game := _new_game(42)
	await _frames(3)
	game._load_room(game.layout.boss_cell, Vector2i.ZERO)
	await _seconds(2.8)
	var boss: Boss = game.room.get_boss()
	var hud: Hud = game.hud
	var xs: Array = hud.phase_marks.map(func(m: ColorRect) -> float: return m.position.x)
	var want: Array = boss.phase_thresholds.map(func(f: float) -> float: return Hud.BOSS_BAR_WIDTH * f)
	var ok := xs.size() == want.size()
	for i in mini(xs.size(), want.size()):
		ok = ok and absf(xs[i] - want[i]) < 1.0
	var old_mark := hud.boss_bar.get_node_or_null("PhaseMark") as CanvasItem
	_check(ok and (old_mark == null or not old_mark.visible),
			"La barra de %s tiene %d marca(s), justo donde cambia de fase %s" % [game.subject.boss_name, xs.size(), xs])
	hud.show_boss_bar("Prueba", [0.66, 0.33])
	_check(hud.phase_marks.size() == 2 and absf(hud.phase_marks[0].position.x - 262.68) < 1.0
			and absf(hud.phase_marks[1].position.x - 131.34) < 1.0, "Un jefe de 3 fases muestra 2 marcas (al 66 % y al 33 %), no una en la mitad")
	hud.show_boss_bar("Quiz")
	await process_frame
	_check(hud.phase_marks.is_empty() and hud.boss_bar.get_children().filter(
			func(c: Node) -> bool: return c is ColorRect and c.name != "Back" and c.name != "Fill" and c.visible and not c.is_queued_for_deletion()).is_empty(),
			"El Quiz (una sola fase) no muestra ninguna marca")
	game.queue_free()
	await _frames(2)
