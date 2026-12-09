extends SceneTree
## Prueba automática de la Fase 3: combate.
## Criterio del GDD: limpiar una sala abre sus puertas y permite obtener recompensas.
## Además: enemigos reutilizables con patrones, estadísticas y daño.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase3.gd

const ONE_ENEMY_LAYOUT := """####################
#..................#
#..................#
#..................#
#..................#
#..........E.......#
#..................#
#..................#
#..................#
####################"""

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


func _seconds(s: float) -> void:
	await _frames(int(s * 60.0))


## Sala de pruebas con un solo enemigo del tipo indicado y un jugador.
func _arena(enemy_path: String, player_pos: Vector2 = Vector2(150, 160)) -> Dictionary:
	var world := Node2D.new()
	root.add_child(world)
	var room: Room = load("res://scenes/rooms/room.tscn").instantiate()
	world.add_child(room)
	var data := RoomData.new()
	data.type = RoomData.Type.COMBAT
	data.connections = [Vector2i.UP, Vector2i.DOWN]
	var template := RoomTemplate.new()
	template.layout = ONE_ENEMY_LAYOUT
	room.build(data, template)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.projectile_container = world
	player.set_physics_process(false)  # que no lea el teclado durante la prueba
	world.add_child(player)
	player.global_position = player_pos
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	room.start(player, false, [load(enemy_path)], rng)
	await _frames(2)
	var enemy: Enemy = room.enemies.get_child(0)
	return {"world": world, "room": room, "player": player, "enemy": enemy}


func _count_of(parent: Node, type_name: String) -> int:
	var n := 0
	for c in parent.get_children():
		if c.get_script() and c.get_script().get_global_name() == type_name:
			n += 1
	return n


