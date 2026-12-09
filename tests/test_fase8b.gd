extends SceneTree
## Prueba automática de la Fase 8B: personajes, enemigos, objetos y papeles
## (pixel art, animaciones del protagonista, lápices, mochila de la pausa,
## documentos en hoja de cuaderno con letra a mano).
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase8b.gd

const ENEMIES := ["parcial_sorpresa", "trabajo_pendiente", "estres", "bug", "bug_mini", "companero_fantasma",
		"dato_corrupto", "error_de_compilacion", "fecha_limite", "nodo_de_red", "paquete_perdido",
		"particula_cargada", "robot_de_practica"]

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
	print("\n=== Prueba Fase 8B: personajes, objetos y papeles ===")
	_test_files()
	await _test_player()
	_test_enemies()
	await _test_enemy_states()
	await _test_portilla()
	await _test_pause_backpack()
	await _test_papers()
	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


func _new_game(seed_value: int) -> Game:
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = ProfileStore.new()
	game.fixed_seed = seed_value
	game.rojo_chance = 0.0
	game.story_enabled = false
	# Fase 8C: estas pruebas son de la estudiante original (la 8B).
	game.profile.set_look({"character": "estudiante", "color": 0})
	root.add_child(game)
	return game


func _item(id: String) -> ItemData:
	return load("res://resources/items/%s.tres" % id)


