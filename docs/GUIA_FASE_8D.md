# Semestre Infinito: guía de la Fase 8, parte D (jefes, Altavoz, PERDISTE y salones)

**Reparto de la Fase 8:**
- **8A, 8B y 8C (listas):** interfaz; personajes, objetos y papeles; los 8 estudiantes, el Quiz y el guardado (con sus correcciones).
- **8D (esta):**
  - jefes rediseñados, con animación al vencerlos y retrato al hablar;
  - el Altavoz en una caja roja que tiembla;
  - la pantalla **PERDISTE**;
  - salones con aspecto de aula;
  - tus dos últimos pedidos: **peinado editable** de la estudiante original y **barra del jefe con una marca por fase**.
- **8E (la última):** música, sonido y el ejecutable de Windows.

**Motor:** el mismo (Godot 4.7.2 Standard). Esta entrega **incluye las correcciones de la 8C**.

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores de script | ✅ Verificado (Linux, headless, copia limpia sin `.godot`) |
| `tests/test_fase8d.gd` | ✅ Verificado (números en el mensaje de entrega) |
| Regresión de las fases 1 a 8C | ✅ Verificado (números en el mensaje de entrega) |
| Capturas | ✅ En `docs/capturas/fase8d/` |
| **Que te gusten los jefes, el PERDISTE y las aulas** | ❓ **Lo juzgas tú** |
| Que funcione en tu PC | ❓ **Debes probarlo tú** |

### Honestidad
- **Los 6 jefes los dibujé yo por código** (pixel art original, con Pillow). Mantienen la idea de cada uno, pero no tienen el detalle de un sprite dibujado a mano.
  - Si alguien del equipo los dibuja, basta con cambiar las imágenes de `assets/sprites/bosses/` (te explico el formato abajo).
- **Animación de los jefes:** cada uno tiene 2 fotogramas que alternan (respira) y otros 2 para su fase furiosa.
  - **No tienen animación propia para cada ataque.** Los ataques se siguen avisando con las mismas señales de antes: zonas marcadas, destellos y líneas.
- **Las aulas cambiaron de baldosas y tienen decoración** (pizarra, reloj y ventanas que dan al vacío). **La forma de las salas no cambió**: las mismas plantillas, los mismos pupitres-obstáculo.
- **El Altavoz** sigue diciendo los mismos avisos, pero ahora en su caja roja.
  - Al empezar cada materia, el aviso sale **arriba y no pausa el juego**.
  - En las escenas de historia, sale en su panel rojo, como antes.

---

## 1. Jefes
- **Rediseñados en pixel art:**
  - **El Retoño de Zeus:** árbol con corona de rayos; flotan π y √.
  - **El Experimentalista:** científico de pelo alborotado, con gafas, matraz y átomo.
  - **El Guardián del Registro:** caballero hecho de discos de base de datos, con su llave.
  - **El Nodo Maestro:** núcleo con un ojo, antenas y un anillo de nodos.
  - **El Arquitecto:** encapuchado con un halo `</>`, un plano y código en la túnica.
  - **El Mariscal:** general con gorra de plato, bigote, ojo cibernético, medallas, hombreras tecnológicas y el documento DEFINITIVA.
- **Fase furiosa:** al pasar de fase cambian de dibujo (ojos y luces rojas o de otro color).
- **Al cambiar de fase hablan**, con su retrato, en una caja arriba de la pantalla. El combate no se pausa.
- **Al vencerlos:**
  1. tiemblan y parpadean en blanco, y saltan trozos de papel;
  2. sale el sello rojo **«APROBADO»**;
  3. se hunden y desaparecen.
- **Mientras se desvanecen** dicen su frase final en la caja de diálogo, **con su retrato**.

## 2. Altavoz
- **Al empezar cada materia (desde la segunda):**
  - caja **roja** arriba, con el **retrato del altavoz**;
  - el texto **se sacude** y la caja **tiembla**, como un altavoz a todo volumen;
  - se cierra sola a los pocos segundos y **no pausa el juego**.
- **En las escenas de historia** (por ejemplo, el aviso de que terminó el periodo de cancelaciones), el panel también es rojo, con retrato, y tiembla.

## 3. PERDISTE
Al perder, en este orden:
1. Todo se pone **oscuro**.
2. Aparece **tu personaje caído** (el que elegiste, con su color y su accesorio) bajo un **halo de luz**.
3. Se escribe **«PERDISTE»** con letra a lápiz (Gochi Hand, licencia libre OFL).
4. A la derecha aparecen los datos del intento y los botones de siempre: CONTINUAR (si guardaste), REINICIAR y VOLVER AL MENÚ.

Los botones **funcionan desde el primer momento**, aunque se vean después.

## 4. Salones tipo aula
- **Suelo:** tablas de madera.
- **Paredes:** de yeso verdoso, con zócalo de madera.
- **Pupitres:** de madera, con su silla y un lápiz olvidado.
- **Pared de arriba:** una **pizarra** con algo escrito a tiza, un **reloj parado** y **ventanas que dan al vacío**.
- **Lo que dice la pizarra:**
  - en la sala inicial, «Bienvenido (otra vez)»;
  - en las salas normales, el nombre de la materia;
  - en el Aula de parciales, «PARCIAL: …»;
  - en la Biblioteca, «Silencio, por favor»;
  - en la Cafetería, «Menú del día».
