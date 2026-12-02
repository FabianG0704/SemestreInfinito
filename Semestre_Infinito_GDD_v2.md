# SEMESTRE INFINITO
## Documento de diseño del videojuego (GDD)

**Versión:** 2.0 — diseño narrativo, jugable y técnico (30 de noviembre de 2026)  
**Lema:** Aprobar es la única forma de escapar.  
**Género:** Roguelite de acción, bullet hell, terror psicológico y sátira universitaria.  
**Perspectiva:** 2D cenital, pixel art.  
**Motor y lenguaje:** Godot Engine 4.7.2 Standard + GDScript.  
**Plataforma:** Windows (principal); navegador web (secundaria, futura).  
**Inspiración:** The Binding of Isaac, especialmente su exploración por habitaciones, generación procedural, patrones de combate y sinergias entre objetos. El juego tendrá historia, personajes, recursos gráficos y mecánicas propias.

> Contexto para Claude: este es un proyecto libre de una asignatura universitaria. El documento reúne las ideas narrativas y mecánicas planteadas hasta ahora. Los valores numéricos son propuestas ajustables, no requisitos definitivos. Se ha elegido Godot 4 Standard con GDScript y renderizador Compatibility. Usar la versión estable 4.7.2 como referencia inicial. Priorizar una versión pequeña, funcional y ampliable antes de implementar todas las ideas.

## 1. Concepto y pilares

Un estudiante de Ingeniería de Sistemas queda atrapado en una versión distorsionada de su universidad. Para salir debe aprobar sus materias derrotando a los guardianes de cada bloque académico. Si pierde toda su estabilidad, el semestre se reinicia y la universidad cambia su distribución.

- Exploración procedural: cada intento presenta una combinación distinta de salas, enemigos, recompensas y orden de materias.
- Combate en tiempo real: desplazamiento, disparos, esquivas y patrones reconocibles de enemigos.
- Progresión roguelite: perder implica reiniciar la partida, pero ciertos desbloqueos y descubrimientos permanecen.
- Identidad universitaria: materias, parciales, cafeterías, créditos, trabajos pendientes y situaciones reconocibles por los estudiantes.
- Terror psicológico combinado con humor absurdo, sin convertir la experiencia en una historia exclusivamente deprimente.
- Jefes con mecánicas propias relacionadas con sus asignaturas, no simples cambios de apariencia.

## 2. Historia

### Prólogo: la última oportunidad

El protagonista atraviesa el semestre más difícil de su carrera. Tiene parciales acumulados, trabajos pendientes y materias en riesgo de perder. Una noche se queda dormido mientras estudia. Despierta en un salón universitario vacío, sin recordar cómo llegó allí. Sobre el escritorio encuentra un horario con cinco asignaturas marcadas en rojo.

Los pasillos no tienen salida, las aulas cambian de posición, las ventanas muestran un vacío infinito y los relojes están detenidos. En su teléfono aparece una notificación:

> SISTEMA DE CONTROL ACADÉMICO  
> Estudiante, su situación académica es crítica.  
> Materias pendientes: 5.  
> No podrá abandonar las instalaciones hasta completar su semestre.  
> En caso de fracaso, el semestre será reiniciado.

Los altavoces anuncian:

> El periodo de cancelaciones ha finalizado. Los estudiantes con materias pendientes deberán permanecer en las instalaciones hasta completar su proceso de evaluación.

Cada materia ocupa un bloque académico dominado por una entidad que representa las exigencias y dificultades de esa asignatura. El protagonista debe derrotarlas para abrir la salida.

### Acto I: las materias pendientes

Durante la exploración, el estudiante encuentra apuntes, mensajes y documentos dejados por otros alumnos. Inicialmente cree que aprobar todas las asignaturas será suficiente.

Fragmentos de historia posibles:

- «Llevo tantos semestres aquí que ya no recuerdo qué estaba estudiando».
- «Los salones cambian, pero los profesores siempre están ahí».
- «El estudiante de rojo dice que ya me conoce. Nunca lo había visto».

### Acto II: el descubrimiento

En el laboratorio de Física, El Experimentalista estudia una anomalía temporal. Al derrotarlo, el protagonista obtiene un documento que explica que el sistema académico fue diseñado para impedir que los estudiantes abandonaran la universidad sin aprobar. El sistema dejó de funcionar correctamente y, cuando un estudiante fracasa, retrocede el tiempo hasta el inicio del semestre.

El Arquitecto, una inteligencia artificial que administra el programa académico, puede servir como otro vínculo narrativo con el sistema, aunque su responsabilidad exacta en el origen del bucle queda abierta.

El hallazgo de Física puede ocurrir en cualquier posición de la partida: el orden de los bloques es variable, por lo que la historia debe funcionar mediante fragmentos y no depender de un orden fijo.

### Acto III: la evaluación definitiva

Tras aprobar las cinco materias, la salida sigue cerrada. El horario muestra una nueva asignatura que nunca estuvo matriculada:

> EVALUACIÓN DEFINITIVA — Docente desconocido.

El estudiante accede al último auditorio y se enfrenta a El Soviético, guardián final del sistema. Nadie recuerda haberlo derrotado. Representa la presión académica acumulada, y combina los desafíos de las materias anteriores.

### Epílogo y finales

