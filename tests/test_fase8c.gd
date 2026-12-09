extends SceneTree
## Prueba automática de la Fase 8C: los 8 estudiantes del equipo (personaje,
## animaciones, lo que lanza cada grupo y su color), el minijefe Quiz y los
## puntos de guardado.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase8c.gd

const STUDENTS := ["nicolas", "morgan", "json", "python", "jonatan", "vale", "kevin", "yuleisy"]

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
	print("\n=== Prueba Fase 8C: estudiantes, Quiz y puntos de guardado ===")
	_test_files()
	_test_look()
	await _test_player_animation()
	await _test_projectiles()
	await _test_title()
	await _test_quiz_roll()
	await _test_quiz_attacks()
	await _test_quiz_room_and_save()
	await _test_hud_and_vs()
	await _test_fixes()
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


func _item(id: String) -> ItemData:
	return load("res://resources/items/%s.tres" % id)


# --- 1. Archivos -----------------------------------------------------------------------------------
func _test_files() -> void:
	var bad: Array[String] = []
	for id: String in STUDENTS:
		for anim in ["idle", "walk", "attack"]:
			var path := "res://assets/sprites/students/%s/%s.png" % [id, anim]
			if not ResourceLoader.exists(path) or (load(path) as Texture2D).get_size() != Vector2(160, 384):
				bad.append("%s/%s" % [id, anim])
	_check(bad.is_empty(), "Los 8 estudiantes tienen sus 3 hojas (reposo, caminar, ataque) de 4×8 cuadros de 40×48 %s" % [bad])
	var missing: Array[String] = []
	for name in ["piercing", "piercing_critico", "laptop", "laptop_critico", "billete", "billete_critico"]:
		if not ResourceLoader.exists("res://assets/sprites/projectiles/%s.png" % name):
			missing.append(name)
	for path in ["res://assets/sprites/enemies/quiz.png", "res://assets/sprites/props/guardado.png", "res://assets/shaders/recolor.gdshader"]:
		if not ResourceLoader.exists(path):
			missing.append(path)
	_check(missing.is_empty(), "Existen piercings, laptops, billetes, el Quiz, el disquete de guardado y el shader de color %s" % [missing])


# --- 2. Personajes y grupos -------------------------------------------------------------------------
func _test_look() -> void:
	_check(PlayerLook.CHARACTERS.size() == 9 and PlayerLook.default_look()["character"] == "nicolas",
			"Hay 9 personajes (los 8 del equipo y la original); por defecto, Nicolas")
	var groups := {}
	for data: Dictionary in PlayerLook.CHARACTERS:
		groups[data["id"]] = data["shot"]
	_check(groups["nicolas"] == "piercing" and groups["morgan"] == "piercing", "Los góticos (Nicolas y Morgan) lanzan piercings")
	_check(groups["json"] == "laptop" and groups["python"] == "laptop", "Los nerds (JSON y Python) lanzan laptops")
	_check(groups["jonatan"] == "billete" and groups["vale"] == "billete", "Los puppys (Jonatan y Vale) lanzan billetes")
	_check(groups["kevin"] == "lapiz" and groups["yuleisy"] == "lapiz" and groups["estudiante"] == "lapiz",
			"Los ñeros (Kevin y Yuleisy) y la original siguen con lápices (solo cambia la apariencia)")
	_check(PlayerLook.sanitize({"character": "inventado"})["character"] == "nicolas"
			and PlayerLook.sanitize({"color": 1, "name": "Ana"})["character"] == "nicolas",
			"Un personaje desconocido o un perfil viejo (sin personaje) usa el de por defecto")
	_check(PlayerLook.recolor_material({"character": "vale", "color": PlayerLook.ORIGINAL_COLOR}) == null
			and PlayerLook.recolor_material({"character": "vale", "color": 1}) is ShaderMaterial
			and PlayerLook.recolor_material({"character": "estudiante", "color": 1}) is ShaderMaterial,
			"El color «Original» deja la ropa igual; otro color usa el shader (también en la original)")


