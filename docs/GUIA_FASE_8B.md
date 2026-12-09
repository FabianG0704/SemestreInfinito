# Semestre Infinito: guía de la Fase 8, parte B (personajes, objetos y papeles)

**Reparto de la Fase 8 (actualizado con tu pedido tras la 8A):**
- **8A (lista):** arreglos de la 7B e interfaz.
- **8B (esta):** protagonista con animaciones, lápices, enemigos, Porti_lla con gorra, íconos de objetos, pausa en forma de mochila, documentos en hoja de cuaderno con letra a mano.
- **8C (siguiente):** jefes rediseñados con animación al vencerlos y retrato al hablar, mensajes del Altavoz en caja roja que tiembla con su retrato, pantalla de **PERDISTE** (oscuridad, cuerpo caído bajo un halo de luz, letra de lápiz) y salones tipo aula.
- **8D:** música, sonido y ejecutable de Windows.

**Motor:** el mismo (Godot 4.7.2 Standard).

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores de script | ✅ Verificado (Linux, headless, copia limpia sin `.godot`) |
| `tests/test_fase8b.gd`: **38/38** | ✅ Verificado |
| Regresión de las fases 1 a 8A | ✅ Verificado (números en el mensaje de entrega) |
| Capturas de todo lo nuevo | ✅ En `docs/capturas/fase8b/` |
| **Que los dibujos te gusten** | ❓ **Lo juzgas tú** |
| Que funcione en tu PC | ❓ **Debes probarlo tú** |

### Honestidad
- **Todo el pixel art lo genera código** (scripts de Python en `tools/`), dibujado píxel a píxel por mí. Es original: los juegos que me pasaste fueron solo inspiración. **No es arte de un artista profesional.** Si algo no te convence, dime cuál y lo redibujo.
- **La protagonista mide 20×30 píxeles.** Está inspirada en el estilo de Yume Nikki (trenzas, suéter, falda), pero no es Madotsuki: tiene otro peinado, cintas rojas y el suéter cambia con el color que elijas en PERSONALIZAR.
- **Las animaciones son sencillas:** 2 pasos por dirección (4 direcciones) y una pose con los brazos arriba al recoger. No hay animación de disparo ni de recibir daño; si las quieres, dímelo.
- **Los jefes todavía no cambian.** Su rediseño, la animación al vencerlos y sus retratos van en la **8C**, junto con el Altavoz y PERDISTE.
- **Las letras a mano son fuentes libres (licencia OFL):** Patrick Hand y Gochi Hand, de Google Fonts. Puedes usarlas en el juego, incluso si lo vendes; la licencia va en `assets/fonts/`. Por ahora solo uso Patrick Hand; Gochi Hand queda para PERDISTE en la 8C.
- **Encontré un fallo de dibujo en la mochila mientras la probaba:** a veces el primer ícono salía como un cuadro blanco. Ahora cada ícono va en su propio nodo y ya no pasa en las capturas. Igual fíjate si lo ves en tu PC.
- **La partícula cargada se ve blanca en la galería de capturas** porque ahí está quieta. En el juego toma el color de su carga, rojo o azul (la prueba lo comprueba).

---

## 1. La protagonista
- **Cómo es:** pelo castaño con dos trenzas y cintas rojas, ojos cerrados como líneas, mejillas sonrosadas, suéter (del color que elijas), falda oscura, medias y zapatos.
- **Animaciones:**
  - **camina** en 4 direcciones, alternando los pies;
  - **al disparar** se gira hacia donde dispara, aunque camine para otro lado;
  - **al recoger un objeto** lo levanta sobre la cabeza un momento, con su ícono.
- **Accesorios** (gorra, lentes y audífonos): dibujados también, y siguen a la animación.
- **Presentación VS:** sale de frente, con su color y sin el objeto en la mano.

## 2. Lápices
- Los disparos ahora son **lápices amarillos**, que apuntan hacia donde vuelan.
- **El crítico** es un **lápiz rojo**, más grande.

## 3. Enemigos reconocibles
Cada uno tiene un dibujo de 2 fotogramas que se alternan:

| Enemigo | Cómo se ve |
|---|---|
| Parcial sorpresa | Examen con ojos enojados: una **F** roja y un **0** de nota |
| Trabajo pendiente | Pila de trabajos con un reloj y post-its |
| Estrés | Nube de tormenta con cara enojada y un rayo |
| Bug y Bug mini | Escarabajos verdes con patas |
| Compañero fantasma | Sábana pálida con morral y ojeras |
| Dato corrupto | Base de datos (cilindro verde) con fallos de color |
| Error de compilación | Ventana de error: **gris al compilar, roja al avisar** antes de disparar |
| Fecha límite | Reloj despertador con campanas rojas |
| Nodo de red | Router con antenas y luces que parpadean |
| Paquete perdido | Sobre perdido con un sello |
| Partícula cargada | Esfera que toma el color de su carga (rojo +, azul −) |
| Robot de práctica | Robot con antena |