**Final principal — Semestre aprobado:** el protagonista derrota al jefe final, despierta en su habitación y comprueba que todas sus materias están aprobadas. Cierra el portátil y recibe una notificación: «Bienvenido al nuevo semestre. Su matrícula ha sido generada exitosamente». Pantalla negra y créditos.

**Final alternativo — Cancelación (ampliación):** una salida secreta permite cancelar el semestre, pese a que el periodo oficial ha terminado. El protagonista escapa, pero descubre que el bucle sigue existiendo. La cancelación es una ruta alternativa ficticia, no una derrota automática.

**Final verdadero (ampliación):** después de varias victorias y de reunir documentos secretos, comprende que la universidad distorsionada refleja también su miedo al fracaso. Se desbloquea un jefe oculto: una versión de sí mismo consumida por la obsesión de aprobar. El mensaje final es que las calificaciones no determinan el valor de una persona.

La historia puede transmitirse con textos cortos, escenas estáticas, diálogos y elementos del escenario, sin exigir cinemáticas complejas.

## 3. Bucle de jugabilidad

1. Matricular semestre e iniciar una partida.
2. Despertar en el salón inicial.
3. Generar el bloque académico y explorar sus salas.
4. Combatir enemigos, encontrar objetos, conseguir créditos y recuperar estabilidad.
5. Entrar en el aula de parciales y derrotar al jefe.
6. Aprobar la materia, recibir una recompensa y pasar al siguiente bloque.
7. Repetir hasta aprobar las cinco materias.
8. Enfrentarse a El Soviético y completar el semestre.
9. Si la estabilidad llega a cero, mostrar el historial académico del intento y permitir reiniciar.

```mermaid
flowchart TD
    A[Matricular semestre] --> B[Generar bloque académico]
    B --> C[Explorar, combatir y obtener objetos]
    C --> D[Parcial: jefe de materia]
    D -->|Victoria| E{¿Todas las materias aprobadas?}
    E -->|No| B
    E -->|Sí| F[Evaluación definitiva: El Soviético]
    F -->|Victoria| G[Semestre aprobado]
    C -->|Estabilidad agotada| H[Semestre reprobado]
    D -->|Derrota| H
    F -->|Derrota| H
    H --> I[Historial y desbloqueos]
    I --> A
```

## 4. Generación procedural

Cada bloque representa una materia y contiene un conjunto conectado de habitaciones. La propuesta original contemplaba de 6 a 12 salas; para la versión completa inicial se recomienda empezar con 5 a 8 salas por bloque y ajustar según pruebas. El jefe aparece al final de cada bloque, tras recorrer una ruta de salas; la cantidad exacta de combates requeridos queda por definir.

### Reglas propuestas de generación

- El orden de las cinco materias se mezcla al empezar la partida, sin repetir ninguna dentro del mismo semestre.
- El jefe final siempre aparece después de las cinco materias.
- Generar un grafo conectado sobre una cuadrícula, con una sala inicial, ruta principal y ramas opcionales.
- Utilizar plantillas de habitaciones diseñadas manualmente y seleccionadas proceduralmente; no es necesario generar cada baldosa desde cero.
- Colocar la sala del jefe en un extremo alcanzable, preferiblemente alejado del inicio.
- Garantizar una ruta válida y que ninguna puerta obligatoria conduzca a un espacio inexistente.
- Las puertas de combate se cierran mientras haya enemigos y se abren al limpiar la habitación (propuesta de implementación).
- Las recompensas, los enemigos, las tiendas y las salas especiales pueden variar en cada intento.
- Escalar dificultad según la posición del bloque, no únicamente según su materia, para que el orden aleatorio sea viable.
- Usar una semilla aleatoria reproducible para depuración y pruebas (recomendación técnica).
- La generación procedural aporta variedad, aunque no garantiza que jamás se repita una configuración.

Ejemplo de distribución, no un mapa obligatorio:

```text
                  [JEFE]
                     |
 [SECRETA] ----- [COMBATE] ----- [DESCANSO]
                     |
 [OBJETO]         [COMBATE]      [TIENDA]
    |                |              |
 [COMBATE] ------ [COMBATE] ----- [COMBATE]
                     |
                  [INICIO]
```

### Tipos de sala

| Sala | Función |
|---|---|
| Salón inicial | Zona segura de inicio del bloque. |
| Salón de clases | Combate contra enemigos comunes. |
| Biblioteca | Objetos y mejoras. |
| Cafetería | Compra de consumibles y recuperación. |
| Enfermería | Recuperación de estabilidad. |
| Laboratorio | Desafíos especiales con recompensa. |
| Baño | Posible acceso a una sala secreta. |
| Sala de profesores | Minijefe opcional. |
| Aula de parciales | Jefe de la materia. |
| Auditorio | Evaluación definitiva. |

## 5. Protagonista y combate

Un estudiante ficticio, inicialmente sin nombre definitivo. Utiliza proyectiles para combatir a las manifestaciones de sus problemas académicos. Su aspecto y arma inicial aún no están definidos. Se propone teclado y mando; las asignaciones concretas pueden ajustarse durante el prototipo.

Mecánicas propuestas: movimiento libre en 2D, ataque direccional independiente del movimiento, colisiones, daño, breve invulnerabilidad tras recibir un golpe, enemigos con señales visuales antes de los ataques peligrosos y recogida de objetos. Una esquiva activa puede evaluarse, pero no es un requisito cerrado.

