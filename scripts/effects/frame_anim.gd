class_name FrameAnim
extends Sprite2D
## Fase 8B: alterna los fotogramas de una tira de sprites (enemigos, Porti_lla).
## fps = 0 deja el fotograma quieto (lo elige otro script).

@export var fps: float = 3.0
## Fotogramas que se alternan (0 = todos los de la tira).
@export var frame_count: int = 0
## Fase 8D: primer fotograma de la animación (los jefes usan 2 en su fase 2).
@export var first_frame: int = 0

var _time: float = 0.0


func _ready() -> void:
	_time = randf() * 2.0  # que no se muevan todos a la vez


func _process(delta: float) -> void:
	if fps <= 0.0:
		return
	_time += delta
	var count := frame_count if frame_count > 0 else hframes * vframes
	frame = first_frame + int(_time * fps) % count