- **Cada materia conserva su color**: la decoración también se tiñe.

## 5. Peinado de la estudiante original
- En **PERSONALIZAR** hay una fila nueva: **PELO**, entre ACCESORIO y LISTO.
- Opciones: **Trenzas** (el de siempre), **Rizado**, **Corto** y **Coleta**.
- Como los accesorios, **solo cambia con la Estudiante**. Con los otros 8 dice «Solo la Estudiante».
- El peinado se ve en el menú, en la partida, en la presentación VS y en PERDISTE, y se guarda en tu perfil.
- **Honestidad:** cada peinado es una hoja completa dibujada por código (`tools/make_estudiante.py`), con las 8 direcciones y las 3 animaciones. Revisa en el juego que el rizado se vea bien al caminar de lado y de espaldas.
- Capturas: `pelo_rizado.png`, `pelo_corto.png`, `pelo_coleta.png`.

## 6. Barra de vida del jefe
- **Antes:** siempre tenía una raya en la mitad, aunque el jefe tuviera 3 fases.
- **Ahora:** tiene **una raya por cada cambio de fase, justo donde ocurre**:
  - jefes de 3 fases (Experimentalista, Nodo Maestro, Arquitecto, Mariscal): 2 rayas, al 66 % y al 33 %;
  - jefes de 2 fases (Retoño de Zeus, Guardián del Registro): 1 raya en la mitad;
  - el Quiz: ninguna.
- Si cambias las fases de un jefe (`phase_thresholds` en su escena), las rayas se mueven solas.
- Captura: `barra_jefe_3_fases.png`.

---

### Lista para comprobar la Fase 8D en tu PC
1. Descomprime `SemestreInfinito_fase8D.zip` **en una carpeta nueva** e impórtalo en Godot.
2. **Aulas:** ¿te gustan el suelo, las paredes, los pupitres y la pizarra?
3. **Jefes:** llega a uno. ¿Se entiende qué es? ¿Cambia de dibujo en su fase 2 y habla con su retrato?
4. **Véncelo:** ¿ves el temblor, el sello APROBADO y su frase con su retrato?
5. **Altavoz:** pasa a la segunda materia. ¿Sale la caja roja que tiembla?
6. **Pierde a propósito:** ¿se oscurece, aparece tu personaje caído bajo la luz y se escribe PERDISTE?
7. **PERSONALIZAR:** elige la Estudiante, cambia el **PELO** a Rizado y juega. ¿Se ve bien en las 8 direcciones?
8. **Barra del jefe:** en un jefe de 3 fases, ¿cambia de fase justo al pasar cada raya?
9. **Las correcciones de la 8C** siguen aquí (tamaños, JSON, Python, la estudiante y la pared secreta).

## 7. Pruebas automáticas
```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase8d.gd
```
**Qué comprueba:**
- los archivos;
- que cada jefe usa su dibujo y cambia en la fase 2;
- que habla con su retrato;
- la animación de derrota: sigue aunque el juego esté en pausa y luego desaparece;
- el Altavoz: rojo, tiembla y no pausa;
- PERDISTE: oscuridad, cuerpo caído con su color y la letra a lápiz;
- la pizarra de cada sala;
- los 4 peinados (hojas, fila PELO, que se guarde y que la partida lo use);
- las rayas de la barra del jefe (2 en jefes de 3 fases, ninguna en el Quiz).

**Cambio en una prueba anterior:**
- **7:** antes buscaba «Altavoz:» en el texto del HUD. Ahora comprueba la caja roja del Altavoz.

## 8. Cómo está construido (lo nuevo)
```
tools/make_bosses.py            Dibuja los 6 jefes, sus retratos y el del Altavoz
tools/make_classroom.py         Baldosas del aula (mismas 4, mismo orden) y pizarra, reloj y ventana
tools/make_defeat_halo.py       El halo de luz de PERDISTE
assets/sprites/bosses/<id>.png  4 fotogramas: 0-1 fase 1, 2-3 fase furiosa
assets/sprites/portraits/       Retratos de 64×64
scripts/effects/boss_defeat_fx.gd  La animación al vencer a un jefe
scripts/bosses/boss.gd          Cambia al dibujo furioso y deja la animación al morir
scripts/ui/dialog_box.gd        say(nombre, frases, retrato, estilo): retrato y estilo "altavoz"
scripts/ui/announcement_box.gd  Avisos que no pausan (Altavoz y jefes al cambiar de fase)
scripts/ui/end_screen.gd        La escena de PERDISTE
scripts/rooms/room.gd           Decoración del aula y set_board_text()
scripts/player/player_look.gd   HAIRS y sheet_path(): idle_<peinado>.png para la Estudiante
scripts/ui/hud.gd               show_boss_bar(nombre, fases): una raya por fase
```
- **Para cambiar el dibujo de un jefe:**
  1. Haz una tira de **4 fotogramas** del mismo tamaño: 2 normales y 2 furiosos.
  2. Guárdala como `assets/sprites/bosses/<id>.png`.
  3. Si cambia mucho de tamaño, ajusta la `position` del nodo `Visual/Art` en la escena del jefe.
- **Para cambiar un retrato:** reemplaza `assets/sprites/portraits/<id>.png`, de 64×64.

## 9. Siguiente paso
**No empiezo la 8E (música, sonido y ejecutable de Windows) hasta que confirmes que esta funciona.**
