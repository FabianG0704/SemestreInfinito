# Semestre Infinito: correcciones de la Fase 8C

Es la 8C con lo que pediste al probarla. Te la entrego aparte, antes de la 8D, para que la pruebes mientras hago la 8D.

**Motor:** el mismo (Godot 4.7.2 Standard).

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores de script | ✅ Verificado (Linux, headless, copia limpia sin `.godot`) |
| `tests/test_fase8c.gd` con una sección nueva de correcciones | ✅ Verificado (números en el mensaje de entrega) |
| Regresión de las fases 1 a 8B | ✅ Verificado (números en el mensaje de entrega) |
| Capturas de las correcciones | ✅ En `docs/capturas/fase8c_correcciones/` |
| **Que te guste la nueva estudiante original** | ❓ **Lo juzgas tú** |
| Que funcione en tu PC | ❓ **Debes probarlo tú** |

### Honestidad
- **Tamaños:** no redibujé a mano los sprites del equipo. Un script los escala para que todos midan lo mismo (unos 40 px) con los pies a la misma altura.
  - Algunos crecen hasta un 25 % (Nicolas y JSON de lado). En pixel art, escalar a un tamaño que no es el doble repite algunas filas de píxeles: **si miras de cerca, Nicolas se ve un poco menos limpio que antes.**
  - Si alguien del equipo puede redibujarlos al tamaño correcto, el script los respeta: las hojas que ya miden 40 px no se tocan.
- **JSON:** en su hoja original, el ataque hacia la izquierda estaba **dibujado hacia la derecha** (por eso se volteaba). No era el código. Ahora el ataque izquierdo es el derecho en espejo, y en esos cuadros la laptop cambia de mano.
- **Python:** en su hoja original, los cuadros 2 y 4 de caminar hacia abajo y en diagonal eran **de otro ángulo**. Los reemplacé por los cuadros buenos con un paso (una pierna apoyada y el cuerpo sube 1 píxel).
  - Ya no salta de un ángulo a otro.
  - Pero el paso es más sutil que el de los demás. Lo ideal es que quien la dibujó rehaga esos 2 cuadros.
- **La estudiante original** la dibujé yo por código, con el mismo tamaño, las 8 direcciones y las 3 animaciones de los demás.
  - Se parece más a ellos que la anterior, pero **no tiene el mismo nivel de detalle** que un sprite dibujado a mano.
  - Conserva sus trenzas, su suéter (cambia de color) y sus 3 accesorios.

---

## 1. Qué se corrigió

| Pediste | Qué hice |
|---|---|
| La estudiante original con un estilo más parecido a los demás | Redibujada: 40×48, 8 direcciones, reposo, caminar y lanzar. Gorra, lentes y audífonos van encima y siguen la animación. |
| Quitar el grupo entre paréntesis | PERSONALIZAR dice solo el nombre («JSON», no «JSON (Nerd)»). |
| El menú principal mostraba siempre al personaje por defecto | Ahora sale **tu personaje** (con su color y su accesorio) detrás del pupitre, respirando. Cambia en cuanto eliges otro en PERSONALIZAR. |
| Diferencia de tamaño (el nerd, el gótico chico) | Los 9 miden lo mismo en las 8 direcciones. Mira `todos_iguales_y_json_izquierda.png`. |
| El nerd se voltea a la derecha al disparar a la izquierda | Arreglado en su hoja (ver Honestidad). |
| La nerd camina raro hacia abajo y en diagonal | Arreglado en su hoja (ver Honestidad). |
| Pared secreta: con enemigos, podías salir del mapa | **El fallo:** al romperla salía una puerta **abierta** aunque hubiera enemigos. No te llevaba a ningún lado, pero tampoco te frenaba, y salías del mapa. **El arreglo:** ahora sale **cerrada** (con barrotes) y se abre cuando limpias la sala, como las demás puertas. |
| Ver en grande los íconos al elegir qué objeto reemplazar | Encima de la caja sale una franja con el objeto **NUEVO** y tus 4 objetos **al triple de tamaño**. El que eliges se marca con borde amarillo, y la última casilla («X») es «Nada». |

---

### Lista para comprobar en tu PC
1. Descomprime `SemestreInfinito_fase8C_correcciones.zip` **en una carpeta nueva** e impórtalo en Godot.
2. **Menú principal:** ¿sale tu personaje? Ve a PERSONALIZAR, cambia de personaje y vuelve: ¿cambia?
3. **PERSONALIZAR:** ¿ya no salen los paréntesis? Elige a la **Estudiante**: ¿te gusta su nuevo dibujo, con color y accesorios?
4. **Tamaño:** juega con Nicolas, JSON y Jonatan. ¿Se ven del mismo tamaño?
5. **JSON:** dispara a la izquierda. ¿Mira a la izquierda?
6. **Python:** camina hacia abajo y en diagonal. ¿Ya no se ve raro?
7. **Pared secreta:** rómpela con enemigos vivos. ¿Ves barrotes y no puedes pasar? Al limpiar la sala, ¿se abre?
8. **Morral lleno:** recoge un objeto. ¿Se ven los íconos en grande?

## 2. Pruebas automáticas
```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase8c.gd
```
**Sección nueva: «10. Correcciones tras la 8C».** Comprueba:
- que todos miden lo mismo;
- hacia dónde lanza JSON (mira dónde quedan los píxeles de la laptop);
- que Python no cambia de ángulo al caminar;
- el nombre sin paréntesis;
- los accesorios encima de la original;
- el menú principal;
- que caminando contra la pared secreta cerrada **no sales de la sala**;
- los íconos grandes.

**Pruebas anteriores que cambié (y por qué):**
- **5 y 8B:** comprobaban la estudiante vieja, por capas de 20×30, con el suéter teñido. Ahora comprueban lo mismo en la nueva: hoja de 8 direcciones, color con el shader y gorra encima.
- **8C:** las hojas ahora miden 40×48 (antes 32×48). Además, la original también cambia de color con el shader.

## 3. Cómo está construido (lo nuevo)
```
tools/students_src/<id>/            Tus hojas originales, sin tocar (Godot no las importa: .gdignore)
tools/normalize_students.py         Iguala tamaños y arregla JSON y Python → assets/sprites/students/<id>/
tools/make_estudiante.py            Dibuja la estudiante original y sus accesorios → assets/sprites/students/estudiante/
scenes/player/player.tscn           Visual/Sheet (personaje) y Visual/Sheet/Accessory (accesorio encima)
scripts/player/player_look.gd       has_accessories(), accessory_sheet_path(), character_label() sin grupo
scripts/ui/title_screen.gd          _menu_figure y _desk: tu personaje en el pupitre del menú
scripts/rooms/room.gd               open_secret_passage(): el pasadizo nace cerrado si quedan enemigos
scripts/ui/dialog_box.gd            ask(..., íconos, ícono nuevo): franja de íconos grandes
```
- **Si el equipo cambia una hoja:**
  1. Ponla en `tools/students_src/<id>/`.
  2. Ejecuta `python tools/normalize_students.py` (necesita Pillow).
- **Para cambiar el alto común:** `ALTURA` en `normalize_students.py` (está en 40).

## 4. Siguiente paso
Dijiste que podía avanzar, así que sigo con la **8D** (jefes, Altavoz, PERDISTE y salones). Si algo de estas correcciones falla en tu PC, avísame y lo arreglo junto con la 8D.
