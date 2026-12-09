class_name Boss
extends Enemy
## Base de los jefes (guardianes académicos). Reutiliza todo lo de Enemy
## (vida, daño, contacto, muerte) y añade:
## - Fases según el porcentaje de vida, con una transición en la que es invulnerable.
## - Un pequeño planificador de acciones con retraso, para avisar antes de atacar.
## - Un registro de ataques (útil para las pruebas y para depurar).
## Fase 8D: dibujo en pixel art (Visual/Art: 2 fotogramas por fase) y una
## animación al vencerlo (BossDefeatFx).

signal phase_changed(phase: int)
signal attack_started(attack_name: String)

## Fracciones de vida a las que cambia de fase. [0.5] = fase 2 al 50 %.
@export var phase_thresholds: Array[float] = [0.5]
@export var phase_transition_time: float = 1.5

var phase: int = 1
var attack_log: Array[String] = []
var is_transitioning: bool = false
var _transition_left: float = 0.0
var _pending: Array = []  # [segundos_restantes, Callable]


func _ready() -> void:
	super._ready()
	health.health_changed.connect(_on_boss_health_changed)


## La entrada del jefe: aparece poco a poco (en vez de parpadear).
func _spawn_telegraph(time_left: float) -> void:
	visual.modulate.a = 1.0 - clampf(time_left / maxf(spawn_delay, 0.01), 0.0, 1.0)


func take_hit(amount: int, from_direction: Vector2 = Vector2.ZERO) -> bool:
	if is_transitioning:
		return false
	return super.take_hit(amount, from_direction)


## Ejecuta `action` dentro de `seconds` segundos (se cancela si el jefe muere).
func schedule(seconds: float, action: Callable) -> void:
	_pending.append([seconds, action])


func log_attack(attack_name: String) -> void:
	attack_log.append(attack_name)
	attack_started.emit(attack_name)


## Posición del objetivo en coordenadas de la sala.
func target_local() -> Vector2:
	if is_instance_valid(target) and arena:
		return arena.to_local(target.global_position)
	return position


func _behaviour_process(delta: float) -> void:
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i][0] -= delta
		if _pending[i][0] <= 0.0:
			var action: Callable = _pending[i][1]
			_pending.remove_at(i)
			action.call()
	if is_transitioning:
		_transition_left -= delta
		visual.position = Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))
		if _transition_left <= 0.0:
			is_transitioning = false
			visual.position = Vector2.ZERO
		return
	_boss_process(delta)


func _on_boss_health_changed(current: int, maximum: int) -> void:
	if current <= 0 or phase - 1 >= phase_thresholds.size():
		return
	if float(current) / float(maximum) <= phase_thresholds[phase - 1]:
		phase += 1
		is_transitioning = true
		_transition_left = phase_transition_time
		_pending.clear()
		phase_changed.emit(phase)
		Audio.sfx(self, "jefe_fase")
		var art := get_node_or_null("Visual/Art") as FrameAnim
		if art and art.hframes >= 4:
			art.first_frame = 2  # dibujo furioso
		_on_phase_changed(phase)


## Al morir deja su animación de derrota en la sala (sigue aunque el juego se
## pause por la caja de diálogo).
func _on_death() -> void:
	var art := get_node_or_null("Visual/Art") as Sprite2D
	if art == null or art.texture == null:
		return
	var fx := BossDefeatFx.new()
	fx.setup(art, global_position)
	var holder: Node = arena if arena else get_parent()
	if holder:
		holder.add_child.call_deferred(fx)


# --- Ganchos para cada jefe ------------------------------------------------

## Lógica del jefe por fotograma (fuera de las transiciones).
func _boss_process(_delta: float) -> void:
	pass


func _on_phase_changed(_new_phase: int) -> void:
	pass
