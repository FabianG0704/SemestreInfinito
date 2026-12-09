class_name Player
extends CharacterBody2D
## Protagonista: movimiento libre en 2D y disparo direccional independiente
## (WASD / stick izquierdo para moverse, flechas / stick derecho para disparar).
## Sus valores (velocidad, daño, cadencia...) vienen del componente PlayerStats.
## Fase 5: morral con objetos reales, sinergias, escudo (Excusa médica),
## compañeros (Trabajo en grupo), veneno y aspecto personalizable.

signal credits_changed(credits: int)
signal item_collected(item: ItemData)
signal synergy_activated(synergy: SynergyData)
## Se intentó comprar algo sin créditos suficientes.
signal purchase_failed(price: int)
signal shield_changed(charges: int)
## Fase 7B: con el morral lleno, el objeto más antiguo se deja en el suelo.
signal item_dropped(item: ItemData, at: Vector2)
## Fase 8A: con el morral lleno, la partida pregunta qué objeto dejar.
## Si nadie escucha esta señal (pruebas antiguas), se cambia el más antiguo.
signal swap_requested(pickup: Pickup)
## Cambió el contenido del morral (para el HUD).
signal bag_changed(items: Array[ItemData], size: int)

const COMPANION_SCENE := preload("res://scenes/player/companion.tscn")
const HOMING_SCENE := preload("res://scenes/player/homing_projectile.tscn")
## Separación angular entre proyectiles de un mismo disparo (Fotocopia del parcial).
const MULTI_SHOT_ANGLE := 0.16
## Estabilidad a partir de la cual se activa la Curva de notas.
const LOW_HP_THRESHOLD := 2

@export var projectile_scene: PackedScene
## Sinergias que pueden activarse (datos). Se comprueban al recoger cada objeto.
@export var synergy_pool: Array[SynergyData] = []
## Capacidad del morral (Fase 8A: 4, a pedido de Nicolas). Con el morral lleno
## eliges qué objeto dejar; el que dejas queda en el suelo para recuperarlo.
@export var max_items: int = 4
## Fase 7B: daño extra que recibes en los bloques avanzados (lo fija la partida).
var damage_taken_bonus: int = 0

## Nodo donde se crean los proyectiles. Lo asigna la raíz de partida
## (dependencia explícita, sin Autoload).
var projectile_container: Node
## Créditos (moneda gastable dentro del intento).
var credits: int = 0
## Morral: objetos obtenidos en este intento.
var items: Array[ItemData] = []
var active_synergies: Array[SynergyData] = []
## Golpes que todavía puede absorber en esta sala (Excusa médica).
var shield_left: int = 0
var look: Dictionary = PlayerLook.default_look()

@onready var health: HealthComponent = $HealthComponent
@onready var stats: PlayerStats = $Stats
@onready var visual: Node2D = $Visual
@onready var shield_visual: Node2D = $ShieldVisual
@onready var companions_node: Node2D = $Companions

## Fase 8B: animación del protagonista.
## Filas de la hoja: 0 abajo, 1 arriba, 2 derecha, 3 izquierda. Columnas:
## 0 quieta, 1 y 2 pasos, 3 recoger (mirando abajo).
const PICKUP_TIME := 0.7
var anim_frame: int = 0
var _pickup_left: float = 0.0
@onready var held_item: Sprite2D = $Visual/HeldItem
## Fase 8C: hojas de 8 direcciones (cuadros de 40×48 desde la corrección 8C,
## también para la estudiante original).
## Filas: 0 abajo, 1 abajo-izq, 2 izq, 3 arriba-izq, 4 arriba, 5 arriba-der,
## 6 der, 7 abajo-der. 4 fotogramas por fila. Animaciones: idle, walk, attack.
const SHEET_FPS := {"idle": 4.0, "walk": 8.0, "attack": 10.0, "pickup": 1.0}
## Correcciones 8D: pose de recoger (pickup.png, tools/make_pickup.py):
## se agacha, se estira y levanta el objeto con las dos manos.
const PICKUP_CROUCH := 0.08
const PICKUP_STRETCH := 0.16
const HELD_ITEM_Y_PICKUP := -35.0
const ATTACK_TIME := 0.4
const HELD_ITEM_Y_SHEET := -42.0
@onready var sheet: Sprite2D = $Visual/Sheet
@onready var sheet_accessory: Sprite2D = $Visual/Sheet/Accessory
## Dirección (fila de la hoja) y animación actuales; las leen las pruebas.
var facing8: int = 0
var sheet_anim: String = "idle"
var _sheet_textures: Dictionary = {}
var _accessory_textures: Dictionary = {}
var _anim_time: float = 0.0
var _attack_left: float = 0.0
var _shot_textures: Array = []