Estadísticas: estabilidad máxima y actual, daño, cadencia de disparo, alcance, velocidad de movimiento, probabilidad de crítico y efectos especiales de objetos.

## 6. Guardianes académicos

Los personajes son entidades ficticias, no reproducciones literales de personas. Los guiños universitarios se expresan mediante nombres simbólicos, aficiones generales o mecánicas, evitando nombres reales, voces, rasgos faciales reconocibles y datos personales. Las frases de los jefes son inventadas para el juego y no citas de profesores reales.

### 6.1. Matemáticas — El Retoño de Zeus

**Nombre elegido por el autor.** Antigua entidad arbórea de carácter mitológico, capaz de controlar los números, la geometría y los rayos. Sus raíces se extienden por los cimientos universitarios.

- Diseño: árbol humanoide, raíces, ramas eléctricas, runas y fórmulas flotantes.
- Arena: aula cubierta de raíces, pizarras y figuras geométricas.
- Ataques: rayos siguiendo patrones geométricos; raíces que limitan el movimiento; proyectiles sinusoidales; tormenta eléctrica en la segunda fase.
- Frase de entrada: «Puedes escapar de muchas cosas, pero no de las matemáticas».
- Recompensa: **Raíz del conocimiento**, aumenta el daño.

### 6.2. Programación — El Arquitecto

Inteligencia artificial creada para mejorar el sistema educativo que terminó asumiendo el control del programa académico. Su nombre alude tanto al diseño de software como a su posición de autoridad.

- Diseño: humanoide digital o núcleo robótico con cables, hologramas y código corrupto.
- Arena: laboratorio informático con pantallas y terminales.
- Ataques: invoca robots y bugs; imita algunos movimientos del jugador; crea copias digitales; cambia patrones al perder salud, simulando aprendizaje.
- El aprendizaje puede implementarse mediante reglas y estados predefinidos; no requiere entrenar ni integrar una IA real.
- Frase: «Tu rendimiento no cumple con los parámetros establecidos. Iniciando optimización».
- Recompensa: **Núcleo neuronal**, agrega un proyectil pequeño teledirigido.
- Nombres alternativos: El Oráculo Digital, El Director Sintético, El Algoritmo Supremo.

### 6.3. Bases de Datos — El Guardián del Registro

Entidad que custodia los registros académicos y combina el manejo de datos con una estética futbolística.

- Diseño: guardián tecnológico con elementos de portero y balones energéticos.
- Arena: cancha distorsionada mezclada con servidores y almacenamiento de información.
- Ataques: balones de energía que rebotan contra las paredes; barridas y embestidas; bloques de datos que obstruyen caminos; bloqueo temporal de proyectiles como un portero.
- Ataque especial **Eliminación en cascada**: destruye progresivamente bloques de la sala y obliga a reposicionarse.
- Frase: «Aquí no entra nadie sin estar registrado».
- Recompensa: **Clave primaria**, aumenta la velocidad de movimiento y permite que ciertos proyectiles atraviesen enemigos.

### 6.4. Física — El Experimentalista

Científico loco que lleva incontables semestres intentando explicar el bucle. Sus experimentos alteran las leyes de la realidad. Física sustituye a Investigación en el diseño actual, por su reputación como materia difícil.

- Diseño: bata, gafas de laboratorio, cabello desordenado, partículas y aparatos experimentales.
- Arena: péndulos, circuitos, pizarras con ecuaciones incompletas y restos de experimentos fallidos.
- Ataques: campos gravitacionales de atracción; partículas con cargas positivas y negativas; proyectiles parabólicos; inversión temporal de una fuerza o del campo gravitacional de la arena.
- Frase: «La teoría era correcta. El problema siempre fue el estudiante».
- Recompensa: **Partícula inestable**, probabilidad de pequeñas explosiones al impactar.
- Función narrativa: conoce parcialmente el bucle; su derrota permite encontrar el documento que explica el reinicio temporal.

### 6.5. Redes — El Nodo Maestro

Entidad que controla todas las conexiones de la universidad. Ninguna información puede entrar o salir sin su autorización. Por ahora no está inspirado en un profesor concreto.

- Diseño: criatura tecnológica formada por cables, routers, switches y nodos luminosos.
- Arena: laboratorio de redes distorsionado.
- Ataques: rayos eléctricos entre nodos; transmisión de proyectiles de un nodo a otro; zonas de desconexión peligrosas; dispositivos invocados que pueden destruirse.
- Frase: «Destino inaccesible. Conexión rechazada».
- Recompensa: **Ancho de banda**, aumenta la cadencia de ataque.

## 7. Jefe final — El Soviético

Nombre preferido provisionalmente por el autor; **El Mariscal** es la alternativa más sutil. Otros nombres considerados: El Zar del Cero, El Comisario, El General del Invierno, El Invicto y El Director de Hierro.

Es una entidad ficticia e imponente que custodia la evaluación definitiva. Su estética invernal y su autoridad representan la dificultad del último desafío, sin implicar ideología política ni una recreación de una persona real.

- Diseño: abrigo oscuro, silueta misteriosa, motivos de invierno, ojos luminosos y documentos académicos flotantes.
- Arena: auditorio gigantesco, escritorios vacíos, relojes detenidos y temperaturas imposibles.
- Entrada: «Así que aprobaste todas las materias... Veamos si realmente mereces pasar de semestre».

