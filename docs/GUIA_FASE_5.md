# Semestre Infinito: guía de la Fase 5 (sistemas roguelite)

**Criterio de aceptación (GDD, sección 15):** los objetos modifican la partida, y al perder se reinicia el intento sin borrar los desbloqueos persistentes.
**Trabajo de la fase:** objetos, sinergias, reinicio, historial y persistencia básica.
**También incluye lo que pediste tras la Fase 4:**
- fase 2 del jefe justa;
- pantalla de inicio de estilo dibujado;
- presentación «Protagonista VS Jefe»;
- personalización del protagonista.

**Motor:** el mismo (Godot 4.7.2 Standard).

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores | ✅ Verificado (Linux, headless, en una copia limpia sin `.godot`) |
| `tests/test_fase5.gd`: **79/79** | ✅ Verificado |
| Regresión: Fase 1 27/27, Fase 2 27/27, Fase 3 36/36, Fase 4 41/41 | ✅ Verificado (ver «Cambios en pruebas anteriores») |
| Capturas: inicio, personalizar, historial, Biblioteca, Cafetería, pausa, VS y jefe en fase 2 | ✅ En `docs/capturas/fase5/` |
| **Que la fase 2 del jefe ahora se sienta justa** | ❓ **Solo lo puedes juzgar tú.** La prueba confirma que siempre hay salida a tiempo; que se sienta bien es otra cosa |
| **Que los precios y objetos estén balanceados** | ❓ Nadie lo ha jugado todavía. Los números son un primer intento |
| Que el guardado funcione en Windows | ❓ **Debes probarlo tú.** Usa la ruta estándar de Godot, pero aquí solo lo probé en Linux |

### Cambios en pruebas anteriores (y por qué)
No oculté fallos: estas pruebas cambiaron porque cambió el diseño, o porque la prueba estaba mal.

- **Fase 1:** la comprobación «un proyectil quita 1 de vida» fallaba al azar alrededor del 5 % de las veces por el crítico (que hace 2). Era un error de la prueba, no del juego. Ahora la prueba desactiva el crítico.
- **Fase 2:** la partida ahora tiene 8 plantillas, no 6 (se añadieron Biblioteca y Cafetería).
- **Fase 4:**
  - La presentación del jefe es ahora la pantalla VS.
  - La tormenta tarda más en verse porque se pausa durante los patrones de rayos (esa es justamente la corrección).

---

## 1. Lo que pediste tras la Fase 4

### La fase 2 del jefe ya no tiene daño inevitable
**El problema que viste era real.** La tormenta seguía cayendo mientras avisaban la estrella o los rayos en línea, así que a veces no había ningún sitio seguro.

**Regla nueva:**
- Mientras un patrón de rayos en línea avisa o cae (plano cartesiano, triángulo o estrella), **la tormenta se pausa**, más medio segundo de margen.
- Si un rayo de tormenta acaba de caer, el patrón **espera a que termine** antes de empezar a avisar.

**Sigue siendo difícil:** fuera de esos patrones la tormenta cae como antes, y los ataques van igual de rápido.

**Cómo lo verifiqué.** La prueba simula **1 minuto entero de fase 2** moviendo al jugador por toda la sala, incluidas esquinas y bordes. En cada patrón comprueba con geometría si existe un punto de suelo:
- al que llegues en línea recta antes de que caiga el rayo, con un 20 % de margen;
- que no toque ningún rayo;
- al que no te bloqueen las raíces.

**Resultado:**
- 0 fotogramas con tormenta y rayos a la vez;
- 20 patrones, todos con salida;
- 36 rayos de tormenta en ese minuto (sigue apretando).

### Pantalla de inicio (estilo dibujado a mano)
- Papel blanco y trazos negros que «hierven», es decir, se redibujan levemente cada 0,12 s, como una animación a lápiz.
- Logo propio «SEMESTRE ∞ INFINITO».
- El estudiante sentado en su pupitre, con la camiseta del color que elijas.
- Menú en un recuadro negro con un **lápiz** como cursor.