## 4. Porti_lla con gorra roja
- **Gorra roja**, camiseta roja con una **P** y jeans.
- Se mece suave mientras espera y **te saluda con la mano** al hablarte.

## 5. Objetos que se distinguen
- **Los 21 objetos tienen su propio ícono** (la prueba comprueba que no hay dos iguales).
- **Ejemplos:** café con vapor, calculadora, llave dorada, reloj de arena, portátil, memoria USB con virus verde, nota médica con cruz roja, fotocopia con «A+», luna con «Z» (Trasnocho).
- **Dónde se ven:** en el suelo, en el HUD (las 4 casillas), en la mano de la protagonista al recogerlos y en la mochila.

## 6. Pausa: la mochila
- La pausa es una **mochila abierta con 4 bolsillos**; cada uno muestra el **ícono y el nombre** del objeto.
- **WASD o flechas:** eliges un bolsillo y a la derecha se lee su **descripción** en una ficha.
- **Bajando** desde la segunda fila llegas a los botones **CONTINUAR** y **ABANDONAR**; **Enter** los pulsa.
- **Esc o P:** cierran la pausa, como siempre.
- **Debajo de la ficha:** las sinergias activas y tus estadísticas.

## 7. Papeles: hoja de cuaderno y letra a mano
- **Los documentos** (los que encuentras en el suelo y el formulario de cancelación) son una **hoja de cuaderno**: renglones azules, margen rojo y agujeros. El texto va **escrito a mano** y cae sobre los renglones.
- **El horario** es una **hoja cuadriculada pegada con cinta**, también escrita a mano: rojo para las materias en riesgo y verde para las aprobadas.
- **En el suelo**, el documento es una **hojita de cuaderno** dibujada (en dorado si la deja un jefe).
- **No cambian:** la narración (caja negra), el teléfono y el Altavoz. El Altavoz cambia en la 8C.

---

### Lista para comprobar la Fase 8B en tu PC
1. Descomprime `SemestreInfinito_fase8B.zip` **en una carpeta nueva** e impórtalo en Godot.
2. **PERSONALIZAR:** ¿te gusta la protagonista? Cambia color y accesorio.
3. **MATRICULAR:** ¿el horario parece una hoja cuadriculada escrita a mano?
4. **Camina y dispara:** ¿se ve la animación y salen lápices?
5. **Recoge un objeto:** ¿lo levanta sobre la cabeza?
6. **Enemigos:** ¿se entiende qué es cada uno? ¿El Parcial con la F y el 0?
7. **Pausa (Esc):** ¿la mochila te sirve? Muévete con WASD y lee las descripciones.
8. **Documentos:** toca una hoja del suelo: ¿parece una hoja de cuaderno escrita a mano?
9. **Porti_lla:** si aparece, ¿lleva la gorra y te saluda?

## 8. Pruebas automáticas
```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase8b.gd
```
**Cambios en pruebas anteriores (y por qué):**
- **5:** antes miraba el color de un polígono (`Visual/Body`). Ahora mira el **color del suéter** (sprite) y la **hoja del accesorio**, en la partida y en la presentación VS.

## 9. Cómo está construido (lo nuevo)
```
tools/pixel.py                    Utilidades para dibujar pixel art por código (Pillow)
tools/make_characters.py          Protagonista (cuerpo, suéter, accesorios), Porti_lla y lápices
tools/make_enemies.py             Los 13 enemigos (tiras de 2 fotogramas)
tools/make_items.py               Los 21 íconos de objetos (16×16)
tools/make_papers.py              Hojita de cuaderno del suelo
tools/make_backpack.py            Mochila de la pausa
assets/sprites/…                  Lo que generan esos scripts
assets/fonts/                     Patrick Hand y Gochi Hand (licencia OFL incluida)
scripts/effects/frame_anim.gd     Alterna los fotogramas de enemigos y Porti_lla
scripts/player/player.gd          Animación: _animate() y show_pickup()
scripts/player/player_look.gd     Tiñe el suéter y pone el accesorio
scripts/ui/pause_menu.gd          La mochila (bolsillos, ficha, navegación con WASD)
scripts/ui/story_overlay.gd       Hoja de cuaderno / cuadriculada y letra a mano
```
- **Para cambiar un dibujo:** edita la función en el script de `tools/` y ejecútalo, por ejemplo `python tools/make_items.py` (necesita `pip install pillow`). Godot reimporta el PNG solo.

## 10. Siguiente paso
**No empiezo la 8C (jefes, Altavoz, PERDISTE y salones) hasta que confirmes que esta funciona.** Dime qué dibujos cambiarías.