# --- 3. Animaciones en 8 direcciones ------------------------------------------------------------------
func _test_player_animation() -> void:
	var expected := {Vector2.DOWN: 0, Vector2(-1, 1): 1, Vector2.LEFT: 2, Vector2(-1, -1): 3, Vector2.UP: 4,
			Vector2(1, -1): 5, Vector2.RIGHT: 6, Vector2(1, 1): 7}
	var wrong: Array = []
	for dir: Vector2 in expected:
		if Player.dir_to_row8(dir.normalized()) != expected[dir]:
			wrong.append(dir)
	_check(wrong.is_empty(), "Las 8 direcciones eligen su fila de la hoja %s" % [wrong])
	var game := _new_game(21)
	await _frames(3)
	var player := game.player
	_check(player.sheet.visible and player.sheet.texture.resource_path.ends_with("nicolas/idle.png")
			and player.sheet_accessory.texture == null,
			"Nicolas se dibuja con su hoja (sin accesorios)")
	var seen := {}
	for i in 8:
		player._animate(0.06, Vector2.RIGHT, Vector2.ZERO)
		seen[player.sheet.frame] = true
	_check(player.facing8 == 6 and player.sheet_anim == "walk" and player.sheet.texture.resource_path.ends_with("walk.png")
			and seen.size() >= 3, "Caminando a la derecha usa la animación de caminar (fotogramas %s)" % [seen.keys()])
	player._animate(0.05, Vector2.ZERO, Vector2.ZERO)
	_check(player.sheet_anim == "idle" and player.sheet.frame / 4 == 6, "Al parar respira (reposo) mirando a donde iba")
	player.shoot(Vector2(-1, -1).normalized())
	player._animate(0.05, Vector2.ZERO, Vector2(-1, -1).normalized())
	_check(player.sheet_anim == "attack" and player.facing8 == 3 and player.sheet.texture.resource_path.ends_with("attack.png"),
			"Al disparar en diagonal hace el gesto de lanzar hacia arriba-izquierda")
	player._animate(Player.ATTACK_TIME + 0.05, Vector2.ZERO, Vector2.ZERO)
	player._animate(0.01, Vector2.ZERO, Vector2.ZERO)
	_check(player.sheet_anim == "idle", "El gesto de lanzar dura un momento y vuelve al reposo")
	player.add_item(_item("cafe_recalentado"))
	player._animate(0.3, Vector2.ZERO, Vector2.ZERO)
	_check(player.held_item.visible and player.held_item.position.y <= Player.HELD_ITEM_Y_PICKUP
			and player.sheet_anim == "pickup" and player.sheet.texture.resource_path.ends_with("pickup.png"),
			"Al recoger un objeto hace su pose de recoger y lo levanta sobre la cabeza")
	game.queue_free()
	await _frames(2)


# --- 4. Lo que lanza cada grupo --------------------------------------------------------------------
func _test_projectiles() -> void:
	var game := _new_game(22)
	await _frames(3)
	var results := {}
	for id in ["nicolas", "json", "jonatan", "kevin"]:
		game.player.set_look({"character": id})
		var before := game.projectiles.get_child_count()
		game.player.shoot(Vector2.LEFT)
		var shot: Projectile = game.projectiles.get_child(before)
		var sprite := shot.get_node("Visual") as Sprite2D
		results[id] = sprite.texture.resource_path.get_file().get_basename().trim_suffix("_critico")
		if id == "json":
			_check(sprite.flip_v, "Hacia la izquierda la laptop no vuela de cabeza")
	_check(results["nicolas"] == "piercing" and results["json"] == "laptop" and results["jonatan"] == "billete"
			and results["kevin"] == "lapiz", "Cada grupo lanza lo suyo en el juego %s" % [results])
	var crit: Projectile = load("res://scenes/player/projectile.tscn").instantiate()
	crit.is_crit = true
	var textures := PlayerLook.shot_textures({"character": "vale"})
	crit.skin_texture = textures[0]
	crit.skin_crit_texture = textures[1]
	game.add_child(crit)
	_check((crit.get_node("Visual") as Sprite2D).texture.resource_path.ends_with("billete_critico.png"), "El crítico tiene su versión (billete dorado)")
	crit.queue_free()
	game.queue_free()
	await _frames(2)


# --- 5. PERSONALIZAR ---------------------------------------------------------------------------------
func _test_title() -> void:
	var title: TitleScreen = load("res://scenes/ui/title_screen.tscn").instantiate()
	title.profile = ProfileStore.new()
	root.add_child(title)
	await process_frame
	title.choose(1)
	_check(TitleScreen.CUSTOM_ROWS[0] == "PERSONAJE" and title.look["character"] == "nicolas", "PERSONALIZAR empieza por el PERSONAJE")
	title.change_custom(0, 2)
	_check(title.look["character"] == "json" and (title._preview.get_node("Sheet") as Sprite2D).texture.resource_path.contains("json"),
			"Con izquierda/derecha cambias de personaje y la vista previa lo muestra")
	title.change_custom(2, 2)
	_check(PlayerLook.color_name(title.look) == "Rosado" and (title._preview.get_node("Sheet") as Sprite2D).material is ShaderMaterial,
			"El color se sigue eligiendo (y cambia la ropa del personaje)")
	var accessory: int = title.look["accessory"]
	title.change_custom(3, 1)
	_check(title.look["accessory"] == accessory, "Los accesorios solo cambian con la estudiante original")
	title.close_subview()
	_check(title.profile.get_look()["character"] == "json", "El personaje elegido se guarda en el perfil")
	title.queue_free()
	await process_frame


