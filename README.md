# Semestre Infinito

> Aprobar es la única forma de escapar.

Roguelite 2D cenital hecho con **Godot 4.7.2 Standard + GDScript** (renderizador Compatibility).

- Estado: **Fase 8E**: música y efectos originales (tecla M para silenciar), varios perfiles, exportación a Windows (.exe), y 2.ª ronda de correcciones 8D: personajes menos cabezones, brazos arriba al recoger, Tu reflejo animado, ventanilla con el Funcionario sin rostro (ver `docs/GUIA_FASE_8E.md`). Antes, **Fase 8D corregida + final verdadero**: SEMESTRE REPROBADO con hoja de resultados (tiempo y morral), finales con escenas ilustradas y la hoja de resumen primero, final verdadero contra tu reflejo, salones distintos por materia, El Velocista y El Edificio, VS con el jefe más grande, clon genérico, animación de recoger para todos y Altavoz más legible (ver `docs/GUIA_FASE_8D_CORRECCIONES.md`). Antes, **Fase 8D**: jefes en pixel art con animación al vencerlos y retrato al hablar, Altavoz en caja roja que tiembla, pantalla de derrota (oscuridad, cuerpo caído bajo un halo, letra a lápiz) y salones con aspecto de aula, peinado editable de la estudiante y barra del jefe con una raya por fase. Antes, **Fase 8C corregida** (todos los personajes del mismo tamaño, JSON y Python arreglados, estudiante original redibujada, personaje en el menú principal, pared secreta y íconos al cambiar objeto). **Fase 8C**: los 8 estudiantes del equipo como personajes jugables (8 direcciones, reposo/caminar/ataque; góticos lanzan piercings, nerds laptops, puppys billetes, ñeros lápices), minijefe Quiz que deja puntos de guardado y «Continuar» al perder. Antes, en la **Fase 8B**: pixel art propio para la protagonista (con animaciones de caminar y recoger), lápices como disparos, los 13 enemigos, Porti_lla con gorra roja y los 21 objetos; pausa en forma de mochila; documentos y horario en hoja de cuaderno con letra a mano. Antes, en la **Fase 8A**: interfaz nueva (HUD con corazones, créditos y morral de 4; teclas dibujadas; cajas de diálogo), elegir qué objeto dejar con el morral lleno, El de Rojo se llama Porti_lla, y arreglos de la pared agrietada y del Paquete perdido. Todo sobre la Fase 7 (historia, secretos, finales principal y Cancelación) y el juego completo de la Fase 6.
- Guías: [`docs/GUIA_FASE_1.md`](docs/GUIA_FASE_1.md) · [`docs/GUIA_FASE_2.md`](docs/GUIA_FASE_2.md) · [`docs/GUIA_FASE_3.md`](docs/GUIA_FASE_3.md) · [`docs/GUIA_FASE_4.md`](docs/GUIA_FASE_4.md) · [`docs/GUIA_FASE_5.md`](docs/GUIA_FASE_5.md) · [`docs/GUIA_FASE_6A.md`](docs/GUIA_FASE_6A.md) · [`docs/GUIA_FASE_6B.md`](docs/GUIA_FASE_6B.md) · [`docs/GUIA_FASE_6C.md`](docs/GUIA_FASE_6C.md) · [`docs/GUIA_FASE_7A.md`](docs/GUIA_FASE_7A.md) · [`docs/GUIA_FASE_7B.md`](docs/GUIA_FASE_7B.md) · [`docs/GUIA_FASE_8A.md`](docs/GUIA_FASE_8A.md) · [`docs/GUIA_FASE_8B.md`](docs/GUIA_FASE_8B.md) · [`docs/GUIA_FASE_8C.md`](docs/GUIA_FASE_8C.md) · [`docs/GUIA_FASE_8C_CORRECCIONES.md`](docs/GUIA_FASE_8C_CORRECCIONES.md) · [`docs/GUIA_FASE_8D.md`](docs/GUIA_FASE_8D.md)
- Documento de diseño: [`docs/Semestre_Infinito_GDD.md`](docs/Semestre_Infinito_GDD.md)

Controles: WASD para moverse, flechas para disparar, E para recoger o comprar objetos, Esc o P para pausar, R para reiniciar en la pantalla de fin (Esc vuelve al menú).

El perfil se guarda en `user://perfil.json` (en Windows: `%APPDATA%\Godot\app_userdata\Semestre Infinito\perfil.json`).

Pruebas automáticas:

```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase1.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase2.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase3.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase4.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase5.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase6.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase6b.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase6c.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase7.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase7b.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase8a.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase8b.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase8c.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase8d.gd
```