var _cooldown: float = 0.0
var _rng := RandomNumberGenerator.new()
var _time: float = 0.0
## Empuje externo de este fotograma (campos gravitacionales de Física).
var _push: Vector2 = Vector2.ZERO
## El empuje total nunca supera esta fracción de tu velocidad: siempre puedes
## avanzar contra él (regla de justicia de los jefes).
const MAX_PUSH_RATIO := 0.6


func _ready() -> void:
	health.died.connect(_on_died)
	stats.changed.connect(_on_stats_changed)
	health.max_health = int(stats.get_value(&"max_stability"))
	health.current_health = health.max_health
	_apply_look()
	shield_visual.visible = false


func set_look(p_look: Dictionary) -> void:
	look = PlayerLook.sanitize(p_look)
	if is_node_ready():
		_apply_look()


func _apply_look() -> void:
	PlayerLook.apply(visual, look)
	_sheet_textures.clear()
	_accessory_textures.clear()
	for anim: String in PlayerLook.SHEET_ANIMS:
		_sheet_textures[anim] = load(PlayerLook.sheet_path(look, anim))
		var path := PlayerLook.accessory_sheet_path(look, anim)
		_accessory_textures[anim] = load(path) if path != "" else null
	held_item.position.y = HELD_ITEM_Y_SHEET
	_shot_textures = PlayerLook.shot_textures(look)


## Fila de la hoja (8 direcciones) para una dirección.
static func dir_to_row8(dir: Vector2) -> int:
	var octant := wrapi(roundi(rad_to_deg(dir.angle()) / 45.0), 0, 8)  # 0 der, 2 abajo, 4 izq, 6 arriba
	return (octant + 6) % 8


func get_display_name() -> String:
	return str(look.get("name", PlayerLook.DEFAULT_NAME))


func _physics_process(delta: float) -> void:
	_time += delta
	var move_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := stats.get_value(&"move_speed")
	velocity = move_dir * speed + _push.limit_length(speed * MAX_PUSH_RATIO)
	_push = Vector2.ZERO
	move_and_slide()

	_cooldown = maxf(_cooldown - delta, 0.0)
	var aim := Input.get_vector("shoot_left", "shoot_right", "shoot_up", "shoot_down")
	if aim.length() > 0.5 and _cooldown <= 0.0:
		shoot(aim.normalized())

	_animate(delta, move_dir, aim)

	# Parpadeo mientras dura la invulnerabilidad tras un golpe.
	if health.is_invulnerable():
		visual.visible = (Time.get_ticks_msec() / 80) % 2 == 0
	else:
		visual.visible = true
	shield_visual.visible = shield_left > 0
	shield_visual.rotation = _time * 2.0


## Elige el fotograma: mira hacia donde disparas (o hacia donde caminas).
func _animate(delta: float, move_dir: Vector2, aim: Vector2) -> void:
	var look_dir := aim if aim.length() > 0.5 else move_dir
	_animate_sheet(delta, move_dir, look_dir)


## Reposo, caminar o atacar en 8 direcciones.
func _animate_sheet(delta: float, move_dir: Vector2, look_dir: Vector2) -> void:
	if look_dir.length() > 0.1:
		facing8 = dir_to_row8(look_dir)
	var picking := _pickup_left > 0.0
	if picking:
		_pickup_left -= delta
		picking = _pickup_left > 0.0
	var anim := "idle"
	if _attack_left > 0.0:
		_attack_left -= delta
		anim = "attack"
		picking = false
	elif picking and _sheet_textures.get("pickup") != null:
		anim = "pickup"
	elif move_dir.length() > 0.1:
		anim = "walk"
	if anim != sheet_anim:
		sheet_anim = anim
		_anim_time = 0.0
	else:
		_anim_time += delta
	var col := int(_anim_time * SHEET_FPS[anim])
	col = mini(col, 3) if anim == "attack" else col % 4
	var row := facing8
	if anim == "pickup":
		var t := PICKUP_TIME - _pickup_left
		col = 0 if t < PICKUP_CROUCH else (1 if t < PICKUP_STRETCH else 2 + int(t * 4.0) % 2)
		row = 0
		held_item.visible = col >= 2
		held_item.position.y = HELD_ITEM_Y_PICKUP - (1.0 if col == 3 else 0.0)
	else:
		held_item.visible = _pickup_left > 0.0
		held_item.position.y = HELD_ITEM_Y_SHEET
	sheet.texture = _sheet_textures[anim]
	sheet.frame = row * 4 + col
	anim_frame = sheet.frame
	sheet_accessory.texture = _accessory_textures.get(anim)
	if sheet_accessory.texture:
		sheet_accessory.frame = sheet.frame