| Fase | Mecánicas |
|---|---|
| I — Evaluación inicial | Ataques precisos, patrones de proyectiles y presión progresiva. |
| II — Invierno académico | Congela zonas de la arena, reduce el espacio seguro y genera tormentas de proyectiles. |
| III — La Definitiva | Combina versiones modificadas de los ataques de los cinco guardianes anteriores. |

La tercera fase recupera el concepto original de **La Definitiva**, una manifestación formada por actas, boletines, relojes, exámenes y rostros sin identidad. Puede ser una transformación visual de El Soviético, no necesariamente otro jefe separado.

## 8. NPC secreto — El de Rojo

Estudiante ficticio, carismático, amistoso y reconocible por su camiseta roja. Se propone una silueta baja y robusta, piel morena y un diseño estilizado genérico, sin reproducir una cara real. Es un guiño afectuoso a la comunidad estudiantil.

- No es jugable, no es enemigo ni jefe y no es obligatorio para completar la partida.
- Aparece aleatoriamente en la cafetería, salones abandonados o cerca de un jefe.
- Puede regalar un consumible, recuperar un punto de estabilidad o simplemente conversar.
- Recuerda los reinicios anteriores y parece conocer al protagonista desde hace mucho tiempo. Nunca explica por qué.
- Sus apariciones deben ser poco frecuentes para conservar el misterio.

Diálogos posibles:

- «¿También estás viendo esa materia? Uy, hermano...».
- «Yo conozco a alguien que la pasó. Creo».
- «Eso está fácil, lo difícil es lo que viene».
- «¿Otra vez por aquí? Si nos vimos hace un semestre».
- «Tranqui, parcero. Todavía puedes cancelar».
- «Yo solo vine a saludar».

**Logro secreto:** Todo el mundo lo conoce — encontrar al estudiante de rojo en tres semestres diferentes.

## 9. Enemigos comunes

| Enemigo | Comportamiento |
|---|---|
| Parcial sorpresa | Hoja poseída que persigue rápidamente al jugador. |
| Bug | Criatura digital que se divide al morir. |
| Fecha límite | Reloj que explota tras una cuenta regresiva visible. |
| Compañero fantasma | Desaparece y reaparece en otras posiciones. |
| Trabajo pendiente | Montón de libros resistente y lento. |
| Estrés | Sombra que dispara en múltiples direcciones. |

Para alcanzar los 8–10 tipos propuestos se pueden añadir variantes temáticas o enemigos nuevos. Ejemplos opcionales: Error de compilación (disparo intermitente), Paquete perdido (se desplaza entre nodos), Dato corrupto (bloque móvil) y Partícula cargada (trayectoria curva). No son diseños definitivos.

## 10. Objetos, consumibles y recompensas

Los objetos se acumulan dentro de la partida y pueden producir sinergias. Algunos otorgan mejoras permanentes durante el intento; otros son consumibles de un solo uso.

| Objeto | Efecto propuesto |
|---|---|
| Café recalentado | Aumenta la velocidad de ataque. |
| Lapicero prestado | Aumenta el daño. |
| Calculadora científica | Aumenta la probabilidad de crítico. |
| Fotocopia del parcial | Añade proyectiles adicionales. |
| Portátil de alto rendimiento | Aumenta la cadencia de disparo. |
| Apuntes del compañero | Mejora el alcance. |
| Beca universitaria | Aumenta los créditos obtenidos. |
| Memoria USB infectada | Aplica veneno mediante proyectiles. |
| Plazo extendido | Ralentiza enemigos. |
| Excusa médica | Absorbe un golpe sin recibir daño. |
| Trabajo en grupo | Invoca un compañero que ayuda a atacar. |
| Código de Stack Overflow | Aumenta daño y reduce precisión. |
| Trasnocho | Aumenta ataque considerablemente a cambio de estabilidad. |
| Curva de notas | Aumenta daño cuando queda poca estabilidad. |
| Café de la cafetería | Recupera estabilidad. |
| Raíz del conocimiento | Recompensa de Matemáticas: aumenta daño. |
| Núcleo neuronal | Recompensa de Programación: proyectil teledirigido adicional. |
| Clave primaria | Recompensa de Bases de Datos: velocidad y perforación. |
| Partícula inestable | Recompensa de Física: explosiones ocasionales. |
| Ancho de banda | Recompensa de Redes: mayor cadencia. |

Ejemplos de sinergias propuestas: Fotocopia del parcial + Partícula inestable (varios proyectiles explosivos); Núcleo neuronal + Ancho de banda (más proyectiles teledirigidos); Clave primaria + Memoria USB infectada (proyectiles perforantes que aplican veneno). Definir límites y reglas de acumulación mediante pruebas de balance.

## 11. Progresión, derrota y economía

Cuando la estabilidad llega a cero, se pierde el inventario, las mejoras de ese intento y el progreso de materias. El estudiante despierta nuevamente en el salón inicial. La distribución se vuelve a generar.

Separar dos conceptos para evitar confusión (propuesta): **créditos** como moneda gastable en cafeterías dentro de una partida y **créditos académicos** como recompensa persistente por logros o materias aprobadas. Estos últimos pueden desbloquear objetos, salas, personajes futuros, jefes alternativos y fragmentos narrativos.

