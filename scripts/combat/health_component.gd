class_name HealthComponent
extends Node
## Componente reutilizable de vida.
## En el jugador representa la "Estabilidad"; en los enemigos, su resistencia.
## Se comunica solo con señales: no conoce al HUD ni a la partida.

signal health_changed(current: int, maximum: int)
signal damaged(amount: int)
signal died

@export var max_health: int = 3
## Segundos de invulnerabilidad tras recibir un golpe (0 = sin invulnerabilidad).
@export var invulnerability_time: float = 0.0

var current_health: int = 0
var is_dead: bool = false
var _invulnerable_left: float = 0.0


func _ready() -> void:
	current_health = max_health


func _physics_process(delta: float) -> void:
	if _invulnerable_left > 0.0:
		_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


## Aplica daño. Devuelve true si el golpe se aplicó.
func take_damage(amount: int) -> bool:
	if is_dead or amount <= 0 or is_invulnerable():
		return false
	current_health = maxi(current_health - amount, 0)
	_invulnerable_left = invulnerability_time
	damaged.emit(amount)
	health_changed.emit(current_health, max_health)
	if current_health == 0:
		is_dead = true
		died.emit()
	return true


func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	current_health = mini(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)


## Cambia la vida máxima (por ejemplo, por un objeto). Si sube, cura la diferencia.
func set_max_health(value: int) -> void:
	value = maxi(value, 1)
	var difference := value - max_health
	max_health = value
	if difference > 0:
		current_health += difference
	current_health = mini(current_health, max_health)
	health_changed.emit(current_health, max_health)