## Pose de «¡lo tengo!»: levanta el objeto sobre la cabeza un momento.
func show_pickup(item: ItemData) -> void:
	var icon := item.get_icon() if item else null
	if icon == null or not is_node_ready():
		return
	held_item.texture = icon
	held_item.visible = true
	Audio.sfx(self, "recoger")
	held_item.position.y = HELD_ITEM_Y_PICKUP
	_pickup_left = PICKUP_TIME  # se agacha, se estira y lo levanta (pickup.png)


func shoot(dir: Vector2) -> void:
	if projectile_scene == null:
		push_error("Player: falta asignar projectile_scene.")
		return
	var container: Node = projectile_container if projectile_container else get_parent()
	Audio.sfx(self, "disparo", 0.08)
	_attack_left = ATTACK_TIME
	if sheet_anim == "attack":
		_anim_time = 0.0  # cada disparo reinicia el gesto de lanzar
	var count := int(stats.get_value(&"projectile_count"))
	var spread := stats.get_value(&"spread")
	var bonus := stats.get_value(&"low_hp_damage") if health.current_health <= LOW_HP_THRESHOLD else 0.0
	for i in count:
		var angle := (i - (count - 1) / 2.0) * MULTI_SHOT_ANGLE
		if spread > 0.0:
			angle += _rng.randf_range(-spread, spread)
		var shot_dir := dir.rotated(angle)
		var roll := stats.roll_damage(_rng, bonus)
		var projectile: Projectile = projectile_scene.instantiate()
		if _shot_textures.size() == 2:
			projectile.skin_texture = _shot_textures[0]
			projectile.skin_crit_texture = _shot_textures[1]
		projectile.setup(shot_dir, stats.get_value(&"shot_speed"), roll[0], stats.get_value(&"shot_range"))
		projectile.is_crit = roll[1]
		projectile.poison_chance = stats.get_value(&"poison_chance")
		projectile.pierce = int(stats.get_value(&"pierce"))
		projectile.explode_chance = stats.get_value(&"explode_chance")
		container.add_child(projectile)
		projectile.global_position = global_position + shot_dir * 12.0
	# Núcleo neuronal: proyectiles pequeños teledirigidos (1 de daño, más lentos).
	for i in int(stats.get_value(&"homing_shots")):
		var homing: HomingProjectile = HOMING_SCENE.instantiate()
		var side := 0.5 if i % 2 == 0 else -0.5
		homing.setup(dir.rotated(side), stats.get_value(&"shot_speed") * 0.8, 1, stats.get_value(&"shot_range") * 1.3)
		container.add_child(homing)
		homing.global_position = global_position + dir.rotated(side) * 10.0
	_cooldown = 1.0 / stats.get_value(&"fire_rate")


## Empuja al jugador durante este fotograma (se suma a otros empujes).
## El total se limita a MAX_PUSH_RATIO de su velocidad.
func add_push(push: Vector2) -> void:
	_push += push


## Empuje efectivo que se aplicaría ahora (para pruebas).
func get_push() -> Vector2:
	return _push.limit_length(stats.get_value(&"move_speed") * MAX_PUSH_RATIO)


## Interfaz común de daño (la usan enemigos y proyectiles).
## Con Excusa médica, el primer golpe de la sala se absorbe (cuenta como
## golpe recibido para el atacante y activa la invulnerabilidad).
func take_hit(amount: int, _from_direction: Vector2 = Vector2.ZERO) -> bool:
	if health.is_dead or health.is_invulnerable():
		return false
	if amount > 0:
		amount += damage_taken_bonus
	if shield_left > 0 and amount > 0:
		shield_left -= 1
		health._invulnerable_left = health.invulnerability_time
		shield_changed.emit(shield_left)
		Audio.sfx(self, "golpe")
		return true
	var hurt := health.take_damage(amount)
	if hurt:
		Audio.sfx(self, "dano")
	return hurt


