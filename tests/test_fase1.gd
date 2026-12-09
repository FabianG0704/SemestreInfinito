extends SceneTree
## Prueba de regresión de la Fase 1 (combate en una habitación), adaptada a la Fase 2:
## la sala ahora se construye desde una plantilla y un TileMapLayer.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase1.gd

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
	Pickup.require_interact = false  # Fase 7B: aquí los objetos se recogen al tocarlos, como antes
	print("\n=== Prueba Fase 1 (regresión): combate en una sala ===")

	print("\n1. Configuración")
	for action in ["move_up", "move_down", "move_left", "move_right",
			"shoot_up", "shoot_down", "shoot_left", "shoot_right", "restart"]:
		_check(InputMap.has_action(action), "Existe la acción '%s' en el Input Map" % action)
	_check(ProjectSettings.get_setting("display/window/size/viewport_width") == 640
			and ProjectSettings.get_setting("display/window/size/viewport_height") == 360,
			"Resolución interna 640 × 360")
	_check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "gl_compatibility",
			"Renderizador Compatibility")

	# Sala de combate aislada con las 4 puertas
	var world := Node2D.new()
	root.add_child(world)
	var room: Room = load("res://scenes/rooms/room.tscn").instantiate()
	world.add_child(room)
	var data := RoomData.new(Vector2i.ZERO)
	data.type = RoomData.Type.COMBAT
	data.connections = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	room.build(data, load("res://resources/room_templates/combate_salon.tres"))
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.projectile_container = world
	world.add_child(player)
	player.global_position = room.get_player_spawn_position()
	var parcial: PackedScene = load("res://scenes/enemies/parcial_sorpresa.tscn")
	room.start(player, false, [parcial])
	await _frames(2)

	print("\n2. Habitación")
	_check(room.get_alive_count() == 4, "Aparecen 4 enemigos (uno por cada 'E' de la plantilla)")
	_check(room.doors.get_child_count() == 4, "Se crean 4 puertas")
	var all_closed := true
	for door: Door in room.doors.get_children():
		all_closed = all_closed and not door.is_open
	_check(all_closed, "Las puertas empiezan cerradas")
	_check(player.health.current_health == 6, "El jugador empieza con 6 de estabilidad")

	print("\n3. Movimiento y colisión con el TileMapLayer")
	var start_pos := player.global_position
	Input.action_press("move_left")
	await _frames(20)
	Input.action_release("move_left")
	_check(player.global_position.x < start_pos.x - 20.0, "El jugador se mueve con move_left")
	for e: Enemy in room.enemies.get_children():
		e.move_speed = 0.0
		e.global_position = Vector2(560, 250)
	player.global_position = Vector2(150, 250)
	Input.action_press("move_down")
	await _frames(90)
	Input.action_release("move_down")
	_check(player.global_position.y < 288.0 and player.global_position.y > 240.0,
			"Las paredes de baldosas detienen al jugador")

	print("\n4. Disparo")
	await _frames(40)
	var enemy: Enemy = room.enemies.get_child(0)
	_check(enemy.is_active, "El enemigo se activa tras su aviso visual")
	player.global_position = Vector2(320, 150)
	enemy.global_position = Vector2(420, 150)
	var hp_before := enemy.health.current_health
	player.stats.crit_chance = 0.0  # sin críticos: el 5 % de crítico hacía fallar la prueba al azar
	Input.action_press("shoot_right")
	await _frames(4)
	Input.action_release("shoot_right")
	await _frames(40)
	_check(enemy.health.current_health == hp_before - 1, "Un proyectil quita 1 de vida al enemigo")
	enemy.global_position = Vector2(560, 250)
	await _frames(5)
	player.global_position = Vector2(320, 120)
	Input.action_press("shoot_up")
	await _frames(3)
	Input.action_release("shoot_up")
	await _frames(2)
	var shots_alive := 0
	for child in world.get_children():
		if child is Projectile:
			shots_alive += 1
	_check(shots_alive >= 1, "Hay un proyectil en vuelo hacia la pared")
	await _frames(40)
	shots_alive = 0
	for child in world.get_children():
		if child is Projectile:
			shots_alive += 1
	_check(shots_alive == 0, "El proyectil desaparece al chocar con la pared")

	print("\n5. Daño al jugador e invulnerabilidad")
	await _frames(70)
	var hp_player := player.health.current_health
	enemy.global_position = player.global_position
	await _frames(3)
	_check(player.health.current_health == hp_player - 1, "El contacto con un enemigo quita 1 de estabilidad")
	await _frames(20)
	_check(player.health.current_health == hp_player - 1, "Durante la invulnerabilidad no recibe más daño")
	enemy.global_position = Vector2(560, 250)

	print("\n6. Limpiar la sala abre las puertas")
	for e: Enemy in room.enemies.get_children():
		e.take_hit(99, Vector2.RIGHT)
	await _frames(3)
	_check(room.get_alive_count() == 0 and room.is_cleared, "La sala queda limpia")
	var all_open := true
	for door: Door in room.doors.get_children():
		all_open = all_open and door.is_open and door.blocker.disabled
	_check(all_open, "Las puertas se abren y dejan de bloquear")
	world.queue_free()
	await _frames(2)

	print("\n7. Derrota y reinicio en la partida completa")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.fixed_seed = 12345
	root.add_child(game)
	await _frames(3)
	for i in 6:
		game.player.health._invulnerable_left = 0.0
		game.player.take_hit(1)
	await _frames(3)
	_check(game.state == Game.State.DEFEAT and game.end_screen.visible and paused,
			"Estabilidad 0: aparece 'Semestre reprobado' y el juego se pausa")
	game.end_screen.restart_requested.emit()
	await _frames(3)
	_check(game.attempt == 2 and game.state == Game.State.PLAYING and not paused
			and game.player.health.current_health == 6, "Se puede reiniciar con estabilidad completa")

	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)
