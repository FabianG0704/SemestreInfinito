extends SceneTree
## Prueba automática de la Fase 8E y de la 2.ª ronda de correcciones 8D:
## cabezas más pequeñas, brazos levantados al recoger, Tu reflejo animado y más
## arriba, nombres de jefes enteros, objetos sobre las mesas, ventanilla con el
## funcionario sin rostro, varios perfiles, música y sonido, y exportación.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase8e.gd

const STUDENTS := ["nicolas", "morgan", "json", "python", "jonatan", "vale", "kevin", "yuleisy"]
const BASE := "user://prueba8e_perfil.json"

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


func _run() -> void:
	print("\n=== Prueba de la Fase 8E (y 2.ª ronda de correcciones 8D) ===")
	_test_heads()
	_test_pickup()
	await _test_reflection()
	await _test_name_tag()
	await _test_desks()
	await _test_cancel_window()
	await _test_profiles()
	await _test_audio()
	_test_export()
	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


func _new_game(seed_value: int, look: Dictionary = {}) -> Game:
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = ProfileStore.new()
	if not look.is_empty():
		game.profile.set_look(look)
	game.fixed_seed = seed_value
	game.rojo_chance = 0.0
	game.story_enabled = false
	root.add_child(game)
	return game


func _bounds(img: Image, rect: Rect2i) -> Rect2i:
	return img.get_region(rect).get_used_rect()


## Ancho máximo de la cabeza (las 10 filas de arriba) dividido por la altura.
func _head_ratio(img: Image, rect: Rect2i) -> float:
	var region := img.get_region(rect)
	var used := region.get_used_rect()
	var widest := 0
	for y in range(used.position.y, used.position.y + 10):
		var first := -1
		var last := -1
		for x in region.get_width():
			if region.get_pixel(x, y).a > 0.1:
				if first < 0:
					first = x
				last = x
		widest = maxi(widest, last - first + 1)
	return float(widest) / float(used.size.y)


# --- 1. Menos cabezones -------------------------------------------------------------
func _test_heads() -> void:
	print("\n1. Personajes menos cabezones")
	var report := {}
	var ok := true
	for id: String in STUDENTS:
		var now := (load("res://assets/sprites/students/%s/idle.png" % id) as Texture2D).get_image()
		var src := Image.load_from_file(ProjectSettings.globalize_path("res://tools/students_src/%s/idle.png" % id))
		var before := _head_ratio(src, Rect2i(0, 0, 32, 48))
		var after := _head_ratio(now, Rect2i(0, 0, 40, 48))
		var used := _bounds(now, Rect2i(0, 0, 40, 48))
		report[id] = "%d%%" % roundi((1.0 - after / before) * 100.0)
		ok = ok and after < before * 0.95 and used.end.y >= 44 and used.size.y >= 38
	_check(ok, "La cabeza es más angosta respecto a la altura y siguen midiendo lo mismo: %s" % [report])


# --- 2. Brazos arriba al recoger -------------------------------------------------------
func _test_pickup() -> void:
	print("\n2. Animación de recoger con los brazos levantados")
	var ok := true
	for id: String in STUDENTS:
		var idle := (load("res://assets/sprites/students/%s/idle.png" % id) as Texture2D).get_image()
		var pick := (load("res://assets/sprites/students/%s/pickup.png" % id) as Texture2D).get_image()
		var top := _bounds(idle, Rect2i(0, 0, 40, 48)).position.y
		var hold := pick.get_region(Rect2i(80, 0, 40, 48))
		var hands := 0
		for y in top:
			for x in 40:
				if hold.get_pixel(x, y).a > 0.5:
					hands += 1
		# A la altura de la cintura ya no hay brazos colgando: el cuadro es más angosto
		var waist := top + 26
		var w_idle := _row_width(idle.get_region(Rect2i(0, 0, 40, 48)), waist)
		var w_hold := _row_width(hold, waist)
		# (si el pelo largo cuelga hasta la cintura, como el de Vale, se mira
		# que ya no estén las manos a los lados)
		ok = ok and hands >= 6 and (w_hold < w_idle or _side_skin(hold, top) < _side_skin(idle.get_region(Rect2i(0, 0, 40, 48)), top))
	_check(ok, "En los 8 personajes las manos quedan sobre la cabeza y los brazos ya no cuelgan")
	_check(Player.HELD_ITEM_Y_PICKUP > -38.0, "El objeto se dibuja justo sobre las manos (%d)" % int(Player.HELD_ITEM_Y_PICKUP))