## Recarga la Excusa médica (al limpiar una sala o entrar en una nueva).
func recharge_shield() -> void:
	var charges := int(stats.get_value(&"shield_charges"))
	if charges != shield_left:
		shield_left = charges
		shield_changed.emit(shield_left)


## Interfaz de recogida. Devuelve true si el objeto se consumió.
func collect(pickup: Pickup) -> bool:
	# (Solo con la recogida por E, la del juego real. Las pruebas antiguas que
	# recogen al tocar mantienen el cambio automático del más antiguo.)
	if needs_swap(pickup) and Pickup.require_interact and swap_requested.get_connections().size() > 0:
		if pickup.price > 0 and credits < pickup.price:
			purchase_failed.emit(pickup.price)  # sin dinero ni se pregunta
			return false
		swap_requested.emit(pickup)  # la partida pregunta qué dejar (antes de cobrar)
		return false
	if pickup.price > 0:
		if credits < pickup.price:
			purchase_failed.emit(pickup.price)
			return false
		if pickup.kind == Pickup.Kind.COFFEE and health.current_health >= health.max_health:
			return false  # no cobrar un café que no se puede tomar
		credits -= pickup.price
		credits_changed.emit(credits)
	match pickup.kind:
		Pickup.Kind.CREDITS:
			credits += pickup.amount + int(stats.get_value(&"credit_bonus"))
			credits_changed.emit(credits)
			Audio.sfx(self, "moneda", 0.05)
			return true
		Pickup.Kind.COFFEE:
			if health.current_health >= health.max_health:
				return false  # con la estabilidad llena, el café se queda en el suelo
			health.heal(pickup.amount)
			Audio.sfx(self, "curar")
			return true
		Pickup.Kind.STABILITY_UP:
			# Sube la estabilidad máxima (y con ello cura lo mismo).
			stats.add_modifier(&"bono_estabilidad", &"max_stability", float(pickup.amount))
			return true
		Pickup.Kind.ITEM:
			if pickup.item == null:
				return false
			if pickup.item.consumable:
				use_consumable(pickup.item)
				return true
			if is_bag_full():
				var old := items[0]
				remove_item(old)
				item_dropped.emit(old, pickup.global_position)
			add_item(pickup.item)
			return true
	return false


# --- Morral con límite y tecla E (Fase 7B) ------------------------------------------

func is_bag_full() -> bool:
	return items.size() >= max_items


## true si recoger `pickup` obliga a dejar otro objeto.
func needs_swap(pickup: Pickup) -> bool:
	return pickup.kind == Pickup.Kind.ITEM and pickup.item != null and not pickup.item.consumable and is_bag_full()


## Texto de ayuda que muestra un producto cuando estás encima ({e} = icono de la tecla).
func interact_hint(pickup: Pickup) -> String:
	var verb := "Comprar" if pickup.price > 0 else "Recoger"
	if needs_swap(pickup):
		return "{e} Cambiar (morral %d/%d)" % [items.size(), max_items]
	return "{e} %s" % verb


## Fase 8A: deja `old` en el suelo y se lleva el objeto de `pickup` (cobra si
## es de la Cafetería). Devuelve false si no alcanzan los créditos.
func replace_item(old: ItemData, pickup: Pickup) -> bool:
	if not old in items or pickup.item == null:
		return false
	if pickup.price > 0:
		if credits < pickup.price:
			purchase_failed.emit(pickup.price)
			return false
		credits -= pickup.price
		credits_changed.emit(credits)
	remove_item(old)
	item_dropped.emit(old, pickup.global_position)
	add_item(pickup.item)
	pickup.finish()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action("interact") and event.is_action_pressed("interact") and is_physics_processing():
		if interact():
			get_viewport().set_input_as_handled()


## Usa lo que haya a tu alcance (objetos, compras, ventanillas). Devuelve true si hizo algo.
func interact() -> bool:
	var best: Node = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group("interactable"):
		if node.is_queued_for_deletion() or not node.can_interact(self):
			continue
		var distance := global_position.distance_to(node.global_position)
		if distance < best_distance:
			best = node
			best_distance = distance
	if best == null:
		return false
	return best.interact(self)


