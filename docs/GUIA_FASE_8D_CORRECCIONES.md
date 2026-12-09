# Guía: correcciones de la Fase 8D + final verdadero

Todo lo que pediste en tu último mensaje, más el final verdadero. La Fase 8E
(música, sonido y .exe de Windows) **no está hecha**: espera tu confirmación.

## Qué cambió

### Pantallas de fin
- **SEMESTRE REPROBADO** (antes «PERDISTE»), escrito a lápiz junto al cuerpo caído.
- Los datos de la partida ahora van en una **hoja de cuaderno** (líneas, margen rojo y un
  sello REPROBADO / APROBADO / CANCELADO): materias, salas, semilla, **tiempo de la partida**
  y los **íconos de los objetos del morral**, como la nota de resultados de Isaac.
- Al ganar ya no sale todo de golpe: primero la hoja de **SEMESTRE APROBADO** sobre un fondo
  apagado, con un solo botón **[ VER EL FINAL ]**.
- Después vienen las **escenas**: una ilustración que aparece desde negro y se acerca despacio,
  con un cuadro de texto que se escribe letra a letra (Enter completa el texto y luego pasa
  de página; Esc salta todo). Al terminar vuelve la hoja con los botones.
  - Final principal: auditorio vacío → tu cuarto → teléfono → créditos.
  - Cancelación: ventanilla de registro → salida de la universidad → teléfono.
  - Final verdadero: tu reflejo → boletas → amanecer → créditos.

### Final verdadero (nuevo)
- **Condición:** haber ganado **2 veces** y haber leído los **3 documentos secretos**
  (los de las salas secretas) y tener la historia activada.
- Al vencer a El Mariscal (dice «Muy bien loco, pasaste.») la salida no aparece:
  en el escenario hay alguien con tu cara. Pelea contra **Tu reflejo**:
  - usa el dibujo de tu personaje en sombras y se mueve como un espejo (al lado contrario
    de la sala, nunca pegado a ti);
  - 3 ataques: abanico de lápices rojos, una copia que te persigue y lluvia de notas
    (con aviso en el suelo antes de caer, todo esquivable);
  - al perder dice «Entonces... ¿quién soy si no apruebo?».
- **Para probarlo rápido:** en `scripts/core/game.gd` cambia
  `TRUE_ENDING_VICTORIES := 2` a `0` y `TRUE_ENDING_SECRETS := 3` a `0`
  (líneas 46-47). Luego déjalos como estaban.

### Jefes
- **El Velocista** (Bases de Datos, antes Guardián del Registro): camiseta de rayas con
  el 10, corbata rosada, guantes de arquero, balón y líneas de velocidad. Su bola de energía
  ahora es un **balón**. Dice «¿Voy muy rápido?» al cambiar de fase y
  «No fui lo suficientemente veloz.» al perder. Se parece *ligeramente* al profe (pelo oscuro
  de lado, sonrisa, corbata rosada); no es un retrato.
- **El Edificio** (Programación, antes El Arquitecto): capa y chaqueta roja, máscara
  plateada, escudo con un edificio, puños en la cintura y ojos rojos en la fase 2. Personalidad
  tipo Homelander: trata a los de sistemas como inferiores. El logo es un emblema propio,
  no el de Angular.
- **El Experimentalista:** pelo negro, largo y liso hasta los hombros (ya no puntiagudo).
- **El Mariscal:** dibujado más arriba; al perder dice «Muy bien loco, pasaste.»
- **Clon de El Edificio:** ya no copia el dibujo viejo. Es un estudiante genérico
  holográfico (cian) del mismo tamaño que los personajes nuevos, igual para todos.

### Presentación VS
- El jefe ahora se ve **más grande** que el estudiante (el estudiante a ×2, el jefe
  ajustado a unos 160 px de alto).

### Salones por materia
- Programación: computadores sobre los pupitres.
- Bases de Datos: supercomputadoras de almacenamiento (con luces).
- Redes: racks de servidores.
- Matemáticas: calculadoras sobre las mesas y un **segundo pizarrón** con cuentas.
- Física: bobinas de Tesla con chispa (en la mitad de los pupitres).
- Cada materia tiene además un cartel propio en la pared.

### Personajes
- **Audífonos** de la protagonista redibujados (diadema curva y almohadillas en las orejas).
- **Animación de recoger** para los 8 personajes del equipo (se agacha, se estira y levanta
  el objeto con las dos manos).
- **Góticos (Nicolas y Morgan):** al disparar la cabeza ya no se mueve de su sitio.

### Altavoz
- Las letras tiemblan mucho menos y la caja se mueve la mitad: se lee mejor.

## Honestidad: qué no quedó perfecto
- Las ilustraciones de los finales usan la **estudiante genérica**, no el personaje que
  elegiste.
- En la animación de recoger las manos son pequeñas (2-3 píxeles) y se ven un poco
  «flotando» sobre la cabeza.
- El ajuste del ataque del gótico alinea la **cabeza**; el cuerpo puede moverse 1 píxel.
- El final verdadero es difícil de desbloquear a propósito (2 victorias + 3 secretos).
- El Velocista se inspira en una persona real. Si algún día publicas el juego, lo correcto
  es pedirle permiso al profe (lo dice también el GDD).
- **Nada se probó en Windows**: todo se validó en Linux con Godot 4.7.2.

## Lista para probar en tu PC
1. Pierde una partida: ¿dice SEMESTRE REPROBADO y la hoja muestra tiempo y morral?
2. Entra a salones de cada materia: ¿ves los objetos de cada una?
3. Llega a un jefe: ¿en el VS el jefe es más grande?
4. Pelea con El Edificio: ¿el clon es el holograma cian?
5. Pelea con El Velocista: ¿dice «¿Voy muy rápido?» al cambiar de fase?
6. Juega con Nicolas o Morgan y dispara quieto: ¿la cabeza se queda en su sitio?
7. Recoge un objeto con cualquier personaje: ¿hace la animación?
8. Ponle audífonos a la protagonista: ¿se ven bien?
9. Gana una partida: hoja primero, luego [ VER EL FINAL ] y las escenas.
10. Baja las constantes del final verdadero y prueba la pelea contra tu reflejo.

## Herramientas nuevas (en `tools/`)
- `make_pickup.py`: animación de recoger de todos los personajes.
- `make_clone.py`: clon genérico.
- `make_subject_props.py`: objetos de cada salón y carteles.
- `make_escenas.py`: ilustraciones de los finales.
- `make_bosses.py` y `make_estudiante.py` actualizados; `normalize_students.py` ahora
  deja quieta la cabeza de los góticos al atacar.

## Pruebas automáticas
`tests/test_fase8d_correcciones.gd` (45 comprobaciones) y todas las fases anteriores.
Capturas en `docs/capturas/fase8d_correcciones/`.