Ejemplo de pantalla de derrota (valores ficticios):

```text
          SISTEMA DE CONTROL ACADÉMICO
               SEMESTRE REPROBADO
                  Intento N.º 07

 Matemáticas          4.2   APROBADA
 Programación         3.8   APROBADA
 Bases de Datos       2.1   REPROBADA
 Redes                 —    PENDIENTE
 Física                —    PENDIENTE

 Materias aprobadas: 2/5
 Salas completadas: 23
 Créditos académicos obtenidos: 6

             [REINICIAR SEMESTRE]
```

Las notas son una representación narrativa del desempeño. La fórmula de calificación no se ha definido; en el MVP puede usarse simplemente el estado aprobada/reprobada/pendiente.

Frase recurrente al reiniciar: «Tranquilo, estudiante. Siempre puedes volver a matricular la materia».

## 12. Interfaz y terminología

| Concepto habitual | Nombre dentro del juego |
|---|---|
| Vida | Estabilidad |
| Monedas | Créditos |
| Piso o nivel | Bloque académico |
| Jefe | Parcial |
| Jefe final | Definitiva |
| Game Over | Semestre reprobado |
| Nueva partida | Matricular semestre |
| Inventario | Morral |
| Tienda | Cafetería |
| Mapa | Horario académico |
| Modo difícil (futuro) | Habilitación |
| Estadísticas de partida | Historial académico |

Pantallas propuestas: menú principal, HUD de combate (estabilidad, créditos, materia y minimapa), inventario, pausa, introducción de jefe, resultados de derrota, victoria y créditos finales. El menú puede adoptar la estética de un portal académico ficticio.

## 13. Dirección artística y sonido

- Pixel art 2D cenital con habitaciones delimitadas, iluminación tenue y pasillos universitarios deteriorados.
- Aulas, bibliotecas, cafeterías y laboratorios reconocibles, pero alterados por el bucle.
- Cada materia debe tener una identidad visual: Matemáticas (raíces, geometría y electricidad); Programación (glitches y hologramas); Bases de Datos (servidores y cancha); Física (aparatos y anomalías); Redes (cables y nodos); Definitiva (auditorio helado y documentos).
- Mantener legibilidad de proyectiles y señales de peligro por encima de efectos decorativos.
- Sonido propuesto: fluorescentes, relojes, altavoces, sonidos de teclado, interferencias y música que aumenta su intensidad durante los jefes.
- El terror proviene de la atmósfera, el espacio imposible y la presión académica. El humor proviene de los objetos, mensajes y diálogos.
- Usar gráficos, música y recursos originales o con licencias compatibles. No copiar sprites, sonidos ni personajes de The Binding of Isaac, ni usar logotipos oficiales de la universidad sin autorización.

## 14. Alcance y prioridades

| Característica | MVP recomendado | Versión objetivo | Ampliación futura |
|---|---:|---:|---:|
| Personajes jugables | 1 | 1 | Hasta 5 |
| Materias | 3 | 5 | 5–8 |
| Jefes de materia | 3 | 5 | Variantes adicionales |
| Jefe final | Opcional en prototipo | 1 | Jefe oculto |
| Enemigos comunes | 6 | 8–10 | 25 |
| Objetos | 10–15 | 20–25 | Hasta 80 |
| Plantillas de sala | 10 | Ampliables | Hasta 40 |
| Salas por bloque | 5–8 | 5–8 inicialmente | Ajustables |
| NPC especiales | Opcional | 1 | Más según necesidad |
| Generación procedural | Sí | Sí | Más variedad |
| Finales | 1 sencillo | 1 principal | 3 |
| Progresión persistente | Básica u opcional | Básica | Completa |
| Duración orientativa | 10–15 min | 20–30 min | 25–40 min |

El MVP reducido es una recomendación para facilitar la entrega universitaria, no un reemplazo de los cinco jefes que el autor quiere incluir. Si el tiempo lo permite, conservar las cinco materias y El Soviético como objetivo principal.

## 15. Plan de desarrollo sugerido

Trabajar en entregas incrementales y comprobar cada etapa en Godot antes de avanzar. No comenzar por los sprites definitivos ni por implementar todos los jefes.

| Fase | Trabajo | Criterio de aceptación |
|---|---|---|
| 1. Prototipo | Movimiento, disparos, colisiones, cámara, estabilidad, enemigo básico y puertas con gráficos provisionales. | Una habitación jugable permite combatir, recibir daño, derrotar enemigos y reiniciar. |
| 2. Generación procedural | Grafo, plantillas de habitaciones, puertas, transiciones y minimapa. | Se generan mapas conectados, reproducibles por semilla, sin habitaciones obligatorias inaccesibles. |
| 3. Combate | Enemigos reutilizables, patrones de ataque, estadísticas, daño y recompensas. | Limpiar una sala abre sus puertas y permite obtener recompensas. |
| 4. Primer jefe | Bloque de Matemáticas y El Retoño de Zeus, con fases de combate. | Es posible completar un bloque desde la sala inicial hasta la aprobación de la materia. |
| 5. Sistemas roguelite | Objetos, sinergias, reinicio, historial y persistencia básica. | Los objetos modifican la partida; al perder se reinicia el intento sin borrar los desbloqueos persistentes. |
| 6. Contenido | Demás materias y jefes, El Soviético y El de Rojo. | Una partida completa permite aprobar todas las materias y alcanzar al jefe final. |
| 7. Historia | Diálogos, documentos, acontecimientos, secretos y final principal. | La narrativa funciona con cualquier orden de materias. |
| 8. Pulido y entrega | Sprites, animaciones, música, interfaz, pruebas, optimización y exportación. | Ejecutable de Windows probado fuera del editor. Exportación web opcional. |

