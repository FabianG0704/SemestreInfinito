class_name SketchDraw
extends RefCounted
## Utilidades de dibujo "a mano": líneas temblorosas, óvalos y letras con
## pequeñas desviaciones. Si se redibuja cada ~0,12 s con otra semilla, el
## trazo "hierve", como una animación dibujada a lápiz.
## Estilo propio del proyecto: no usa recursos de otros juegos.


## Línea a mano alzada (dos trazos ligeramente distintos).
static func line(ci: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float,
		rng: RandomNumberGenerator, jitter: float = 1.0) -> void:
	for stroke in 2:
		var segments := maxi(2, int(a.distance_to(b) / 14.0))
		var points := PackedVector2Array()
		for i in segments + 1:
			var p := a.lerp(b, float(i) / segments)
			p += Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter))
			points.append(p)
		ci.draw_polyline(points, color, width if stroke == 0 else maxf(width * 0.5, 1.0))


## Polilínea abierta o cerrada a mano.
static func path(ci: CanvasItem, points: PackedVector2Array, color: Color, width: float,
		rng: RandomNumberGenerator, jitter: float = 1.0, closed: bool = false) -> void:
	var count := points.size() if closed else points.size() - 1
	for i in count:
		line(ci, points[i], points[(i + 1) % points.size()], color, width, rng, jitter)


## Óvalo a mano (contorno).
static func ellipse(ci: CanvasItem, center: Vector2, radii: Vector2, color: Color, width: float,
		rng: RandomNumberGenerator, jitter: float = 1.0) -> void:
	var points := PackedVector2Array()
	var steps := 28
	var start := rng.randf_range(0.0, TAU)
	for i in steps + 2:  # un poco más de una vuelta: el trazo se solapa como a lápiz
		var angle := start + TAU * i / steps
		var r := radii * (1.0 + rng.randf_range(-0.03, 0.03))
		points.append(center + Vector2(cos(angle) * r.x, sin(angle) * r.y)
				+ Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter)))
	ci.draw_polyline(points, color, width)


## Óvalo relleno con borde irregular.
static func filled_ellipse(ci: CanvasItem, center: Vector2, radii: Vector2, color: Color,
		rng: RandomNumberGenerator, jitter: float = 1.0) -> void:
	var points := PackedVector2Array()
	for i in 32:
		var angle := TAU * i / 32.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y)
				+ Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter)))
	ci.draw_colored_polygon(points, color)


## Rectángulo relleno con contorno a mano.
static func box(ci: CanvasItem, rect: Rect2, fill: Color, border: Color, width: float,
		rng: RandomNumberGenerator, jitter: float = 1.0) -> void:
	ci.draw_rect(rect, fill)
	var corners := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
			rect.end, Vector2(rect.position.x, rect.end.y)])
	path(ci, corners, border, width, rng, jitter, true)


## Ancho de un texto con la fuente y tamaño dados.
## Se suma el avance de cada letra porque text() dibuja letra por letra.
static func text_width(font: Font, value: String, size: int) -> float:
	var width := 0.0
	for i in value.length():
		width += font.get_char_size(value.unicode_at(i), size).x
	return width


## Texto con letras temblorosas. `pos` = línea base; si center, pos.x es el centro.
## bold = repasa cada letra (trazo más grueso, como marcador).
static func text(ci: CanvasItem, font: Font, pos: Vector2, value: String, size: int, color: Color,
		rng: RandomNumberGenerator, jitter: float = 1.0, center: bool = true, bold: bool = true) -> void:
	var x := pos.x - (text_width(font, value, size) / 2.0 if center else 0.0)
	for i in value.length():
		var character := value[i]
		var offset := Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter))
		var angle := rng.randf_range(-0.07, 0.07) * minf(jitter, 2.0)
		ci.draw_set_transform(Vector2(x, pos.y) + offset, angle, Vector2.ONE)
		ci.draw_char(font, Vector2.ZERO, character, size, color)
		if bold:
			ci.draw_char(font, Vector2(1, 0), character, size, color)
		x += font.get_char_size(value.unicode_at(i), size).x
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
