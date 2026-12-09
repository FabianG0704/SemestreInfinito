# Semestre Infinito: guía de la Fase 8, parte A (arreglos e interfaz)

**Criterio de aceptación de la Fase 8 (GDD, sección 15):** sprites, animaciones, música, interfaz, pruebas, optimización y **ejecutable de Windows probado fuera del editor**.
**Reparto:**
- **8A (esta):** tus arreglos de la 7B y la **interfaz**.
- **8B:** el estilo visual (pixel art tipo Yume Nikki, salones inspirados en Detention, personajes, El Mariscal) y animaciones.
- **8C:** música, sonido y el ejecutable de Windows.

**Motor:** el mismo (Godot 4.7.2 Standard).

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores de script | ✅ Verificado (Linux, headless, copia limpia sin `.godot`) |
| `tests/test_fase8a.gd`: **36/36** | ✅ Verificado |
| Regresión de las fases 1 a 7B | ✅ Verificado (números en el mensaje de entrega) |
| Capturas de todo lo nuevo | ✅ En `docs/capturas/fase8a/` |
| **Que el HUD y las cajas te gusten** | ❓ **Lo juzgas tú** |
| Que funcione en tu PC | ❓ **Debes probarlo tú** |

### Honestidad
- **Las grietas parecían lianas por un fallo mío de la 7B, no por la hitbox.** Se dibujaban 20 píxeles **dentro de la sala**, flotando sobre el suelo. Ahora están exactamente sobre las 2 baldosas de pared donde iría una puerta.
- **Las «cartas» de Redes son el Paquete perdido** (dibujado como un sobre). El fallo:
  - elegía un destino y se lanzaba en línea recta **sin mirar si había un pupitre en medio**;
  - chocaba, y en el siguiente intento elegía casi lo mismo.
  - **Medido en la misma sala llena de pupitres:** antes, **34 de 35** saltos acababan chocando; ahora, **1 de 22**.
  - Ahora solo salta si el camino está libre para su cuerpo.
- **Encontré un fallo en mi propia caja de diálogo** mientras la probaba: había que pulsar dos veces para completar la frase. Ya está arreglado.
- **Lo visual de los objetos** (rombos de colores en las casillas) sigue siendo provisional; los dibujos de verdad llegan en la 8B.

---

## 1. Grietas alineadas con la pared
- La pared agrietada ocupa justo **el tramo de pared de una puerta** (2 baldosas).
- Las grietas van de borde a borde de esas baldosas, y caen escombros al pie de la pared con cada disparo.
- Sigue rompiéndose con 3 disparos.

## 2. Paquete perdido (las «cartas» de Redes)
- Antes de cada salto prueba hasta 12 destinos y elige uno **con el camino libre**.
- Si está rodeado, espera un momento en vez de chocar.
- Sigue apuntándote: sus destinos se eligen alrededor de ti.

## 3. Morral de 4, con descripción y eligiendo qué cambiar
- **Caben 4 objetos** (antes 6).
- **Al acercarte a un objeto** aparece una caja encima con la tecla **E** dibujada y **su descripción**.
- **Con el morral lleno**, al pulsar E se abre una caja **«¿Qué dejas en el suelo?»**:
  - eliges cuál de tus 4 objetos dejar con **arriba y abajo**;
  - al marcar uno, ves **qué pierdes** («Dejas: …»);
  - **Enter o E** confirma;
  - **«Nada (lo dejo ahí)»** o **Esc** cancela.
  - Mientras eliges, el juego está en pausa.
- El objeto que dejas **queda en el suelo**, gratis, por si te arrepientes.
- **En la Cafetería**, con el morral lleno, la caja te pregunta antes de cobrarte; si no te alcanza, ni pregunta.

## 4. HUD (inspirado en los roguelites clásicos; dibujo propio)
- **Arriba a la izquierda: corazones**, uno por punto de estabilidad (llenos o vacíos).
- **Créditos:** moneda y contador, por ejemplo «×07».
- **Morral:** 4 casillas con tus objetos.
- **A la derecha:** la materia y el bloque, por ejemplo «REDES (1/5)», y el minimapa.
- **Lo que quité de la pantalla:** intento, semilla, tu nombre, «Enemigos: N» y el título «ESTABILIDAD».
  - El **intento, la semilla y tu nombre** siguen en la **pausa**.