## Saca un objeto del morral: quita sus efectos y las sinergias que dependían de él.
func remove_item(item: ItemData) -> void:
	items.erase(item)
	stats.remove_modifiers(item.id)
	var owned: Array[StringName] = []
	for owned_item in items:
		owned.append(owned_item.id)
	for synergy in active_synergies.duplicate():
		if not synergy.is_met(owned):
			active_synergies.erase(synergy)
			stats.remove_modifiers(synergy.id)
	recharge_shield()
	bag_changed.emit(items, max_items)


## Objetos de un solo uso: no ocupan espacio en el morral.
func use_consumable(item: ItemData) -> void:
	show_pickup(item)
	item.apply_to(stats)
	if item.heal_on_pickup > 0:
		health.heal(item.heal_on_pickup)
	item_collected.emit(item)


## Añade un objeto al morral, aplica sus modificadores y comprueba sinergias.
func add_item(item: ItemData) -> void:
	show_pickup(item)
	items.append(item)
	item.apply_to(stats)
	if item.heal_on_pickup > 0:
		health.heal(item.heal_on_pickup)
	item_collected.emit(item)
	var owned: Array[StringName] = []
	for owned_item in items:
		owned.append(owned_item.id)
	for synergy in synergy_pool:
		if not synergy in active_synergies and synergy.is_met(owned):
			active_synergies.append(synergy)
			synergy.apply_to(stats)
			synergy_activated.emit(synergy)
	recharge_shield()
	bag_changed.emit(items, max_items)


## Fase 8C: foto del jugador para el punto de guardado (morral, sinergias,
## modificadores de estadísticas, créditos y estabilidad). Se guarda en JSON.
func snapshot() -> Dictionary:
	var modifiers := {}
	for source: StringName in stats._modifiers:
		var per_stat := {}
		for stat: StringName in stats._modifiers[source]:
			per_stat[str(stat)] = (stats._modifiers[source][stat] as Dictionary).duplicate()
		modifiers[str(source)] = per_stat
	return {
		"items": items.map(func(item: ItemData) -> String: return item.resource_path),
		"synergies": active_synergies.map(func(synergy: SynergyData) -> String: return synergy.resource_path),
		"modifiers": modifiers,
		"credits": credits,
		"health": health.current_health,
	}


## Deja al jugador como en `snap` (sin volver a aplicar los objetos: los
## modificadores ya vienen en la foto).
func restore(snap: Dictionary) -> void:
	items.clear()
	for path in snap.get("items", []):
		if ResourceLoader.exists(str(path)):
			items.append(load(str(path)))
	active_synergies.clear()
	for path in snap.get("synergies", []):
		if ResourceLoader.exists(str(path)):
			active_synergies.append(load(str(path)))
	stats._modifiers.clear()
	var modifiers: Dictionary = snap.get("modifiers", {})
	for source: String in modifiers:
		stats._modifiers[StringName(source)] = {}
		for stat: String in modifiers[source]:
			var mod: Dictionary = modifiers[source][stat]
			stats._modifiers[StringName(source)][StringName(stat)] = {"add": float(mod.get("add", 0.0)), "mult": float(mod.get("mult", 1.0))}
	stats.changed.emit()
	health.current_health = clampi(int(snap.get("health", health.max_health)), 1, health.max_health)
	health.health_changed.emit(health.current_health, health.max_health)
	credits = int(snap.get("credits", 0))
	credits_changed.emit(credits)
	recharge_shield()
	bag_changed.emit(items, max_items)


func has_item(id: StringName) -> bool:
	for item in items:
		if item.id == id:
			return true
	return false


func _on_stats_changed() -> void:
	health.set_max_health(int(stats.get_value(&"max_stability")))
	_update_companions()


## Mantiene tantos compañeros como indique la estadística "companions".
func _update_companions() -> void:
	if not is_node_ready():
		return
	var wanted := int(stats.get_value(&"companions"))
	while companions_node.get_child_count() < wanted:
		var companion: Companion = COMPANION_SCENE.instantiate()
		companion.owner_player = self
		companion.slot = companions_node.get_child_count()
		companions_node.add_child(companion)
	while companions_node.get_child_count() > wanted:
		var last := companions_node.get_child(companions_node.get_child_count() - 1)
		companions_node.remove_child(last)
		last.queue_free()


func get_companions() -> Array[Node]:
	return companions_node.get_children()


func _on_died() -> void:
	set_physics_process(false)
	velocity = Vector2.ZERO
	visual.visible = true
	visual.modulate = Color(0.4, 0.4, 0.4, 0.7)
