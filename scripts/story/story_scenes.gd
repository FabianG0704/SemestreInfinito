class_name StoryScenes
extends RefCounted
## Fase 7: las escenas fijas de la historia (prólogo, reinicio, Evaluación
## definitiva y final principal), como páginas para StoryOverlay.
## Las que muestran el horario usan el orden REAL de este semestre, así que
## funcionan con cualquier orden de materias.

## Créditos del final. Cámbialos aquí si quieres otro texto.
const CREDITS_LINES: Array[String] = [
	"Un juego de",
	"Fabián García",
	"Paula Mendoza",
	"Deivid Peñaloza",
	"Daniel Castellanos",
	"",
	"Hecho con Godot 4.7",
	"Gracias por jugar.",
]

const RED := Color(0.8, 0.12, 0.12)
const GREEN := Color(0.15, 0.55, 0.25)
const INK := Color(0.1, 0.1, 0.12)


static func _schedule_rows(order: Array, approved: bool) -> Array:
	var rows: Array = []
	var days := ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes"]
	for i in order.size():
		var subject_name: String = order[i].display_name
		var day: String = days[i % days.size()]
		if approved:
			rows.append(["%s  ·  %s  ·  APROBADA" % [day, subject_name], GREEN])
		else:
			rows.append(["%s  ·  %s  ·  EN RIESGO" % [day, subject_name], RED])
	return rows


## Prólogo completo (primera vez) o corto (los siguientes intentos: el bucle).
static func prologue(order: Array, first_time: bool, attempt: int) -> Array:
	var count := order.size()
	var horario := {
		"style": "horario", "kind": "Encontrado sobre el escritorio", "title": "HORARIO: SEMESTRE ACTUAL",
		"rows": _schedule_rows(order, false),
	}
	if not first_time:
		horario["body"] = "El mismo horario. Las materias cambiaron de orden."
		return [
			{"style": "negro", "title": "Intento N.º %02d" % attempt,
				"body": "Despiertas otra vez en el mismo salón vacío.\nLos relojes marcan la misma hora. Nadie más parece notarlo."},
			horario,
		]
	horario["body"] = "Despiertas en un salón vacío, sin recordar cómo llegaste. Sobre el escritorio hay un horario con %d %s en rojo." % [
			count, "materia marcada" if count == 1 else "materias marcadas"]
	return [
		{"style": "negro", "title": "La última oportunidad",
			"body": "Parciales acumulados. Trabajos pendientes. Materias a punto de perderse.\nUna noche más estudiando... cierras los ojos «solo cinco minutos»."},
		horario,
		{"style": "telefono", "kind": "Notificación", "title": "SISTEMA DE CONTROL ACADÉMICO",
			"body": "Estudiante, su situación académica es crítica.\nMaterias pendientes: %d.\nNo podrá abandonar las instalaciones hasta completar su semestre.\nEn caso de fracaso, el semestre será reiniciado." % count},
		{"style": "altavoz", "kind": "Altavoces", "title": "ATENCIÓN",
			"body": "El periodo de cancelaciones ha finalizado. Los estudiantes con materias pendientes deberán permanecer en las instalaciones hasta completar su proceso de evaluación."},
	]


## Acto III: la salida sigue cerrada y aparece una asignatura nueva.
static func final_event(order: Array) -> Array:
	var rows := _schedule_rows(order, true)
	rows.append(["%s  ·  %s  ·  Docente desconocido" % ["Sábado", "EVALUACIÓN DEFINITIVA"], RED])
	return [
		{"style": "horario", "kind": "El horario cambió", "title": "HORARIO: SEMESTRE ACTUAL", "rows": rows,
			"body": "Aprobaste todas las materias, pero la salida sigue cerrada. En el horario aparece una asignatura que nunca matriculaste."},
	]