# --- 6. Quiz: cuándo y dónde aparece ------------------------------------------------------------------
func _test_quiz_roll() -> void:
	var game := _new_game(5)
	await _frames(3)
	game.quiz_chance = 1.0
	var with_quiz := 0
	var valid := true
	for index in game.semester_order.size():
		game._start_block(index)
		if game.has_quiz:
			with_quiz += 1
			var data := game.layout.get_room(game.quiz_cell)
			valid = valid and data.type == RoomData.Type.COMBAT and game.quiz_cell != game.layout.start_cell
	_check(with_quiz == game.semester_order.size() and valid, "Con probabilidad 1 cada materia tiene un Quiz, siempre en una sala de combate")
	game._start_block(0)
	var first := game.quiz_cell
	game._start_block(0)
	_check(game.quiz_cell == first, "Misma semilla, mismo Quiz en la misma sala")
	game.quiz_chance = 0.0
	game._start_block(0)
	_check(not game.has_quiz, "Con probabilidad 0 no aparece")
	var count := 0
	var total := 0
	game.quiz_chance = 0.45
	for s in range(1, 201):
		game.seed_value = s
		game._roll_quiz(0)
		total += 1
		count += 1 if game.has_quiz else 0
	_check(count > 60 and count < 120, "Con la probabilidad del juego (45 %%), %d de %d materias tienen Quiz" % [count, total])
	game.queue_free()
	await _frames(2)


# --- 7. Quiz: ataques justos ----------------------------------------------------------------------
func _test_quiz_attacks() -> void:
	var quiz: EnemyQuiz = load("res://scenes/enemies/quiz.tscn").instantiate()
	var target := Node2D.new()
	root.add_child(target)
	target.global_position = Vector2(300, 100)
	quiz.setup(target, null, RandomNumberGenerator.new())
	root.add_child(quiz)
	quiz.global_position = Vector2(100, 100)
	var shots: Array[Projectile] = []
	quiz.spawn_requested.connect(func(node: Node2D) -> void: shots.append(node))
	quiz._attack(0)
	_check(shots.size() == 3, "Pregunta abierta: 3 disparos en abanico")
	shots.clear()
	quiz._attack(1)
	var closest := PI
	for shot in shots:
		closest = minf(closest, absf(shot.direction.angle_to(Vector2.RIGHT)))
	_check(shots.size() == EnemyQuiz.RING_BULLETS - EnemyQuiz.RING_GAP and closest > TAU / EnemyQuiz.RING_BULLETS * 1.5,
			"Opción múltiple: anillo de %d balas con un hueco hacia ti (la más cercana a %.0f°)" % [shots.size(), rad_to_deg(closest)])
	shots.clear()
	quiz.is_active = true
	quiz._attack_left = 99.0  # que no empiece otra pregunta mientras se cuenta la espiral
	quiz._attack(2)
	for i in 90:
		quiz._behaviour_process(1.0 / 60.0)
	_check(shots.size() == EnemyQuiz.SPIRAL_BULLETS, "Verdadero o falso: espiral de %d balas lentas" % shots.size())
	quiz._attack_left = quiz.telegraph_time - 0.01
	quiz._behaviour_process(0.0)
	_check(quiz.art.frame == 1, "Antes de cada pregunta avisa (el «?» cambia a «!»)")
	quiz.queue_free()
	target.queue_free()
	await process_frame