func _press(node: Node, action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	node._input(event)


# --- 1. Archivos del arte nuevo -----------------------------------------------------------------------
func _test_files() -> void:
	var missing: Array[String] = []
	# Corrección 8C: la estudiante original ahora tiene hojas de 8 direcciones.
	for path in ["res://assets/sprites/students/estudiante/idle.png", "res://assets/sprites/students/estudiante/walk.png",
			"res://assets/sprites/students/estudiante/acc_gorra_idle.png", "res://assets/sprites/students/estudiante/acc_lentes_walk.png",
			"res://assets/sprites/students/estudiante/acc_audifonos_attack.png", "res://assets/sprites/characters/portilla.png",
			"res://assets/sprites/projectiles/lapiz.png", "res://assets/sprites/projectiles/lapiz_critico.png",
			"res://assets/sprites/props/nota.png", "res://assets/ui/pause/mochila.png",
			"res://assets/fonts/PatrickHand-Regular.ttf"]:
		if not ResourceLoader.exists(path):
			missing.append(path)
	_check(missing.is_empty(), "Existen las hojas del protagonista, accesorios, Porti_lla, lápices, nota, mochila y letra a mano %s" % [missing])
	var base: Texture2D = load("res://assets/sprites/students/estudiante/idle.png")
	_check(base.get_size() == Vector2(160, 384), "La hoja de la estudiante es de 4×8 fotogramas de 40×48 (como los demás)")
	# Todos los objetos del juego tienen ícono propio, y son distintos entre sí.
	var dir := DirAccess.open("res://resources/items")
	var without_icon: Array[String] = []
	var images := {}
	var total := 0
	for file in dir.get_files():
		if not file.ends_with(".tres"):
			continue
		var item: ItemData = load("res://resources/items/" + file)
		total += 1
		var icon := item.get_icon()
		if icon == null:
			without_icon.append(str(item.id))
		else:
			images[icon.get_image().get_data()] = true
	_check(total >= 21 and without_icon.is_empty(), "Los %d objetos tienen ícono de 16×16 %s" % [total, without_icon])
	_check(images.size() == total, "No hay dos íconos iguales (%d distintos)" % images.size())
	var enemies_missing: Array[String] = []
	for name: String in ENEMIES:
		if not ResourceLoader.exists("res://assets/sprites/enemies/%s.png" % name):
			enemies_missing.append(name)
	_check(enemies_missing.is_empty(), "Los 13 enemigos tienen su dibujo %s" % [enemies_missing])


# --- 2. Protagonista: animaciones, pose de recoger y lápices -----------------------------------------
func _test_player() -> void:
	var game := _new_game(31)
	await _frames(3)
	var player := game.player
	# Corrección 8C: la estudiante original usa una hoja de 8 direcciones, como los demás.
	var base := player.sheet
	_check(base.visible and base.hframes == 4 and base.vframes == 8 and base.texture.resource_path.contains("estudiante"),
			"La estudiante original es una hoja de 8 direcciones (como los 8 del equipo)")
	player._animate(0.05, Vector2.RIGHT, Vector2.ZERO)
	_check(player.facing8 == 6, "Caminando a la derecha mira a la derecha")
	var seen := {}
	for i in 8:
		player._animate(0.07, Vector2.RIGHT, Vector2.ZERO)
		seen[base.frame] = true
	_check(seen.size() >= 3 and player.sheet_anim == "walk", "Al caminar alterna los pasos (fotogramas %s)" % [seen.keys()])
	player._animate(0.05, Vector2.ZERO, Vector2.ZERO)
	_check(player.sheet_anim == "idle" and base.frame / 4 == 6, "Quieta vuelve al reposo")
	player._animate(0.05, Vector2.RIGHT, Vector2.UP)
	_check(player.facing8 == 4, "Al disparar hacia arriba se gira hacia arriba aunque camine a la derecha")
	player._animate(0.05, Vector2.LEFT, Vector2.ZERO)
	_check(player.facing8 == 2 and base.frame / 4 == 2, "Caminando a la izquierda usa la fila de la izquierda")
	var item := _item("calculadora_cientifica")
	player.add_item(item)
	_check(player.held_item.visible and player.held_item.texture == item.get_icon(),
			"Al recoger un objeto lo levanta sobre la cabeza con su ícono")
	player._animate(Player.PICKUP_TIME + 0.1, Vector2.ZERO, Vector2.ZERO)
	_check(not player.held_item.visible, "El objeto levantado dura un momento y se va")
	# Lápices
	var shots: Array[Node] = []
	var container: Node = player.projectile_container if player.projectile_container else player.get_parent()
	var count_before := container.get_child_count()
	player.shoot(Vector2.RIGHT)
	for i in range(count_before, container.get_child_count()):
		if container.get_child(i) is Projectile:
			shots.append(container.get_child(i))
	var pencil := shots[0].get_node_or_null("Visual") as Sprite2D if not shots.is_empty() else null
	# (si el disparo salió crítico, es el lápiz rojo)
	_check(pencil != null and pencil.texture.resource_path.get_file() in ["lapiz.png", "lapiz_critico.png"], "Los disparos son lápices")
	var crit: Projectile = load("res://scenes/player/projectile.tscn").instantiate()
	crit.is_crit = true
	game.add_child(crit)
	_check((crit.get_node("Visual") as Sprite2D).texture == Projectile.CRIT_TEXTURE and crit.scale.x > 1.0,
			"El crítico es un lápiz rojo más grande")
	crit.queue_free()
	game.queue_free()
	await _frames(2)


# --- 3. Enemigos con dibujo reconocible ---------------------------------------------------------------
func _test_enemies() -> void:
	var bad: Array[String] = []
	var still_polygons: Array[String] = []
	for name: String in ENEMIES:
		var enemy: Node = load("res://scenes/enemies/%s.tscn" % name).instantiate()
		var art := enemy.get_node_or_null("Visual/Art") as Sprite2D
		if art == null or art.texture == null or not art.visible or not art.texture.resource_path.ends_with(name + ".png"):
			bad.append(name)
		for child in enemy.get_node("Visual").get_children():
			if child is Polygon2D and child.visible and child.name != "Shadow":
				still_polygons.append("%s/%s" % [name, child.name])
		enemy.free()
	_check(bad.is_empty(), "Cada enemigo se dibuja con su sprite (Visual/Art) %s" % [bad])
	_check(still_polygons.is_empty(), "Los polígonos provisionales quedaron ocultos %s" % [still_polygons])
	var parcial: Node = load("res://scenes/enemies/parcial_sorpresa.tscn").instantiate()
	_check((parcial.get_node("Visual/Art") as Sprite2D).hframes == 2, "El Parcial sorpresa tiene 2 fotogramas (la F y el 0)")
	parcial.free()


func _test_enemy_states() -> void:
	var error: Node2D = load("res://scenes/enemies/error_de_compilacion.tscn").instantiate()
	root.add_child(error)
	await _frames(1)
	error._enter(error.State.WARNING)
	var art := error.get_node("Visual/Art") as Sprite2D
	var warning_frame := art.frame
	error._enter(error.State.COMPILING)
	_check(warning_frame == 1 and art.frame == 0, "Error de compilación: pantalla roja al avisar y gris al compilar")
	error.queue_free()
	var particle: Node2D = load("res://scenes/enemies/particula_cargada.tscn").instantiate()
	root.add_child(particle)
	await _frames(1)
	particle.charge = -1
	particle._update_look()
	var tint := (particle.get_node("Visual/Art") as CanvasItem).self_modulate
	_check(not tint.is_equal_approx(Color.WHITE), "Partícula cargada: la esfera toma el color de su carga")
	particle.queue_free()
	var anim := FrameAnim.new()
	anim.texture = load("res://assets/sprites/enemies/bug.png")
	anim.hframes = 2
	anim.fps = 4.0
	root.add_child(anim)
	var frames := {}
	for i in 10:
		anim._process(0.1)
		frames[anim.frame] = true
	_check(frames.size() == 2, "Los enemigos alternan sus 2 fotogramas")
	anim.queue_free()
	await _frames(1)


# --- 4. Porti_lla con gorra roja ---------------------------------------------------------------------
func _test_portilla() -> void:
	var image: Image = (load("res://assets/sprites/characters/portilla.png") as Texture2D).get_image()
	var red_on_top := 0
	for y in 8:
		for x in 20:
			var c := image.get_pixel(x, y)
			if c.a > 0.5 and c.r > 0.6 and c.g < 0.35 and c.b < 0.35:
				red_on_top += 1
	_check(red_on_top >= 15, "Porti_lla lleva gorra roja (%d píxeles rojos en la cabeza)" % red_on_top)
	var game := _new_game(77)
	await _frames(3)
	var rojo: Node2D = load("res://scenes/npc/el_de_rojo.tscn").instantiate()
	game.room.add_child(rojo)
	await _frames(1)
	var art := rojo.get_node("Visual/Art") as FrameAnim
	_check(art != null and art.hframes == 3, "Porti_lla es un sprite con 3 fotogramas")
	rojo._on_body_entered(game.player)
	_check(art.frame == 2 and art.fps == 0.0, "Al hablar te saluda con la mano")
	if game.dialog.is_open:
		game.dialog.skip()
	game.queue_free()
	await _frames(2)


# --- 5. Pausa: la mochila -----------------------------------------------------------------------------
func _test_pause_backpack() -> void:
	var game := _new_game(55)
	await _frames(3)
	var cafe := _item("cafe_recalentado")
	var usb := _item("memoria_usb_infectada")
	game.player.add_item(cafe)
	game.player.add_item(usb)
	game.open_pause()
	await process_frame
	var menu := game.pause_menu
	_check(menu.visible and menu._slot_names[0].text == cafe.display_name and menu._slot_icons[0].texture == cafe.get_icon()
			and menu._slot_icons[1].texture == usb.get_icon() and menu._slot_icons[2].texture == null,
			"La mochila muestra cada objeto con su ícono y su nombre; los bolsillos libres, vacíos")
	_check(menu.selected == 0 and menu.detail_text().contains(cafe.description), "Al abrir se lee la descripción del primer objeto")
	_press(menu, "move_right")
	_check(menu.selected == 1 and menu.detail_text().contains(usb.description), "Con D (derecha) se elige el segundo y se lee su descripción")
	_press(menu, "move_down")
	_check(menu.selected == 3 and menu.detail_text().contains("Bolsillo vacío"), "Con S baja a un bolsillo vacío")
	_press(menu, "move_left")
	_press(menu, "move_up")
	_check(menu.selected == 0, "Con A y W vuelve al primero")
	_press(menu, "move_down")
	_press(menu, "move_down")
	_check(menu.selected == PauseMenu.RESUME, "Bajando desde los bolsillos se llega al botón CONTINUAR")
	var resumed := [false]
	menu.resume_requested.connect(func() -> void: resumed[0] = true)
	_press(menu, "ui_accept")
	_check(resumed[0], "Enter sobre CONTINUAR quita la pausa")
	await process_frame
	_check(not menu.visible and not paused, "El juego sigue tras cerrar la mochila")
	game.queue_free()
	await _frames(2)


# --- 6. Papeles: hoja de cuaderno y letra a mano -------------------------------------------------------
func _test_papers() -> void:
	var overlay := StoryOverlay.new()
	root.add_child(overlay)
	overlay.play([StoryScenes.document_page("informe_anomalia")])
	await process_frame
	_check(overlay.paper_kind == "renglones" and overlay._paper.visible, "Los documentos son una hoja de cuaderno con renglones")
	_check(overlay._body_label.get_theme_font("font") == StoryOverlay.HAND_FONT
			and overlay._title_label.get_theme_font("font") == StoryOverlay.HAND_FONT, "Los documentos se escriben con letra a mano")
	overlay.skip()
	var subjects := [load("res://resources/subjects/redes.tres"), load("res://resources/subjects/matematicas.tres")]
	overlay.play(StoryScenes.final_event(subjects))
	await process_frame
	var row := overlay._rows.get_child(0) as Label
	_check(overlay.paper_kind == "cuadricula" and row.get_theme_font("font") == StoryOverlay.HAND_FONT,
			"El horario es una hoja cuadriculada escrita a mano")
	overlay.skip()
	overlay.play([{"style": "negro", "body": "Prueba"}])
	await process_frame
	_check(overlay.paper_kind == "" and not overlay._paper.visible and overlay._body_label.get_theme_font("font") != StoryOverlay.HAND_FONT,
			"La narración en negro sigue con la letra normal")
	overlay.skip()
	overlay.queue_free()
	var note: Node = load("res://scenes/story/story_note.tscn").instantiate()
	var paper := note.get_node("Visual/Paper") as Sprite2D
	_check(paper != null and paper.texture.resource_path.ends_with("nota.png"), "La hoja en el suelo es una hojita de cuaderno dibujada")
	note.free()
	var pickup: Pickup = load("res://scenes/items/pickup.tscn").instantiate()
	pickup.kind = Pickup.Kind.ITEM
	pickup.item = _item("trasnocho")
	root.add_child(pickup)
	await process_frame
	var icon := pickup.find_child("Icon", true, false) as Sprite2D
	_check(icon != null and icon.texture == pickup.item.get_icon(), "En el suelo, cada objeto se ve con su ícono")
	pickup.queue_free()
	await process_frame