El primer hito es un prototipo funcional; el segundo, una partida corta con Matemáticas; el objetivo final sigue siendo las cinco materias y El Soviético. Los finales alternativos y contenido adicional pueden postergarse si el plazo académico lo exige.

### Sugerencias de arquitectura generales

- Generador de mapa separado de las plantillas y de la lógica de combate.
- Definiciones de materias, enemigos y objetos basadas en datos cuando resulte práctico.
- Sistema de estados para partida, habitación y fases de los jefes.
- Gestor de estadísticas y efectos acumulables, evitando duplicar lógica entre objetos.
- Separar el estado temporal del intento de los datos persistentes del perfil.
- Mantener configuración de balance editable y pruebas reproducibles mediante semillas.

## 16. Decisiones pendientes

- Asignaciones definitivas de teclado y mando; confirmar el alcance de la exportación web.
- Nombre y apariencia definitiva del protagonista, arma inicial y controles.
- Nombre final de El Soviético frente a El Mariscal.
- Número exacto de salas, regla para abrir el aula de parciales y duración de cada bloque.
- Valores de estabilidad, daño, cadencia, precios, tasas de aparición y dificultad.
- Fórmula de notas, economía y alcance de los desbloqueos permanentes.
- Detalles de implementación del guardado, audio, recursos artísticos y escalado de pantalla. La resolución interna propuesta ya es 640 × 360.
- Alcance real según el plazo y los recursos del proyecto.

## 17. Consideraciones sobre las referencias universitarias

El Retoño de Zeus es un nombre elegido expresamente por el autor a partir de un guiño universitario. El Arquitecto alude a la IA y la dirección académica; El Guardián del Registro incorpora el fútbol; El Experimentalista utiliza el arquetipo del científico loco; El Soviético utiliza un guiño invernal y El de Rojo alude a un estudiante popular y carismático. No es necesario incluir los nombres reales ni correos de las personas que inspiraron estos personajes en los archivos del juego o en el material público. Las referencias deben ser afectuosas o temáticas, no ataques personales. Si un personaje resulta claramente identificable, especialmente en una publicación pública, conviene obtener consentimiento o modificar más su diseño.

## 18. Entorno de desarrollo y decisiones técnicas

### 18.1. Motor elegido

**Godot Engine 4.7.2 Standard (sin .NET), GDScript y renderizador Compatibility.** La versión 4.7.2 es una versión estable oficial, publicada el 18 de agosto de 2026. Mantener la misma versión del editor y de las plantillas de exportación durante el desarrollo, salvo que exista una razón para actualizar.

Godot es gratuito, de código abierto y cuenta con herramientas 2D nativas, escenas reutilizables, editor de scripts, colisiones, animaciones, partículas e iluminación. GDScript tiene una sintaxis familiar para alguien que conoce Python. No es necesario instalar un SDK de .NET, Unity ni Unreal Engine. Pygame es una alternativa ligera, pero exigiría construir más sistemas manualmente.

Descarga oficial: https://godotengine.org/download/archive/4.7.2-stable/

### 18.2. Configuración inicial

| Parámetro | Valor elegido o recomendado |
|---|---|
| Motor | Godot 4.7.2 Standard |
| Lenguaje | GDScript |
| Renderizador | Compatibility (OpenGL) |
| Perspectiva | Top-down 2D |
| Resolución interna | 640 × 360 px |
| Ventana inicial | 1280 × 720 px (escalado 2×) |
| Rendimiento objetivo | 60 FPS |
| Estética | Pixel art |
| Baldosas (tiles) | 32 × 32 px, propuesta ajustable |
| Texturas pixel art | Filtrado nearest, evitar suavizado innecesario |
| Entrada | Teclado y mando mediante Input Map |
| Plataforma inicial | Windows |
| Plataforma secundaria | Navegador web, opcional |
| Dependencias | Preferir funcionalidades integradas de Godot |

Usar la resolución interna como base visual, configurar el escalado del viewport y mantener proporción 16:9 sin deformar la imagen. Probar el escalado entero para conservar los píxeles nítidos. La cuadrícula de 32 px es una referencia; ajustar las dimensiones útiles de las salas y sus márgenes sin exigir que todo el viewport sea divisible por ese tamaño.

### 18.3. Equipo y presupuesto de almacenamiento

El proyecto debe poder desarrollarse en equipos modestos y con poco espacio disponible. Equipos de referencia comunicados anteriormente: portátil Intel Core i5 de sexta generación, 8 GB RAM y NVIDIA GeForce 940MX; sobremesa con 16 GB RAM y un Intel Core i7 antiguo, con GPU sin confirmar. No asumir que el sobremesa cumple los requisitos gráficos sin verificar su GPU y controladores.