# --- 8. Quiz en la sala, punto de guardado y continuar ------------------------------------------------
func _test_quiz_room_and_save() -> void:
	var game := _new_game(5)
	await _frames(3)
	game.quiz_chance = 1.0
	game._start_block(0)
	game.player.add_item(_item("calculadora_cientifica"))
	game.player.add_item(_item("trasnocho"))
	game.player.credits = 9
	var damage_before := game.player.stats.get_value(&"damage")
	game._load_room(game.quiz_cell, Vector2i.ZERO)
	await _frames(2)
	var quiz: EnemyQuiz = null
	var regular := 0
	for e in game.room.enemies.get_children():
		if e is EnemyQuiz:
			quiz = e
		elif e is Enemy and not e.health.is_dead:
			regular += 1
	_check(quiz != null and game.hud.boss_bar.visible, "Al entrar a la sala aparece el Quiz con su barra de vida")
	_check(regular <= Game.QUIZ_ESCORTS, "Solo lo acompañan %d enemigos normales" % regular)
	_check(quiz.health.max_health >= 40, "El Quiz aguanta más que un enemigo normal (%d de vida)" % quiz.health.max_health)
	quiz.die()
	await _frames(3)
	var point: SavePoint = null
	for child in game.room.effects.get_children():
		if child is SavePoint:
			point = child
	_check(game.quiz_defeated and point != null and not game.hud.boss_bar.visible, "Al vencerlo deja un punto de guardado")
	point._on_body_entered(game.player)
	var checkpoint := game.profile.get_checkpoint()
	_check(not checkpoint.is_empty() and checkpoint["block"] == 0 and checkpoint["seed"] == game.seed_value
			and (checkpoint["player"]["items"] as Array).size() == 2, "Al tocarlo se guarda el progreso (materia, semilla y morral)")
	# Volver a la sala: el Quiz no reaparece y el disquete ya no está.
	game._load_room(game.quiz_cell, Vector2i.ZERO)
	await _frames(2)
	var again := false
	for child in game.room.enemies.get_children() + game.room.effects.get_children():
		again = again or child is EnemyQuiz or child is SavePoint
	_check(not again, "Si vuelves a la sala, el Quiz y el disquete ya no están")
	# Perder y continuar.
	var seed_before := game.seed_value
	var subject_before := game.subject
	game.player.health.take_damage(99)
	await _frames(2)
	_check(game.end_screen.continue_button.visible and game.end_screen.continue_button.text.contains(subject_before.display_name.to_upper()),
			"Al perder aparece «CONTINUAR DESDE %s»" % subject_before.display_name.to_upper())
	game.end_screen._request_continue()
	await _frames(3)
	_check(game.continued and game.state == Game.State.PLAYING and game.seed_value == seed_before and game.subject == subject_before
			and game.current_cell == game.layout.start_cell, "Continuar vuelve al inicio de esa materia con la misma semilla")
	_check(game.player.items.size() == 2 and game.player.credits == 9 and is_equal_approx(game.player.stats.get_value(&"damage"), damage_before),
			"Con el morral, los créditos y las estadísticas que tenías al guardar")
	_check(game.hud.slot_icons[0].texture == game.player.items[0].get_icon(), "El HUD muestra otra vez tus objetos")
	# Un semestre nuevo empieza sin punto de guardado.
	game.start_run()
	await _frames(2)
	_check(not game.profile.has_checkpoint() and not game.continued, "Al reiniciar el semestre desde cero, el punto de guardado se borra")
	game.player.health.take_damage(99)
	await _frames(2)
	_check(not game.end_screen.continue_button.visible, "Sin punto de guardado no aparece CONTINUAR")
	game.queue_free()
	await _frames(2)


# --- 9. HUD y presentación VS -------------------------------------------------------------------------
func _test_hud_and_vs() -> void:
	var game := _new_game(23, {"character": "vale", "color": 2})
	await _frames(3)
	game.player.add_item(_item("trasnocho"))
	game.player.add_item(_item("lapicero_prestado"))
	await process_frame
	_check(game.hud.slot_icons.size() == 4 and game.hud.slot_icons[0].texture == _item("trasnocho").get_icon()
			and game.hud.slot_icons[1].texture == _item("lapicero_prestado").get_icon() and game.hud.slot_icons[2].texture == null,
			"HUD: cada ícono del morral es su propio nodo (arreglo de los cuadros blancos)")
	var boss: Node2D = load("res://scenes/bosses/el_arquitecto/el_arquitecto.tscn").instantiate()
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(boss)
	game.vs_screen.show_vs(game.player, boss, "Programación", "El Edificio", "", 3.0)
	var copy := game.vs_screen._player_copy
	var sheet := copy.get_node("Sheet") as Sprite2D
	_check(sheet.visible and sheet.frame == 0 and copy.scale == Vector2(2, 2) and sheet.texture.resource_path.ends_with("vale/idle.png")
			and sheet.material is ShaderMaterial, "La presentación VS muestra a Vale de frente, a ×2 y con su color")
	game.vs_screen.hide()
	boss.queue_free()
	game.queue_free()
	await _frames(2)