## Píxeles color piel en los bordes del cuerpo a la altura de las manos caídas.
func _side_skin(img: Image, top: int) -> int:
	var used := img.get_used_rect()
	var count := 0
	for y in range(top + 20, mini(top + 32, img.get_height())):
		for x in range(used.position.x, used.end.x):
			if x > used.position.x + 5 and x < used.end.x - 6:
				continue
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.r8 > 150 and c.r8 > c.g8 and c.g8 > c.b8 and c.r8 - c.b8 > 40:
				count += 1
	return count


func _row_width(img: Image, y: int) -> int:
	var first := -1
	var last := -1
	for x in img.get_width():
		if img.get_pixel(x, y).a > 0.1:
			if first < 0:
				first = x
			last = x
	return last - first + 1 if first >= 0 else 0


# --- 3. Tu reflejo ------------------------------------------------------------------------
func _test_reflection() -> void:
	print("\n3. Tu reflejo: más arriba y con las animaciones del personaje")
	var game := _new_game(11, {"character": "vale"})
	await _frames(3)
	for e in root.get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	game.player.health.set_max_health(999)
	var boss: ElReflejo = load("res://scenes/bosses/reflejo/el_reflejo.tscn").instantiate()
	boss.look = game.player.look
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	game.room.add_enemy(boss, Vector2(420, 120), game.player, rng)
	await _frames(2)
	var art := boss.get_node("Visual/Art") as Sprite2D
	var feet := art.position.y + (float(art.get_meta("feet_row", 48)) - 24.0) * art.scale.y
	_check(feet <= 8.0 and feet >= -4.0, "Los pies quedan sobre su sombra (a %d px del centro; antes 17)" % int(feet))
	game.vs_screen.show_vs(game.player, boss, "X", "TU REFLEJO", "", 1.0)
	var copy_h := 48.0 * art.scale.y * game.vs_screen._boss_copy.scale.y
	_check(copy_h <= 170.0 and copy_h >= 120.0, "En el VS mide %d px (antes salía enorme y hundido)" % int(copy_h))
	game.vs_screen.hide()
	game.player.global_position = Vector2(200, 230)
	for i in 420:
		await physics_frame
		if boss.anims_used.size() == 3:
			break
	_check(boss.anims_used.has("walk") and boss.anims_used.has("attack") and boss.anims_used.has("idle"),
			"Usa reposo, caminar y lanzar del personaje: %s" % [boss.anims_used.keys()])
	_check(art.texture.resource_path.contains("/vale/"), "Con el dibujo del personaje elegido")
	game.queue_free()
	await _frames(2)


# --- 4. Nombre de los jefes ----------------------------------------------------------------
func _test_name_tag() -> void:
	print("\n4. Nombres de los jefes completos sobre la caja")
	var game := _new_game(3)
	await _frames(3)
	var sd: SubjectData = load("res://resources/subjects/fisica.tres")
	game.dialog.say(sd.boss_name, ["Hola."], sd.get_boss_portrait())
	await _frames(2)
	var tag := game.dialog._name_tag
	var label := game.dialog._name_label
	var box := game.dialog._box
	_check(label.position.y + label.get_minimum_size().y <= tag.size.y - 1.0
			and label.position.x + label.get_minimum_size().x <= tag.size.x - 1.0,
			"El texto «%s» cabe en su etiqueta" % sd.boss_name)
	_check(tag.position.y + tag.size.y <= box.position.y - 1.0, "La etiqueta no queda debajo de la caja de texto")
	game.dialog.skip()
	game.queue_free()
	paused = false
	await _frames(2)