Compatibility es la primera opción por su menor exigencia gráfica y compatibilidad con exportaciones web. La documentación de Godot indica aproximadamente 200 MB de almacenamiento mínimo para el editor, un proyecto sencillo y caché, 4 GB de RAM mínimos para el editor nativo y compatibilidad con OpenGL 3.3 en escritorio. Las plantillas de exportación se descargan aparte y ocupan aproximadamente 1,3 GB instaladas.

| Componente | Estimación orientativa |
|---|---:|
| Editor y base de proyecto sencillo (referencia oficial) | 200 MB |
| Plantillas de exportación (referencia oficial, opcionales al inicio) | 1,3 GB |
| Código y escenas del juego | 30 MB |
| Sprites y texturas | 100 MB |
| Música y efectos de sonido | 150 MB |
| Margen para caché y temporales adicionales | 200 MB |

Presupuesto aproximado de desarrollo: 1–3 GB, sin herramientas externas, copias de seguridad ni espacio temporal durante descargas. El prototipo puede ser mucho menor y no requiere las plantillas de exportación. Juego final estimado: 80–300 MB, sujeto al contenido real y la configuración de exportación. Estas cifras no son garantías ni límites obligatorios; medir el tamaño y rendimiento reales.

Fuentes oficiales:
- https://docs.godotengine.org/en/stable/about/system_requirements.html
- https://godotengine.org/article/maintenance-release-godot-4-7-2/

### 18.4. Herramientas complementarias

- **Godot:** edición de escenas, scripts, recursos y ejecución del juego. https://godotengine.org/
- **LibreSprite:** editor ligero de pixel art, sprites y animaciones. https://libresprite.github.io/
- **Visual Studio Code:** opcional para edición externa; el editor de Godot basta para comenzar. https://code.visualstudio.com/
- **Git y GitHub:** control de versiones y respaldo del código; se recomienda un repositorio privado inicialmente. https://github.com/
- **Audacity:** opcional para edición de efectos de sonido y música. https://www.audacityteam.org/

No instalar todas las herramientas de inmediato. Comenzar con Godot y recursos provisionales; añadir las demás cuando sean necesarias.

## 19. Arquitectura propuesta en Godot

### 19.1. Principios

- Arquitectura modular orientada a objetos, priorizando composición, escenas, señales y recursos reutilizables.
- Evitar Singleton y Autoload cuando no sean indispensables. Un nodo raíz de partida puede poseer el estado del intento y proporcionar referencias explícitas a sus componentes. Si Claude propone un Autoload, deberá explicar su necesidad y por qué una dependencia explícita no basta.
- Evitar dependencias circulares y referencias frágiles a rutas de nodos de otras escenas.
- Usar señales para comunicar eventos como daño, muerte, sala completada, materia aprobada y fin de partida.
- No crear abstracciones innecesarias antes de tener un prototipo funcional.
- Mantener la lógica de juego independiente de la representación visual en la medida práctica.

### 19.2. Estructura de carpetas orientativa

```text
SemestreInfinito/
├── project.godot
├── assets/
│   ├── sprites/
│   ├── tilesets/
│   ├── animations/
│   ├── music/
│   ├── sounds/
│   └── fonts/
├── scenes/
│   ├── main/
│   ├── player/
│   ├── enemies/
│   ├── bosses/
│   │   ├── retono_de_zeus/
│   │   ├── arquitecto/
│   │   ├── guardian_registro/
│   │   ├── experimentalista/
│   │   ├── nodo_maestro/
│   │   └── sovietico/
│   ├── rooms/
│   ├── items/
│   ├── npcs/
│   └── ui/
├── scripts/
│   ├── core/
│   ├── combat/
│   ├── procedural/
│   ├── progression/
│   └── save/
├── resources/
├── tests/
├── docs/
│   └── Semestre_Infinito_GDD.md
└── .gitignore
```

Crear carpetas y archivos cuando se necesiten. Mantener nombres de archivos en snake_case sin acentos. Las escenas `.tscn`, scripts `.gd`, recursos `.tres` y archivos fuente deben conservarse en Git; excluir `.godot/`, exportaciones generadas y temporales. No excluir indiscriminadamente archivos de configuración ni identificadores `.uid` necesarios para referencias del proyecto.

### 19.3. Sistemas y responsabilidades

| Sistema | Implementación inicial sugerida |
|---|---|
| Raíz de partida | Nodo controlador que gestiona el ciclo del intento, materias y transiciones. |
| Jugador | `CharacterBody2D`, movimiento, entrada, ataque y componentes de estabilidad/estadísticas. |
| Proyectiles | Escenas reutilizables con `Area2D`, dirección, velocidad, daño y duración. |
| Enemigos | Escenas de entidades con detección, patrones, estados y componentes de combate. |
| Jefes | Escenas propias con fases y temporizadores; reutilizar componentes de daño y proyectiles. |
| Habitaciones | `Node2D`, `TileMapLayer`, paredes, puertas, puntos de aparición y estado de combate. |
| Generador | Clase que produce un grafo de salas usando `RandomNumberGenerator` y una semilla. |
| Datos | Recursos personalizados para materias, objetos, enemigos y plantillas. |
| Inventario | Colección de objetos y modificadores de estadísticas, separada del HUD. |
| Interfaz | Nodos `Control` y `CanvasLayer`, actualizados mediante señales. |
| Persistencia | Guardado local mediante `FileAccess` en `user://`, con versión de formato y valores por defecto. |
| Audio | Reproductores de Godot y buses separados para música y efectos. |

