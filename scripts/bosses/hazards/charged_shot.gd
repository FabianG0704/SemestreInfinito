class_name ChargedShot
extends Projectile
## Partícula con carga (El Experimentalista): un proyectil enemigo que curva
## su trayectoria durante `curve_time` segundos (las positivas en un sentido,
## las negativas en el otro) y luego sigue recto. Así nunca da vueltas sobre
## sí misma ni te encierra.

## +1 positiva, -1 negativa.
var charge: int = 1
var turn_rate: float = 1.1
var curve_time: float = 1.2
var _curve_left: float = 0.0


func _ready() -> void:
	super._ready()
	_curve_left = curve_time
	var color := Color(1.0, 0.4, 0.35) if charge > 0 else Color(0.35, 0.6, 1.0)
	$Glow.color = color


func _physics_process(delta: float) -> void:
	if _curve_left > 0.0:
		_curve_left -= delta
		direction = direction.rotated(turn_rate * charge * delta)
		rotation = direction.angle()
	super._physics_process(delta)