# --- 5. Objetos sobre las mesas ------------------------------------------------------------
func _test_desks() -> void:
	print("\n5. Objetos de las mesas más arriba")
	var game := _new_game(7)
	await _frames(3)
	game.room.set_theme("programacion")
	var props := game.room.theme_props.filter(func(p: Node) -> bool: return p.get_meta("prop", "") == "computador")
	var ok := not props.is_empty()
	for p: Sprite2D in props:
		var bottom := p.position.y + p.texture.get_height()
		ok = ok and fmod(bottom, 32.0) == Room.DESK_SURFACE
	_check(ok, "Los computadores se apoyan en la tabla del pupitre (fila %d del pupitre, antes 30)" % int(Room.DESK_SURFACE))
	game.queue_free()
	await _frames(2)


# --- 6. Ventanilla ---------------------------------------------------------------------------
func _test_cancel_window() -> void:
	print("\n6. Ventanilla de cancelaciones con el funcionario sin rostro")
	var game := _new_game(5)
	await _frames(3)
	var window: CancelWindow = Game.CANCEL_WINDOW.instantiate()
	window.position = Vector2(320, 120)
	game.room.add_child(window)
	await _frames(2)
	var art := window.get_node("Visual/Art") as Sprite2D
	_check(art.texture.resource_path.ends_with("ventanilla.png") and art.hframes == 2 and window.get_node_or_null("Visual/Glass") == null,
			"La ventanilla tiene dibujo nuevo (antes eran rectángulos)")
	game._on_cancel_window_opened(window)
	await _frames(2)
	_check(game.dialog.is_open() and game.dialog.speaker == Game.CLERK_NAME and game.dialog.portrait != null
			and game.dialog._portrait_rect.visible and game.dialog.options.size() == 2,
			"Al acercarte habla el «%s», con su retrato en la caja" % Game.CLERK_NAME)
	game.dialog.choose(1)
	game.queue_free()
	paused = false
	await _frames(2)


# --- 7. Perfiles -------------------------------------------------------------------------------
func _test_profiles() -> void:
	print("\n7. Varios perfiles")
	for slot in ProfileStore.SLOTS:
		ProfileStore.delete_slot(BASE, slot)
	ProfileStore.write_active_slot(BASE, 0)
	_check(TitleScreen.MAIN_OPTIONS.has("PERFILES") and ProfileStore.SLOTS == 3, "El menú tiene PERFILES (3 perfiles)")
	var title: TitleScreen = load("res://scenes/ui/title_screen.tscn").instantiate()
	title.profile = ProfileStore.new(ProfileStore.slot_path(BASE, 0))
	title.profile_base = BASE
	root.add_child(title)
	await _frames(2)
	var first_look := title.profile.get_look()
	first_look["name"] = "Uno"
	title.profile.set_look(first_look)
	title.profile.save()
	title.choose(TitleScreen.MAIN_OPTIONS.find("PERFILES"))
	_check(title.view == TitleScreen.View.PROFILES, "PERFILES abre la lista")
	title.select_profile(1)
	_check(title.profile.path.ends_with("_2.json") and FileAccess.file_exists(title.profile.path)
			and ProfileStore.read_active_slot(BASE) == 1, "Elegir el perfil 2 crea su archivo y lo recuerda")
	var look := title.profile.get_look()
	_check(look["name"] != "Uno", "El perfil 2 empieza de cero (no ve lo del perfil 1)")
	look["name"] = "Dos"
	title.profile.set_look(look)
	title.profile.save()
	_check(ProfileStore.slot_summary(BASE, 0)["name"] == "Uno" and ProfileStore.slot_summary(BASE, 1)["name"] == "Dos"
			and ProfileStore.slot_summary(BASE, 2).is_empty(), "Cada perfil guarda lo suyo y el 3 sigue vacío")
	title.request_delete(1)
	_check(FileAccess.file_exists(ProfileStore.slot_path(BASE, 1)), "Borrar pide confirmación (primera pulsación no borra)")
	title.request_delete(1)
	_check(ProfileStore.slot_summary(BASE, 1).get("name", "") != "Dos", "Con la segunda pulsación se borra")
	title.select_profile(0)
	title.queue_free()
	await _frames(2)
	ProfileStore.write_active_slot(BASE, 2)
	var app: App = load("res://scenes/main/main.tscn").instantiate()
	app.profile_path = BASE
	root.add_child(app)
	await _frames(3)
	_check(app.profile.path == ProfileStore.slot_path(BASE, 2), "Al abrir el juego se usa el último perfil elegido")
	app.queue_free()
	await _frames(2)
	for slot in ProfileStore.SLOTS:
		ProfileStore.delete_slot(BASE, slot)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ProfileStore.active_slot_path(BASE)))