## 5. Teclas dibujadas
- En vez de escribir «Enter», «Esc», «(R)» o «[E]», ahora se ven **teclas de verdad** dibujadas en pixel art.
- **Dónde aparecen:**
  - las escenas de historia;
  - la pantalla final y la pausa;
  - el menú principal, PERSONALIZAR, HISTORIAL y ARCHIVO;
  - los objetos y la ventanilla.
- **De dónde salen:** son originales. Las genera `tools/make_keycaps.py`; solo hace falta ejecutarlo si quieres cambiar su diseño.

## 6. Cajas de diálogo (inspiradas en Omori; dibujo propio)
- **Cómo son:** caja negra con borde blanco abajo de la pantalla y una **etiqueta con el nombre** de quien habla. El texto aparece **letra a letra**.
- **Controles:**
  - **Enter, E o clic:** completa la frase o pasa a la siguiente;
  - **Esc:** salta todo.
- **Quién habla en ellas:**
  - **los jefes** al ser vencidos;
  - **Porti_lla** (El de Rojo);
  - **la ventanilla de cancelaciones**: ahora es una pregunta con «Firmar la cancelación» o «Mejor no»;
  - **el morral**.
- **La narración de la historia** (las escenas en negro) ahora también va en caja negra con borde blanco.

## 7. El de Rojo: Porti_lla
- Se llama **Felipe Portilla**, pero solo queda su usuario: **Porti_lla**. Lo lleva escrito encima.
- **La primera vez** que lo encuentras (en todos tus semestres) se presenta: «Me dicen Porti. Bueno, Porti_lla, con guion bajo. Mi nombre completo se borró de las listas hace varios semestres; el usuario sí quedó».
- **En la historia:**
  - la lista secreta de matriculados lo nombra («Usuario: Porti_lla»);
  - un aviso de los altavoces lo llama y se arrepiente.
- **En la historia sigue siendo «El de Rojo»**, porque así lo conocen los demás.

---

### Lista para comprobar la Fase 8A en tu PC
1. Descomprime `SemestreInfinito_fase8A.zip` **en una carpeta nueva** e impórtalo en Godot.
2. **F5:** ¿el menú muestra las teclas dibujadas arriba a la derecha?
3. **MATRICULAR:** ¿el prólogo va en caja negra con borde blanco y teclas dibujadas?
4. **HUD:** ¿corazones, créditos, 4 casillas y la materia? ¿Echas en falta algo?
5. **Objetos:** acércate a uno: ¿ves la descripción? Junta 4 y acércate a otro: ¿puedes elegir cuál dejar?
6. **Redes:** ¿los sobres (Paquete perdido) ya no se quedan pegados a los pupitres?
7. **Pared agrietada:** ¿ahora parece una pared rota?
8. **Jefes:** vence a uno: ¿habla en la caja con su nombre?
9. **Porti_lla:** si aparece, ¿se presenta?

## 8. Pruebas automáticas
```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase8a.gd
```
**Cambios en pruebas anteriores (y por qué):**
- **3, 4, 5 y 6C:** leían el HUD viejo («Créditos: N», «Materia: …», el nombre arriba y «El de Rojo:» en el aviso). Ahora comprueban el HUD nuevo, la pausa y la caja de diálogo.
- **7:** la frase de cada jefe se comprueba en la caja de diálogo.
- **7B:** el morral es de 4; se comprueba la caja «¿Qué dejas?» y la pregunta de la ventanilla.

## 9. Cómo está construido (lo nuevo)
```
scripts/ui/dialog_box.gd          Caja de diálogo: say() para hablar, ask() para preguntar con opciones
scripts/ui/key_caps.gd            Teclas dibujadas: escribe {enter}, {esc}, {e}… en los textos
assets/ui/keys/*.png              Iconos de teclas (los genera tools/make_keycaps.py)
assets/ui/hud/*.png               Corazones y moneda (los genera tools/make_hud_icons.py)
scripts/ui/hud.gd                 HUD nuevo
scripts/player/player.gd          Morral de 4, replace_item(), señal swap_requested
scripts/core/game.gd              Pregunta del morral, ventanilla, jefes y Porti_lla en la caja
scripts/enemies/enemy_lost_packet.gd   Solo salta con el camino libre
scripts/secrets/cracked_wall.gd   Grietas sobre la pared
```
**Para cambiar el tamaño del morral:** `scripts/player/player.gd`, `max_items` (está en 4).

## 10. Siguiente paso
**No empiezo la 8B (el estilo visual) hasta que confirmes que esta funciona.** Cuéntame si el HUD te sirve así o si quieres moverle algo.
