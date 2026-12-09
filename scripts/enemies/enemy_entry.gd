class_name EnemyEntry
extends Resource
## Entrada de la lista de enemigos que pueden aparecer en las salas.
## Permite ajustar la dificultad sin tocar código.

@export var scene: PackedScene
## Distancia mínima (en salas desde el inicio) para que pueda aparecer.
## Así la dificultad depende de lo lejos que esté la sala, no de la plantilla.
@export var min_distance: int = 1
## Peso relativo al elegir al azar (más peso = más frecuente).
@export var weight: float = 1.0