## Final principal (GDD 2). Correcciones 8D: escenas ilustradas con fundidos
## y cuadros de texto que cuentan qué pasó, antes de los créditos.
static func ending() -> Array:
	return [
		{"style": "escena", "art": "auditorio",
			"body": "El último examen termina. El Mariscal guarda su documento DEFINITIVA, se quita la gorra y la deja sobre el escritorio."},
		{"style": "escena", "art": "auditorio",
			"body": "«Muy bien loco, pasaste», repite en voz baja. Uno a uno, los relojes del auditorio vuelven a moverse."},
		{"style": "escena", "art": "habitacion",
			"body": "Despiertas en tu habitación. Afuera amanece. En la pantalla del portátil, todas tus materias dicen APROBADA. Cierras el portátil."},
		{"style": "telefono", "art": "habitacion", "kind": "Notificación", "title": "SISTEMA DE CONTROL ACADÉMICO",
			"body": "Bienvenido al nuevo semestre.\nSu matrícula ha sido generada exitosamente."},
		{"style": "negro", "title": "Final: Semestre aprobado",
			"body": "Aprobaste. Pero el sistema sigue ahí, esperando el próximo semestre.\n(Hay más de un final.)"},
		{"style": "creditos", "title": "SEMESTRE INFINITO", "body": "\n".join(CREDITS_LINES)},
	]


## Final alternativo, Cancelación (GDD 2): escapas, pero el bucle sigue.
static func cancellation() -> Array:
	return [
		{"style": "escena", "art": "ventanilla",
			"body": "Firmas. El funcionario sin rostro sella el papel con un guante blanco: «Cancelación aprobada. Fuera de plazo, pero aprobada»."},
		{"style": "escena", "art": "salida",
			"body": "La puerta principal se abre. Afuera hay una calle, un bus, gente normal. Sales corriendo sin mirar atrás."},
		{"style": "telefono", "art": "habitacion", "kind": "Notificación", "title": "SISTEMA DE CONTROL ACADÉMICO",
			"body": "Su cancelación fue procesada.\nLe recordamos que el próximo semestre empieza mañana.\nMatrícula generada automáticamente."},
		{"style": "negro", "title": "Final: Cancelación", "body": "Cancelar no era salir. Solo era aplazar."},
	]


## Correcciones 8D: final verdadero (GDD 2, ampliación). Tras vencer a tu
## reflejo: las calificaciones no determinan el valor de una persona.
static func true_ending() -> Array:
	return [
		{"style": "escena", "art": "reflejo",
			"body": "Tu reflejo cae de rodillas. Ya no tiene tu cara: solo una boleta de calificaciones arrugada entre las manos."},
		{"style": "escena", "art": "reflejo",
			"body": "«Si no apruebo, no soy nada», susurra. Te das cuenta de que esa voz siempre fue la tuya."},
		{"style": "escena", "art": "boletas",
			"body": "Las notas, los parciales y las fechas de entrega se sueltan en el aire. Son solo papeles. Siempre lo fueron."},
		{"style": "escena", "art": "amanecer",
			"body": "Despiertas. No hay notificación. Afuera amanece y, por primera vez en mucho tiempo, no tienes prisa."},
		{"style": "negro", "title": "Final verdadero",
			"body": "Tus calificaciones dicen cómo te fue en un semestre.\nNo dicen quién eres."},
		{"style": "creditos", "title": "SEMESTRE INFINITO", "body": "\n".join(CREDITS_LINES)},
	]


## Correcciones 8D: el reflejo aparece en el auditorio (solo si se cumple lo
## del final verdadero).
static func reflection_appears() -> Array:
	return [
		{"style": "negro", "body": "El Mariscal se desvanece, pero la salida no aparece.\nEn el escenario queda alguien más. Tiene tu cara."},
		{"style": "altavoz", "kind": "Altavoces", "title": "ATENCIÓN",
			"body": "Estudiante pendiente de evaluación: usted mismo."},
	]


## Página para leer un documento del catálogo.
static func document_page(doc_id: String) -> Dictionary:
	var doc := StoryCatalog.get_doc(doc_id)
	if doc.is_empty():
		return {"style": "documento", "title": "(ilegible)", "body": ""}
	return {"style": "documento", "kind": doc["kind"], "title": doc["title"], "body": doc["text"]}