# --- 10. Correcciones pedidas tras probar la 8C -------------------------------------------------------
func _alpha_box(image: Image, rect: Rect2i) -> Rect2i:
	return image.get_region(rect).get_used_rect()


func _laptop_offset(image: Image, rect: Rect2i) -> float:
	var sum := 0.0
	var count := 0
	var gray_sum := 0.0
	var gray_count := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var c := image.get_pixel(x, y)
			if c.a < 0.5:
				continue
			sum += x
			count += 1
			if c.s < 0.15 and c.v > 0.45:
				gray_sum += x
				gray_count += 1
	if count == 0 or gray_count == 0:
		return 0.0
	return gray_sum / gray_count - sum / count


func _test_fixes() -> void:
	print("\n10. Correcciones tras la 8C")
	# Todos del mismo tamaño (antes JSON y Nicolas se veían más pequeños).
	var bad_size: Array[String] = []
	for data: Dictionary in PlayerLook.CHARACTERS:
		var image := (load("res://assets/sprites/students/%s/idle.png" % data["id"]) as Texture2D).get_image()
		for row in 8:
			var box := _alpha_box(image, Rect2i(0, row * 48, 40, 48))
			if box.size.y < 37 or box.size.y > 43 or box.end.y < 43 or box.end.y > 46:
				bad_size.append("%s fila %d: %d px" % [data["id"], row, box.size.y])
	_check(bad_size.is_empty(), "Los 9 personajes miden lo mismo (unos 40 px) en las 8 direcciones, con los pies alineados %s" % [bad_size])
	# JSON: el ataque hacia la izquierda lanza hacia la izquierda.
	# Se mide dónde está la laptop (píxeles grises claros) respecto al cuerpo en el
	# cuadro del lanzamiento: a la izquierda en las filas izquierdas y al revés.
	var attack := (load("res://assets/sprites/students/json/attack.png") as Texture2D).get_image()
	var wrong_side: Array[int] = []
	for row in [1, 2, 3, 5, 6, 7]:
		var offset := _laptop_offset(attack, Rect2i(80, row * 48, 40, 48))
		if (row <= 3 and offset >= -2.0) or (row >= 5 and offset <= 2.0):
			wrong_side.append(row)
	_check(wrong_side.is_empty(), "JSON lanza la laptop hacia el lado al que mira (filas mal: %s)" % [wrong_side])
	# Python: al caminar hacia abajo y en diagonal no salta a otro ángulo.
	var walk := (load("res://assets/sprites/students/python/walk.png") as Texture2D).get_image()
	var jumpy: Array[int] = []
	for row in [0, 1, 3, 5, 7]:
		var first := _alpha_box(walk, Rect2i(0, row * 48, 40, 48))
		for col in [1, 3]:
			var other := _alpha_box(walk, Rect2i(col * 40, row * 48, 40, 48))
			if absi(other.size.y - first.size.y) > 1 or absi(other.get_center().x - first.get_center().x) > 1:
				jumpy.append(row)
	_check(jumpy.is_empty(), "Python camina hacia abajo y en diagonal sin cambiar de ángulo (filas mal: %s)" % [jumpy])
	# Nombre sin el grupo entre paréntesis.
	_check(PlayerLook.character_label({"character": "json"}) == "JSON"
			and not PlayerLook.character_label({"character": "kevin"}).contains("("),
			"PERSONALIZAR muestra solo el nombre (sin el grupo entre paréntesis)")
	# La estudiante original: hojas como los demás, con color y accesorios.
	var girl := {"character": "estudiante", "color": 1, "accessory": 2}
	_check(PlayerLook.accessory_sheet_path(girl, "walk").ends_with("acc_lentes_walk.png")
			and PlayerLook.accessory_sheet_path({"character": "json", "accessory": 2}, "walk") == "",
			"Los accesorios son hojas que se ponen encima (solo la estudiante original)")
	var game := _new_game(21, girl)
	await _frames(3)
	var player := game.player
	for i in 6:
		player._animate(0.07, Vector2(-1, 1).normalized(), Vector2.ZERO)
	_check(player.sheet.texture.resource_path.ends_with("estudiante/walk.png") and player.sheet_accessory.texture.resource_path.ends_with("acc_lentes_walk.png")
			and player.sheet_accessory.frame == player.sheet.frame and player.facing8 == 1,
			"La original camina en diagonal y los lentes siguen el mismo fotograma")
	game.queue_free()
	await _frames(2)
	# Menú principal: muestra el personaje elegido.
	var title: TitleScreen = load("res://scenes/ui/title_screen.tscn").instantiate()
	title.profile = ProfileStore.new()
	title.profile.set_look({"character": "vale"})
	root.add_child(title)
	await process_frame
	var figure_sheet := title._menu_figure.get_node("Sheet") as Sprite2D
	_check(title._menu_figure.visible and figure_sheet.texture.resource_path.contains("vale"),
			"El menú principal muestra al personaje elegido (Vale), no uno por defecto")
	title.choose(1)
	title.change_custom(0, 1)
	title.close_subview()
	_check(title._menu_figure.visible and (title._menu_figure.get_node("Sheet") as Sprite2D).texture.resource_path.contains("kevin"),
			"Al cambiar de personaje, el del menú principal cambia también (Kevin)")
	title.queue_free()
	await process_frame
	# Pared secreta: con enemigos vivos el pasadizo nace cerrado (antes se podía salir del mapa).
	game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = ProfileStore.new()
	game.fixed_seed = 11
	game.rojo_chance = 0.0
	game.story_enabled = true
	root.add_child(game)
	for i in 20:
		await _frames(2)
		if game.story_overlay.is_open():
			game.story_overlay.skip()
		elif i > 2:
			break
	player = game.player
	player.health.set_max_health(999)
	game._load_room(game.secret_cell, Vector2i.ZERO)
	await _frames(3)
	var alive := game.room.get_alive_count()
	for k in 3:
		game.room.secret_wall.take_hit(1)
	await _frames(3)
	var door := game.room.get_door(game.secret_dir)
	_check(alive > 0 and door != null and not door.is_open and not door.blocker.disabled,
			"Con %d enemigos vivos, la pared rota deja una puerta CERRADA (no se puede salir del mapa)" % alive)
	# El lado de fuera de una puerta es su -y local; se camina desde dentro hacia fuera.
	player.global_position = door.to_global(Vector2(0, 40))
	for f in 60:
		player.move_and_collide(Vector2(game.secret_dir) * 2.0)
		await physics_frame
	var past_door := (player.global_position - door.global_position).dot(Vector2(game.secret_dir))
	_check(past_door < 0.0, "Caminando contra el pasadizo cerrado te quedas dentro de la sala (%.0f px antes del borde)" % -past_door)
	for pass_i in 5:
		for e: Enemy in game.room.enemies.get_children():
			e.is_active = true
			e.is_tangible = true
			e.take_hit(999, Vector2.RIGHT)
		await _frames(3)
		if game.room.get_alive_count() == 0:
			break
	await _frames(3)
	_check(door.is_open and game.room.is_cleared, "Al limpiar la sala, el pasadizo se abre")
	game.queue_free()
	await _frames(2)
	# Elegir qué dejar: los íconos se ven en grande.
	game = _new_game(21)
	await _frames(3)
	player = game.player
	for id in ["lapicero_prestado", "nucleo_neuronal", "cafe_recalentado", "ancho_de_banda"]:
		player.add_item(_item(id))
	var offer := game.room.spawn_offer(Pickup.Kind.ITEM, 1, _item("seguro_estudiantil"), 0, player.global_position + Vector2(0, 30))
	await _frames(2)
	game._on_swap_requested(offer)
	await _frames(2)
	var slots := game.dialog.icon_slots
	var icons_ok := slots.size() == 6
	if icons_ok:
		var first := slots[0].get_child(0) as TextureRect
		icons_ok = first != null and first.texture == _item("seguro_estudiantil").get_icon() and first.size == Vector2(48, 48)
		for i in 4:
			var rect := slots[i + 1].get_child(0) as TextureRect
			icons_ok = icons_ok and rect != null and rect.texture == player.items[i].get_icon()
	_check(game.dialog.is_open() and icons_ok,
			"Al elegir qué dejar se ven en grande (×3) el objeto nuevo y los 4 del morral")
	game.dialog._input(_key_action("ui_down"))
	var selected_border := (slots[2].get_theme_stylebox("panel") as StyleBoxFlat).border_width_left if slots.size() > 2 else 0
	_check(game.dialog.option_index == 1 and selected_border == 3, "La opción elegida se marca también en su ícono")
	game.dialog.choose(4)
	game.queue_free()
	paused = false
	await _frames(2)


func _key_action(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event