**Es solo inspiración de estilo.** Logo, figura, textos y composición son propios.

Opciones del menú:
- **MATRICULAR:** empieza una partida.
- **PERSONALIZAR:** elige color, nombre y accesorio.
- **HISTORIAL:** intentos, créditos académicos, últimos intentos y objetos desbloqueados.
- **SALIR**

Se maneja con las flechas o WASD y Enter. En el menú principal también funciona el ratón.

### Presentación «Protagonista VS Jefe»
- Fondo negro.
- Arriba, «PARCIAL DE MATEMÁTICAS».
- Tu nombre y el del jefe en **letras beige dibujadas a mano**, con un «VS» grande en el centro.
- Cada personaje, ampliado, sobre un **óvalo marrón**, como un foco en el suelo.
- Los personajes entran deslizándose desde los lados.

Muestra **tu personaje con tu color y accesorio**. Dura lo mismo que la aparición del jefe (2,5 s), y mientras tanto no te puedes mover, así que nadie te golpea durante la presentación.

**Error que encontró la prueba y corregí:** la transición de puerta volvía a activar tu movimiento durante la presentación.

### Personalización
| Opción | Valores |
|---|---|
| Color | Celeste, **Rosado**, Menta, Amarillo, Naranja, Lila, Rojo, Gris |
| Nombre | Hasta 12 letras. Se ve en el HUD y en la pantalla VS |
| Accesorio | Ninguno, Gorra, Lentes, Audífonos |

- Se guarda en el perfil y se aplica al sprite del juego, a la vista previa, al dibujo de la portada y a la pantalla VS.
- El arte sigue siendo provisional. Cuando haya sprites definitivos, solo cambia cómo se pinta: la personalización guardada seguirá sirviendo.

---

## 2. Objetos (los 14 del GDD, con efectos reales)

| Objeto | Efecto | Precio | Se desbloquea con |
|---|---|---|---|
| Café recalentado | +0,75 disparos/s y +10 de velocidad | 6 | desde el inicio |
| Lapicero prestado | +1 de daño | 7 | desde el inicio |
| Calculadora científica | +15 % de crítico | 6 | desde el inicio |
| Portátil de alto rendimiento | +1 disparo/s | 8 | desde el inicio |
| Apuntes del compañero | +80 de alcance y disparos más rápidos | 5 | desde el inicio |
| Código de Stack Overflow | +1 de daño, pero los disparos se desvían | 6 | desde el inicio |
| Beca universitaria | +1 crédito extra en cada recogida | 6 | 2 créditos académicos |
| Plazo extendido | Enemigos al 80 % de velocidad | 7 | 2 |
| Memoria USB infectada | 30 % de envenenar: 1 de daño/s durante 3 s (los disparos se ven verdes) | 7 | 3 |
| Trabajo en grupo | Un compañero te sigue y dispara al enemigo más cercano | 9 | 3 |
| Excusa médica | Absorbe 1 golpe por sala (anillo blanco a tu alrededor) | 8 | 4 |
| Trasnocho | +2 de daño, −2 de estabilidad máxima | 7 | 5 |
| Fotocopia del parcial | +1 proyectil por disparo | 9 | 6 |
| Curva de notas | +2 de daño con 2 o menos de estabilidad | 6 | 8 |

**Reglas de acumulación:**
- Hay límites para que nada se rompa: crítico máximo 100 %, cadencia máxima 10/s, 5 proyectiles y 3 compañeros.
- Todos los efectos pasan por `PlayerStats.add_modifier`: ningún objeto toca variables del jugador directamente (GDD, sección 19).