Son propuestas técnicas, no clases ya implementadas. Evitar generar todos estos sistemas a la vez.

### 19.4. Generación procedural: estrategia inicial

1. Inicializar un generador aleatorio con la semilla del intento y mezclar las materias.
2. Para cada bloque, construir un grafo conectado de coordenadas enteras. Crear una ruta principal y agregar ramas opcionales hasta alcanzar la cantidad objetivo de salas.
3. Asignar una habitación inicial y una de jefe en un extremo distante. Reservar las salas especiales y elegir plantillas compatibles con la orientación de las puertas.
4. Validar conectividad con BFS o DFS, correspondencia de puertas, cantidad de habitaciones y existencia de una ruta inicio-jefe. Si una generación no es válida, regenerar con un límite de intentos y una alternativa segura.
5. Instanciar únicamente las escenas necesarias. Guardar en memoria ligera los estados de las habitaciones visitadas para que regresar no regenere enemigos ni recompensas ya consumidas.
6. Al limpiar una habitación, desbloquear sus puertas. Al derrotar al jefe, marcar la materia como aprobada y habilitar la transición al siguiente bloque.
7. Tras la quinta materia, cargar el auditorio de la evaluación definitiva.

El mapa se genera combinando plantillas, no almacenando miles de mapas distintos. Esto ahorra recursos y facilita pruebas. La variedad dependerá del número de plantillas, enemigos y reglas; no prometer distribuciones matemáticamente únicas en todas las partidas.

### 19.5. Optimización y pruebas

- Usar círculos, rectángulos y sprites provisionales durante el prototipo; sustituirlos sin cambiar sus componentes funcionales.
- Procesar enemigos y proyectiles de la habitación activa; descargar o desactivar escenas lejanas conservando su estado lógico.
- Eliminar proyectiles al impactar, expirar o salir del escenario; limitar partículas y efectos innecesarios. Adoptar object pooling solo si las mediciones justifican su complejidad.
- Utilizar audio comprimido apropiado (por ejemplo, Ogg Vorbis para música) y texturas de resolución acorde con pixel art.
- Evitar plugins pesados, paquetes de recursos innecesarios y duplicados. Mantener copias de seguridad sin versionar la caché.
- Probar semillas reproducibles, rutas alcanzables, puertas bidireccionales, colisiones, transiciones, reinicios, acumulación de efectos y persistencia.
- Medir FPS, memoria, cantidad de nodos y tamaño de exportación con el profiler de Godot y pruebas reales. El objetivo de 60 FPS es una meta, no una medición ya obtenida.
- Exportar primero a Windows con plantillas de la misma versión que el editor; probar la versión web por separado y no dar por sentada su equivalencia de rendimiento o persistencia.

## 20. Instrucciones de contexto para continuar con Claude

El GDD constituye la fuente principal del diseño. Conservar la premisa del bucle universitario, las cinco materias, los nombres elegidos, los patrones temáticos de los jefes, la generación procedural y El de Rojo como NPC secreto. Las decisiones técnicas de la versión 2.0 reemplazan cualquier mención anterior de motor o lenguaje pendiente.

### Prompt de inicio (puede enviarse junto a este archivo)

> Quiero desarrollar Semestre Infinito como proyecto universitario utilizando Godot Engine 4.7.2 Standard y GDScript. Usa este GDD como fuente principal del diseño y de las decisiones técnicas. Trabajaremos con un juego completamente 2D cenital, renderizador Compatibility, pixel art, resolución interna 640 × 360, objetivo de 60 FPS, teclado y mando, y Windows como plataforma inicial. La exportación web es secundaria.
>
> Mi equipo tiene espacio de almacenamiento limitado, así que evita dependencias innecesarias, prioriza recursos ligeros y una arquitectura modular basada en composición, señales y escenas reutilizables. Evita el patrón Singleton cuando no sea indispensable. Usa generación procedural mediante habitaciones reutilizables y semillas reproducibles.
>
> Antes de programar, analiza la viabilidad, identifica decisiones pendientes y plantea la estructura inicial de archivos y sus responsabilidades. Después, comienza por un prototipo pequeño con movimiento, disparos, colisiones, estabilidad, un enemigo y una habitación. Incorpora el mapa procedural como siguiente hito. No implementes todos los jefes de inmediato; primero construye una base que permita incorporarlos sin reestructurar todo el código.
>
> Utiliza gráficos provisionales durante las primeras etapas. Entrega código compatible con Godot 4.7.2, indicando la ruta de cada archivo, cómo configurar los nodos, señales e Input Map desde el editor y cómo probar cada incremento. No asumas que ya existe un proyecto o que se han ejecutado pruebas si no se han realizado. Distingue decisiones adoptadas, sugerencias y cambios que requieren mi aprobación. Conserva la identidad narrativa del juego y no copies recursos de The Binding of Isaac.

### Primera entrega esperada de Claude

Una explicación breve de la arquitectura inicial, configuración del proyecto y un plan concreto para implementar y probar la primera habitación. Después, código y pasos de montaje por etapas, sin producir todo el videojuego en una sola entrega. Si se modifica este GDD, conservar el historial de decisiones y no eliminar personajes o mecánicas sin una razón explícita.