func _run() -> void:
	Pickup.require_interact = false  # Fase 7B: aquí los objetos se recogen al tocarlos, como antes
	print("\n=== Prueba Fase 3: combate ===")

	print("\n1. Estadísticas del jugador")
	var a := await _arena("res://scenes/enemies/parcial_sorpresa.tscn")
	var player: Player = a.player
	var stats := player.stats
	_check(stats.get_value(&"damage") == 1.0 and stats.get_value(&"fire_rate") == 3.0, "Valores base: daño 1, cadencia 3")
	stats.add_modifier(&"lapicero", &"damage", 1.0)
	_check(stats.get_value(&"damage") == 2.0, "Un modificador suma daño (+1 = 2)")
	stats.add_modifier(&"raiz", &"damage", 0.0, 1.5)
	_check(stats.get_value(&"damage") == 3.0, "Los multiplicadores se aplican después de las sumas ((1+1)×1.5 = 3)")
	stats.remove_modifiers(&"lapicero")
	stats.remove_modifiers(&"raiz")
	_check(stats.get_value(&"damage") == 1.0, "Quitar los modificadores devuelve el valor base")
	stats.add_modifier(&"cafe", &"fire_rate", 3.0)
	player.shoot(Vector2.RIGHT)
	_check(is_equal_approx(player._cooldown, 1.0 / 6.0), "La cadencia modificada cambia el tiempo entre disparos")
	stats.remove_modifiers(&"cafe")
	stats.add_modifier(&"calculadora", &"crit_chance", 1.0)
	player._cooldown = 0.0
	player.shoot(Vector2.LEFT)
	var last_shot: Projectile = a.world.get_child(a.world.get_child_count() - 1)
	_check(last_shot.is_crit and last_shot.damage == 2, "Con 100% de crítico el disparo hace el doble de daño")
	stats.remove_modifiers(&"calculadora")
	stats.add_modifier(&"excusa", &"max_stability", 2.0)
	_check(player.health.max_health == 8 and player.health.current_health == 8, "Subir la estabilidad máxima la amplía y la cura")
	a.world.queue_free()
	await _frames(2)

	print("\n2. Lista de enemigos y dificultad por distancia")
	var game_scene: PackedScene = load("res://scenes/main/game.tscn")
	var game: Game = game_scene.instantiate()
	game.fixed_seed = 42
	root.add_child(game)
	await _frames(3)
	_check(game.enemy_pool.size() == 7, "Hay 7 enemigos comunes en la lista (los 6 del GDD + Error de compilación, Fase 6)")
	var all_enemies_ok := true
	for entry in game.enemy_pool:
		var e := entry.scene.instantiate()
		all_enemies_ok = all_enemies_ok and e is Enemy and e.get_node_or_null("HealthComponent") != null
		e.free()
	_check(all_enemies_ok, "Todos heredan de Enemy y usan HealthComponent (reutilización)")
	var near_ok := true
	var far_has_deadline := false
	for i in 300:
		var d := RoomData.new(Vector2i(i, 7))
		d.distance = 1
		for scene in game.pick_enemies(d, 4):
			if scene.resource_path.ends_with("fecha_limite.tscn") or scene.resource_path.ends_with("estres.tscn") \
					or scene.resource_path.ends_with("companero_fantasma.tscn"):
				near_ok = false
		d.distance = 3
		for scene in game.pick_enemies(d, 4):
			if scene.resource_path.ends_with("fecha_limite.tscn"):
				far_has_deadline = true
	_check(near_ok, "En salas a distancia 1 solo salen enemigos básicos")
	_check(far_has_deadline, "En salas lejanas pueden salir enemigos difíciles (Fecha límite)")
	var d2 := RoomData.new(Vector2i(3, 4))
	d2.distance = 3
	_check(game.pick_enemies(d2, 4) == game.pick_enemies(d2, 4), "Misma semilla y sala = mismos enemigos")
	game.queue_free()
	await _frames(2)

	print("\n3. Parcial sorpresa y Trabajo pendiente")
	a = await _arena("res://scenes/enemies/parcial_sorpresa.tscn")
	_check(not a.enemy.is_active and not a.enemy.take_hit(1), "Durante el aviso de aparición no recibe daño")
	await _seconds(1.0)
	var dist_before: float = a.enemy.distance_to_target()
	await _seconds(0.5)
	_check(a.enemy.distance_to_target() < dist_before - 20.0, "Parcial sorpresa persigue al jugador")
	a.world.queue_free()
	a = await _arena("res://scenes/enemies/trabajo_pendiente.tscn")
	_check(a.enemy.health.max_health == 8 and a.enemy.move_speed < 50.0, "Trabajo pendiente: resistente (8) y lento")
	a.world.queue_free()

	print("\n4. Bug se divide al morir")
	a = await _arena("res://scenes/enemies/bug.tscn")
	await _seconds(1.0)
	a.enemy.take_hit(99, Vector2.RIGHT)
	await _frames(3)
	_check(a.room.get_alive_count() == 2 and a.room.enemies.get_child_count() == 2, "Al morir aparecen 2 bugs pequeños")
	_check(not a.room.is_cleared, "La sala sigue cerrada mientras queden bugs pequeños")
	await _seconds(0.5)
	for e: Enemy in a.room.enemies.get_children():
		e.take_hit(99, Vector2.RIGHT)
	await _frames(3)
	_check(a.room.get_alive_count() == 0 and a.room.is_cleared, "Al matar a los pequeños la sala queda limpia")
	a.world.queue_free()

	print("\n5. Compañero fantasma")
	a = await _arena("res://scenes/enemies/companero_fantasma.tscn")
	var ghost: EnemyGhost = a.enemy
	await _seconds(1.0)
	var pos_before := ghost.global_position
	var was_intangible := false
	var hit_while_faded := false
	for i in 220:
		await physics_frame
		if not ghost.is_tangible:
			was_intangible = true
			hit_while_faded = hit_while_faded or ghost.take_hit(1)
	_check(ghost.teleport_count >= 1 and ghost.global_position.distance_to(pos_before) > 40.0, "Desaparece y reaparece en otro sitio")
	_check(was_intangible and not hit_while_faded, "Mientras está desvanecido no recibe disparos")
	a.world.queue_free()

	print("\n6. Estrés dispara ráfagas")
	a = await _arena("res://scenes/enemies/estres.tscn", Vector2(150, 176))
	var shooter: EnemyShooter = a.enemy
	shooter.move_speed = 0.0
	var hp0: int = a.player.health.current_health
	var saw_telegraph := false
	for i in 240:  # 4 s
		await physics_frame
		if shooter.bursts_fired == 0 and shooter._telegraphing:
			saw_telegraph = true
		if shooter.bursts_fired >= 1:
			break
	_check(saw_telegraph and shooter.bursts_fired >= 1, "Avisa (se infla y enrojece) y luego dispara una ráfaga")
	_check(_count_of(a.room.effects, "Projectile") == 8, "La ráfaga tiene 8 proyectiles")
	shooter.attack_interval = 999.0  # que no dispare más
	shooter._attack_left = 999.0
	await _seconds(3.0)
	_check(a.player.health.current_health < hp0, "Sus proyectiles dañan al jugador")
	await _seconds(3.0)
	_check(_count_of(a.room.effects, "Projectile") == 0, "Los proyectiles enemigos desaparecen al chocar con las paredes")
	a.world.queue_free()

	print("\n7. Fecha límite explota")
	a = await _arena("res://scenes/enemies/fecha_limite.tscn", Vector2(320, 140))
	var clock: EnemyDeadline = a.enemy
	var hp1: int = a.player.health.current_health
	await _seconds(1.2)
	_check(clock.is_counting and clock.countdown_label.visible, "Cerca del jugador inicia una cuenta regresiva visible")
	await _seconds(1.8)
	_check(a.player.health.current_health == hp1 - 2, "La explosión quita 2 de estabilidad si estás cerca")
	_check(a.room.get_alive_count() == 0 and a.room.is_cleared, "Al explotar cuenta como enemigo eliminado")
	a.world.queue_free()

	print("\n8. Recompensas al limpiar salas (partida real, semilla 42)")
	game = game_scene.instantiate()
	game.fixed_seed = 42
	root.add_child(game)
	await _frames(3)
	var path := game.layout.find_path(game.layout.start_cell, game.layout.boss_cell)
	await _walk(game, path[1] - path[0])
	var first_cell := game.current_cell
	var doors_closed := true
	for door: Door in game.room.doors.get_children():
		doors_closed = doors_closed and not door.is_open
	_check(doors_closed and game.room.get_alive_count() > 0, "Sala de combate con enemigos y puertas cerradas")
	await _kill_all(game)
	var doors_open := true
	for door: Door in game.room.doors.get_children():
		doors_open = doors_open and door.is_open
	_check(doors_open, "Al limpiarla se abren las puertas")
	_check(game.room.has_reward() and game.rewards.has(first_cell), "Aparece una recompensa en el centro")
	var reward: Dictionary = game.rewards[first_cell]
	if reward.kind == Pickup.Kind.COFFEE:
		game.player.health._invulnerable_left = 0.0
		game.player.take_hit(1)
	var hp_before: int = game.player.health.current_health
	game.player.global_position = Room.CENTER
	await _frames(4)
	if reward.kind == Pickup.Kind.CREDITS:
		_check(game.player.credits == reward.amount and game.hud.credits_label.text == "×%02d" % reward.amount,
				"Recoger créditos los suma y el HUD lo muestra (+%d)" % reward.amount)
	else:
		_check(game.player.health.current_health == hp_before + 1, "Recoger café recupera 1 de estabilidad")
	_check(game.rewards[first_cell].taken and not game.room.has_reward(), "La recompensa recogida desaparece")
	# Ir a la siguiente sala, limpiarla y NO recoger; volver atrás y regresar.
	await _walk(game, path[2] - path[1])
	var second_cell := game.current_cell
	await _kill_all(game)
	await _walk(game, path[1] - path[2])
	_check(game.current_cell == first_cell and not game.room.has_reward(), "Una recompensa ya recogida no vuelve a aparecer")
	await _walk(game, path[2] - path[1])
	_check(game.current_cell == second_cell and game.room.has_reward(), "Una recompensa no recogida sigue ahí al volver")
	game.queue_free()
	await _frames(2)

	print("\n9. Café con la estabilidad llena")
	a = await _arena("res://scenes/enemies/parcial_sorpresa.tscn")
	a.room.spawn_reward(Pickup.Kind.COFFEE, 1)
	await _frames(1)
	a.player.global_position = Room.CENTER
	await _frames(4)
	_check(a.room.has_reward(), "Con la estabilidad llena el café se queda en el suelo")
	a.player.health.take_damage(1)
	await _frames(4)
	_check(not a.room.has_reward() and a.player.health.current_health == 6, "Al perder estabilidad, el café se recoge y cura")
	a.world.queue_free()

	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


func _walk(game: Game, dir: Vector2i) -> void:
	game.player.global_position = game.room.get_door(dir).to_global(Vector2(0, -6))
	await _frames(45)


func _kill_all(game: Game) -> void:
	for pass_i in 5:
		for e: Enemy in game.room.enemies.get_children():
			e.is_active = true
			e.is_tangible = true
			e.take_hit(999, Vector2.RIGHT)
		await _frames(3)
		if game.room.get_alive_count() == 0:
			return