### Sinergias
| Sinergia | Objetos | Efecto extra |
|---|---|---|
| Noche de entrega | Café recalentado + Trasnocho | +1 disparo/s y +15 de velocidad |
| Copiar y pegar | Fotocopia del parcial + Código de Stack Overflow | +1 proyectil |
| Grupo de estudio | Trabajo en grupo + Apuntes del compañero | Un segundo compañero |
| Cálculo avanzado | Raíz del conocimiento + Calculadora científica | Los críticos hacen ×3 |

Al activarse, una sinergia muestra un mensaje y la cámara tiembla un poco. **Honestidad:** las tres sinergias de ejemplo del GDD usan objetos de jefes que aún no existen (Partícula inestable, Núcleo neuronal, Clave primaria). Llegarán con esas materias.

## 3. Salas nuevas
Cada bloque tiene ahora **1 Biblioteca y 1 Cafetería**. Siempre son extremos del mapa (una sola puerta), nunca cuelgan del jefe y no tienen enemigos.

- **Biblioteca** (marcada en azul en el horario): un objeto **gratis** en el centro.
- **Cafetería** (marcada en naranja): 2 objetos con precio y un café que cura 2 por 3 créditos.
  - Tócalo para comprar. Si no te alcanza, te avisa cuánto cuesta y cuánto tienes.
  - Lo comprado no reaparece al volver.

**Sobre los objetos ofrecidos:**
- Nunca se ofrece un objeto que ya tienes ni uno repetido en el mismo intento.
- Solo salen objetos **desbloqueados**.
- Todo depende de la semilla.

## 4. Perfil persistente: lo que se conserva al perder

| Se pierde al reprobar (GDD 11) | Se conserva (perfil) |
|---|---|
| Morral, mejoras y sinergias | **Créditos académicos** |
| Créditos gastables | **Objetos desbloqueados** |
| Mapa y progreso del bloque | **Historial académico** (últimos 12 intentos) |
| | Totales (intentos, salas, mejor intento) y personalización |

**Créditos académicos:** 1 por cada 3 salas completadas, más 3 por materia aprobada. La pantalla final muestra cuántos ganaste y si desbloqueaste algo.

**Abandonar desde la pausa** cuenta como intento abandonado. Así no se puede salir al menú para esquivar una derrota.

**Dónde se guarda en Windows:** `%APPDATA%\Godot\app_userdata\Semestre Infinito\perfil.json`.
- Para empezar de cero, borra ese archivo.
- Si el archivo se daña, el juego no se rompe: empieza un perfil nuevo y guarda el dañado como `perfil.json.bak`.

## 5. Pausa
**Esc** (o **P**, o el botón Back del mando) abre la pausa, con:
- el **morral** (cada objeto con su descripción);
- las **sinergias activas**;
- las **estadísticas actuales** (daño, cadencia, alcance, velocidad, crítico, proyectiles y créditos).

Para salir: **Continuar**, o **Abandonar y volver al menú**. En la pantalla final, Esc también vuelve al menú.

---

### Lista para comprobar la Fase 5 en tu PC
1. Descomprime `SemestreInfinito_fase5.zip` **en una carpeta nueva** (no encima de la Fase 4) e impórtalo en Godot.
2. Pulsa **F5**. Ahora arranca en la **pantalla de inicio**, no directamente en la partida.
3. **PERSONALIZAR:**
   - Pon el color en **Rosado** y elige un accesorio.
   - Pulsa Enter en NOMBRE, escribe tu nombre y pulsa Enter otra vez.
   - Vuelve con LISTO.
4. **MATRICULAR:** tu personaje debe salir rosado y tu nombre debe verse arriba a la izquierda en el HUD.
5. Busca la **Biblioteca** (azul en el horario) y toma el objeto. Pulsa **Esc** y comprueba que aparece en el morral.
6. Junta créditos y compra algo en la **Cafetería** (naranja). Sin créditos debe avisarte.
7. Llega al jefe:
   - Debe salir la pantalla **«TU NOMBRE VS EL RETOÑO DE ZEUS»**.
   - En la fase 2, comprueba que **mientras avisa la estrella o los rayos no cae la tormenta**.