# --- 8. Música y sonido --------------------------------------------------------------------------
func _test_audio() -> void:
	print("\n8. Música y efectos de sonido")
	var missing: Array = []
	for name in Audio.SFX_NAMES:
		if not ResourceLoader.exists(Audio.SFX_DIR + name + ".wav"):
			missing.append(name)
	for track in Audio.MUSIC:
		if Audio.MUSIC[track] == null:
			missing.append(track)
	_check(missing.is_empty() and Audio.MUSIC.size() == 6 and Audio.SFX_NAMES.size() == 20,
			"Existen las 6 pistas y los 20 efectos %s" % [missing])
	_check(AudioServer.get_bus_index("Music") > 0 and AudioServer.get_bus_index("SFX") > 0, "Buses separados de música y efectos")
	var game := _new_game(4)
	await _frames(3)
	var audio := Audio.get_or_create(game)
	await _frames(2)
	_check(audio != null and audio.is_inside_tree() and audio.current_music == "explorar", "Al empezar suena «Hora libre» (explorar)")
	var before := audio.sfx_count
	game.player.shoot(Vector2.RIGHT)
	_check(audio.last_sfx == "disparo" and audio.sfx_count > before, "Lanzar suena")
	game.player.take_hit(1)
	_check(audio.last_sfx == "dano", "Recibir daño suena")
	var boss: Boss = load("res://scenes/bosses/nodo_maestro/nodo_maestro.tscn").instantiate()
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(boss)
	game._start_boss_fight(boss)
	_check(audio.current_music == "jefe" and audio.last_sfx == "vs", "En el jefe cambia la música y suena la presentación")
	boss.queue_free()
	var mode := audio.mode
	audio.cycle_mode()
	var music_muted := AudioServer.is_bus_mute(AudioServer.get_bus_index("Music"))
	audio.cycle_mode()
	audio.cycle_mode()
	_check((music_muted or mode != 0) and audio.mode == mode, "La tecla M quita la música, luego todo, y vuelve")
	var stream := Audio.MUSIC["menu"] as AudioStreamOggVorbis
	audio.play_music("menu")
	_check(stream.loop, "La música se repite en bucle")
	game.queue_free()
	paused = false
	await _frames(2)


# --- 9. Exportación ---------------------------------------------------------------------------------
func _test_export() -> void:
	print("\n9. Exportación a Windows")
	var cfg := ConfigFile.new()
	var ok := cfg.load("res://export_presets.cfg") == OK
	_check(ok and cfg.get_value("preset.0", "platform", "") == "Windows Desktop"
			and cfg.get_value("preset.0.options", "binary_format/embed_pck", false),
			"Hay un preset de Windows que mete todo en un solo .exe")
