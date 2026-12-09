# Guía: Fase 8E (música, sonido y .exe) + 2.ª ronda de correcciones 8D

## Cómo jugar en Windows sin Godot
1. Descomprime `SemestreInfinito_Windows.zip`.
2. Abre `SemestreInfinito.exe` (es un solo archivo: el juego va metido dentro).
3. La primera vez Windows puede mostrar «Windows protegió tu PC» porque el .exe no
   está firmado: pulsa **Más información → Ejecutar de todas formas**.
4. El progreso se guarda en `%APPDATA%\Godot\app_userdata\Semestre Infinito\`.

## Qué hay nuevo

### Música (6 pistas originales, en bucle)
| Pista | Cuándo suena |
|---|---|
| Pasillo en blanco | Pantalla de inicio (caja de música, La menor) |
| Hora libre | Explorando salas (bajo que camina, reloj, zumbido de fluorescentes) |
| Parcial | Jefes de cada materia (rápida, con bombo y arpegios) |
| Evaluación definitiva | El Mariscal (marcha) |
| Reflejo | Tu reflejo: el tema del menú al revés y desafinado |
| Amanecer | Las escenas de los finales |

### Efectos de sonido (20)
Lanzar, golpe a un enemigo, enemigo derrotado, recibir daño, recoger objeto,
créditos, café, puerta, sala limpia, moverse/aceptar/volver en el menú, la «voz»
del texto al escribirse, cambio de fase del jefe, sello de APROBADO, interferencia
del Altavoz, golpe de la presentación VS, jingle de aprobado y de reprobado.

- **Tecla M** (en cualquier momento): sonido completo → sin música → silencio.
  Se recuerda para la próxima vez.
- Música y efectos van por buses separados (`Music` y `SFX`).
- Todo se genera con `tools/make_audio.py` (sintetizado por código, sin muestras
  de otros juegos). Para cambiar una melodía se editan las notas ahí y se vuelve a correr.

### Varios perfiles
- Nuevo botón **PERFILES** en el menú: 3 perfiles, cada uno con su personaje,
  historial, créditos, documentos y finales.
- Flechas arriba/abajo para elegir, Enter usar, **X** borrar (hay que pulsarla dos veces).
- Tu progreso actual queda en el Perfil 1 (no se pierde nada).
- El menú principal muestra arriba a la izquierda qué perfil está en uso.

### Correcciones que pediste
- **Personajes menos cabezones:** a los 8 del equipo se les quitaron filas y
  columnas de la cabeza (las más repetidas, para no perder ojos ni contorno) y se
  alargó un poco el cuerpo. Miden lo mismo que antes. Vale fue la que más cambió.
- **Recoger con los brazos arriba:** se borran los brazos que colgaban y se dibujan
  levantados, con las manos sosteniendo el objeto sobre la cabeza.
- **Tu reflejo:** ya no sale hundido (ni en la sala ni en el VS) y usa las
  animaciones del personaje: reposo, caminar y lanzar, en 8 direcciones, mirándote.
- **Nombres de los jefes:** la etiqueta se mide con el alto real del texto y queda
  separada de la caja.
- **Objetos de las mesas:** computadores y calculadoras se apoyan en la tabla del
  pupitre (antes tapaban las patas).
- **Ventanilla de cancelaciones:** dibujo nuevo (letrero, vidrio con reflejos,
  mostrador, timbre y sello). Detrás del vidrio está el **Funcionario sin rostro**:
  traje blanco, corbata blanca, cara lisa. Cuando vas a cancelar te habla él, con
  su retrato en la caja. También sale en la escena del final de Cancelación.

## Honestidad: qué no pude comprobar
- **No escuché la música ni los efectos.** Estoy en un servidor sin parlantes: revisé
  que existan, que duren lo que deben, que no saturen (picos de −1.5 a −4 dB) y que
  el juego los dispare en el momento correcto. Si algo suena mal o muy fuerte,
  dime cuál y lo ajusto.
- **No abrí el .exe en Windows.** Lo exporté con las plantillas oficiales de Godot
  4.7.2 y comprobé que el paquete del juego que lleva dentro arranca (lo cargué con
  Godot en Linux sin errores de scripts). Que abra en tu PC lo tienes que confirmar tú.
- El .exe no tiene ícono propio (necesita una herramienta de Windows, rcedit, que no
  tengo aquí). Se ve el ícono de Godot.
- La estudiante original no se cambió en las proporciones (su pelo y accesorios son
  hojas aparte y se descuadrarían); solo los 8 del equipo.
- En la animación de recoger los brazos son algo largos para que lleguen arriba de
  la cabeza (personajes chibi).

## Lista para probar en tu PC
1. Abre el .exe: ¿arranca y suena la música del menú?
2. Pulsa M tres veces: ¿se quita la música, luego todo, y vuelve?
3. PERFILES: crea el perfil 2, juega un rato, vuelve al 1: ¿cada uno tiene lo suyo?
4. ¿Los personajes se ven menos cabezones (sobre todo Vale y Nicolas)?
5. Recoge un objeto: ¿levanta los brazos?
6. Entra a un aula de Programación o Matemáticas: ¿los objetos están sobre las mesas?
7. Habla con un jefe: ¿el nombre se ve entero?
8. Busca la ventanilla de cancelaciones: ¿te habla el funcionario sin rostro?
9. Final verdadero: ¿Tu reflejo está bien parado y se mueve con animación?

## Cómo volver a exportar el .exe
En Godot: **Proyecto → Exportar → Windows Desktop → Exportar proyecto** (el preset
ya está en `export_presets.cfg`). Si Godot pide plantillas: **Editor → Administrar
plantillas de exportación → Descargar**.

## Pruebas automáticas
`tests/test_fase8e.gd` (29 comprobaciones) y todas las fases anteriores.
Capturas en `docs/capturas/fase8e/`.