8. Pierde a propósito:
   - La pantalla final debe mostrar «Créditos académicos: +N».
   - Pulsa **Esc**, entra en **HISTORIAL** y comprueba que el intento aparece.
9. Cierra el juego, vuelve a abrirlo y entra en HISTORIAL: **los datos deben seguir ahí** (persistencia).

## 6. Pruebas automáticas
```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase5.gd
```

**Qué cubre la prueba de la Fase 5:**
- la justicia de la fase 2 del jefe;
- los 14 objetos, uno por uno, incluidos veneno, compañero y escudo;
- las 4 sinergias;
- el generador con 200 semillas;
- Biblioteca y Cafetería en una partida real;
- el perfil: guardado, recarga, desbloqueos y archivo dañado;
- el reinicio, que pierde el morral y conserva los créditos académicos;
- la pausa;
- la portada, la personalización y la pantalla VS.

Las pruebas usan otro archivo de perfil (`perfil_prueba_fase5.json`) y lo borran al terminar: **no tocan tu perfil real**.

## 7. Cómo está construido
```
scenes/main/main.tscn      App: posee el perfil y alterna entre portada y partida (sigue sin Autoload)
scenes/main/game.tscn      Partida (también funciona sola, con un perfil en memoria)
scripts/progression/profile_store.gd   Perfil JSON en user:// con versión y valores por defecto
scripts/items/item_data.gd             Objeto = datos (add_stats / mult_stats, precio, desbloqueo)
scripts/items/synergy_data.gd          Sinergia = datos (objetos requeridos + efecto)
scripts/player/player_look.gd          Colores, accesorios y cómo se aplican al sprite
scripts/player/companion.gd            Compañero de «Trabajo en grupo»
scripts/ui/title_screen.gd             Portada, Personalizar e Historial (dibujados por código)
scripts/ui/vs_screen.gd                Presentación VS
scripts/ui/pause_menu.gd               Pausa con morral y estadísticas
scripts/ui/sketch_draw.gd              Utilidades de trazo «a mano»
resources/items/*.tres                 Los 14 objetos (+ Raíz del conocimiento)
resources/synergies/*.tres             Las 4 sinergias
resources/room_templates/biblioteca.tres, cafeteria.tres
```
**Para añadir un objeto nuevo** no hace falta programar si su efecto es una estadística:
1. Duplica un `.tres` en `resources/items/`.
2. Cambia `add_stats`, `mult_stats`, `price` y `unlock_credits` en el Inspector.
3. Añádelo al `item_pool` del nodo Game en `game.tscn`.

## 8. Limitaciones honestas de esta Fase 5
- **El «trazo a mano» es una simulación.** Usa la fuente por defecto de Godot con letras temblorosas y líneas irregulares. Una fuente dibujada de verdad, y arte de portada hecho a mano, quedan para la fase de pulido artístico.
- **El nombre solo se escribe con teclado.** Con mando se pueden cambiar el color y el accesorio, pero no el nombre.
- **El balance no está probado por personas:**
  - precios, umbrales de desbloqueo y la fuerza de cada objeto;
  - algunas combinaciones pueden ser demasiado fuertes, como Fotocopia + Stack Overflow + Portátil.
- **No hay sonido** (como en las fases anteriores).
- **El historial no muestra notas numéricas.** El GDD deja la fórmula sin definir; uso aprobado, reprobado o abandonado.
- **Mapa:** las salas especiales hacen el mapa un poco más grande (7–10 salas en vez de 5–8).

## 9. Siguiente paso
**No empiezo la Fase 6 hasta que confirmes que esta funciona.** Pruébala con la «Lista para comprobar la Fase 5 en tu PC» y dime:
- si la fase 2 del jefe ya se siente justa;
- qué objetos te parecen demasiado fuertes o débiles;
- si te gusta cómo se ven la portada y la pantalla VS.
