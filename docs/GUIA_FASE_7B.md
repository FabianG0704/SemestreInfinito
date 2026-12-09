# Semestre Infinito: guía de la Fase 7, parte B (secretos, Cancelación y tus mejoras)

**Criterio de aceptación de la Fase 7 (GDD, sección 15):** diálogos, documentos, acontecimientos, **secretos** y final principal. La 7A hizo lo primero; esta parte cierra los secretos y añade lo que pediste tras jugar la 7A.

**Motor:** el mismo (Godot 4.7.2 Standard).

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores de script | ✅ Verificado (Linux, headless, copia limpia sin `.godot`) |
| `tests/test_fase7b.gd`: **57/57** | ✅ Verificado |
| Regresión de las fases 1 a 7A | ✅ Verificado (números en el mensaje de entrega) |
| Capturas de la pared, la sala secreta, la tecla E, el morral lleno, la Cancelación y el ARCHIVO | ✅ En `docs/capturas/fase7b/` |
| **Que el Nodo Maestro ya no sea fácil** | ❓ **Lo juzgas tú.** La prueba comprueba que ataca más y más rápido, no si se siente difícil |
| Que el fantasma y el Dato corrupto ahora sean una amenaza **justa** (difíciles pero esquivables) | ❓ **Lo juzgas tú** |
| Que el límite de 6 objetos y el +1 de daño estén bien equilibrados | ❓ **Lo juzgas tú.** Son números fáciles de cambiar (sección 9) |
| Que funcione en tu PC | ❓ **Debes probarlo tú** |

### Cosas que conviene que sepas (honestidad)
- **Los «cositos verdes en diagonal» son el Dato corrupto, y salen en Bases de Datos, no en Redes.** Es el único enemigo verde que se mueve en diagonal. En Redes están el Paquete perdido (rosado) y los nodos. Si te referías a otro, dime cuál y lo ajusto.
- **El final verdadero no está.** El GDD menciona varios finales. La tarjeta que te dejé sigue sin respuesta, así que hice lo recomendado: **Cancelación ahora** y el final verdadero más adelante, si lo quieres.
- **Al cerrar las pruebas** Godot imprime avisos de «leaked at exit». Son nodos que las pruebas dejan vivos al salir de golpe; no aparecen al jugar.
- **Encontré y arreglé un fallo mío de la 7A:** con 24 documentos la lista del ARCHIVO se salía del recuadro. Ahora se desplaza y muestra ▲ / ▼.

---

## 1. Créditos
Ahora dicen: **Un juego de Fabián García, Paula Mendoza, Deivid Peñaloza y Daniel Castellanos**. Están en `scripts/story/story_scenes.gd`, en `CREDITS_LINES`.

## 2. Recoger con E
- Los **objetos** y todo lo que esté **a la venta** en la tienda se recogen con la tecla **E** (en mando, el botón X/Cuadrado).
- Al acercarte aparece el aviso: **[E] Recoger**, **[E] Comprar** o **[E] Cambiar por …**.
- Los **créditos y la estabilidad** que sueltan los enemigos se siguen recogiendo solos, al pasar por encima. Así no tienes que pulsar E veinte veces por sala.
- Si no te alcanza el dinero, la tienda no te deja comprar y te lo dice.

## 3. Límite de objetos: el morral (6)
- Llevas **6 objetos** como máximo. El mensaje al recoger uno dice cuántos llevas, por ejemplo **(morral 4/6)**.
- **Con el morral lleno**, el aviso dice **[E] Cambiar por X**, donde **X es tu objeto más antiguo**. Si aceptas:
  - **sueltas X en el suelo** de esa sala;
  - **pierdes sus efectos**, y también cualquier **sinergia** que dependiera de él;
  - si te arrepientes, puedes volver a por X; **sigue ahí** aunque cambies de sala.
- **Objetos de un solo uso** (no ocupan espacio): el nuevo **Almuerzo casero** te cura entero al recogerlo y desaparece.

## 4. Recompensas más variadas (vida) y más daño en bloques altos
- **Objetos nuevos:**
  - **Seguro estudiantil:** +2 de estabilidad máxima.
  - **Almuerzo casero:** cura todo y +1 de estabilidad máxima; es de un solo uso.
- **Bono de estabilidad (corazón):** desde el **bloque 2**, cada sala tiene un **8 %** de probabilidad de dejar un corazón. Ese corazón sube en 1 tu estabilidad máxima y la rellena. En el bloque 1 nunca sale.
- **A cambio, más daño:**
  - desde el **bloque 4**, cada golpe que recibes quita **1 más**;
  - también en la **Evaluación definitiva**.
  - Al entrar al bloque 4 te avisa el HUD.

## 5. Fantasma y Dato corrupto, ahora sí amenazan
- **Compañero fantasma:**
  - ya no se teletransporta a cualquier lado: reaparece **cerca de ti**, entre 80 y 150 píxeles;
  - al reaparecer **dispara un anillo de 6 balas**. El parpadeo de reaparición te avisa antes;
  - además, es algo más rápido.
- **Dato corrupto:**
  - más rápido;
  - cuando termina de «corromperse» (se queda parpadeando), **dispara 4 fragmentos en X** antes de lanzarse hacia ti;
  - **cómo esquivarlo:** colócate en línea recta con él, nunca en diagonal.

## 6. Nodo Maestro (jefe de Redes), más difícil
- **Ataca más seguido:** cada 1,9 s, 1,6 s y 1,3 s, según la fase (antes era más lento).
- **Paquetes:**
  - son **más rápidos**;
  - salen **2, 3 o 4 por transmisión** según la fase.
- **Zonas de interferencia:** más (3, 4 y 5).
- **Desde la fase II, pulso:** cada 2,8 s lanza un **anillo de 10 balas** lentas.
- **Los nodos de la sala disparan:**
  - antes de disparar, sus luces se ponen **rojas fijas** durante medio segundo. Ese es tu aviso;
  - si destruyes los nodos, se acaban esos disparos.
- **Todo sigue siendo esquivable:** cada ataque tiene aviso y hay huecos. La prueba lo comprueba con disparos reales.

## 7. Secretos: paredes agrietadas y salas secretas (GDD 2 y 11)
- **Dónde:** cada bloque esconde **una pared agrietada** en una sala de combate, en un lado **sin puerta**.
  - Se nota por las **grietas** dibujadas en la pared. Es sutil a propósito.
  - Recuerda el apunte que dice: «Si ves una pared agrietada, dispárale».
- **Cómo se abre:** con **3 disparos**. Se derrumba y queda un **pasadizo morado**.
- **Qué hay en la sala secreta:**
  - un **documento secreto**. Hay 3 nuevos, que solo salen aquí; el ARCHIVO ahora tiene **24**;
  - un **objeto gratis**, que se recoge con E. Si ya no hay objetos por salir, deja un corazón de estabilidad;
  - la **ventanilla de cancelaciones**, solo si ya leíste el **Informe de la anomalía temporal** (lo deja El Experimentalista).
- **Para volver:** sales por la misma puerta y el pasadizo sigue abierto.
- **Solo con la historia activada (F5).** Con F6 o en las pruebas antiguas no hay secretos.

## 8. Final alternativo: Cancelación
- **Primera E en la ventanilla:** te pregunta «¿Cancelar el semestre? Fuera de plazo… **[E] Firmar**». Esto es así para que no canceles por accidente.
- **Segunda E:** firmas, y empieza el final **Cancelación**:
  1. el formulario sellado;
  2. sales a la calle;
  3. el aviso «**el próximo semestre empieza mañana**»;
  4. «Final: Cancelación. Cancelar no era salir. Solo era aplazar».
- **Pantalla «SEMESTRE CANCELADO»:** las materias aprobadas siguen **APROBADAS** y el resto queda **CANCELADA**.
- **En el perfil:**
  - **no cuenta como derrota**: se guarda como «cancelado» en el HISTORIAL;
  - en el **ARCHIVO** se marca «Finales: … cancelación [x]».

---

### Lista para comprobar la Fase 7B en tu PC
1. Descomprime `SemestreInfinito_fase7B.zip` **en una carpeta nueva** e impórtalo en Godot.
2. **F5 → MATRICULAR.** Acércate a un objeto: ¿sale **[E] Recoger**? ¿Se recoge solo con E?
3. Junta 6 objetos y acércate a otro: ¿sale **[E] Cambiar por …**? ¿El viejo queda en el suelo?
4. Busca una **pared con grietas**, dispárale 3 veces y entra a la sala secreta.
5. Juega Redes: ¿el **Nodo Maestro** ya te exige? ¿Ves el aviso rojo de los nodos antes de que disparen?
6. ¿El **fantasma** y el **Dato corrupto** ya te hacen esquivar?
7. Si ya leíste el informe de El Experimentalista: en una sala secreta, prueba la **ventanilla** (E dos veces) y mira el final de Cancelación.
8. Mira los **créditos** del final principal.

## 9. Números fáciles de cambiar (si algo queda muy fácil o muy difícil)
| Qué | Dónde | Valor |
|---|---|---|
| Objetos en el morral | `scenes/player/player.tscn` o `player.gd`, `max_items` | 6 |
| Bloque desde el que pegan más | `game.tscn`, nodo Game, `damage_bonus_from_block` | 4 |
| Daño extra | `game.tscn`, nodo Game, `late_damage_bonus` | 1 |
| Probabilidad del corazón | `game.tscn`, nodo Game, `stability_bonus_chance` | 0.08 |
| Ritmo del Nodo Maestro | `scripts/bosses/nodo_maestro.gd`, `attack_intervals` | 1.9 / 1.6 / 1.3 |
| Pulso del Nodo (0 = sin pulso) | `nodo_maestro.gd`, `pulse_interval` | 2.8 |
| Balas del fantasma al reaparecer | `enemy_ghost.gd`, `burst_count` | 6 |
| Fragmentos del Dato corrupto | `enemy_corrupt_data.gd`, `shard_count` | 4 |
| Disparos para romper la pared | `scripts/secrets/cracked_wall.gd`, `hits_needed` | 3 |

## 10. Pruebas automáticas
```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase7b.gd
```
**Cambios en pruebas anteriores (y por qué):**
- **Todas** ponen `Pickup.require_interact = false`: sus pruebas recogen objetos pasando por encima, como antes de la E.
- **6B:** la prueba del Dato corrupto usa otra semilla, porque ahora dispara.
- **6C:** antes de medir las zonas del Nodo se eliminan sus nodos y se apaga su pulso, para medir solo las zonas.
- **7A:** ahora cuenta 24 documentos (9 apuntes y 3 secretos).

## 11. Cómo está construido (lo nuevo)
```
scripts/secrets/cracked_wall.gd      Pared agrietada (3 disparos)
scripts/secrets/cancel_window.gd     Ventanilla de cancelaciones (scenes/secrets/cancel_window.tscn)
resources/room_templates/sala_secreta.tres   La sala secreta
scripts/rooms/room.gd                add_secret_wall / open_secret_passage
scripts/core/game.gd                 Dónde va el secreto, sala secreta, Cancelación, daño extra, corazón
scripts/items/pickup.gd              Recoger con E, aviso, corazón de estabilidad
scripts/player/player.gd             Tecla E, morral de 6, soltar objeto, objetos de un solo uso
resources/items/seguro_estudiantil.tres, almuerzo_casero.tres
```

## 12. Limitaciones honestas
- **Final verdadero:** no está (ver sección 0).
- **Lo visual** (grietas más vistosas, animaciones, arte de la ventanilla) llega en la **Fase 8**, como dijiste.
- **Equilibrio:** lo probé con pruebas automáticas, no jugando como tú. Tus sensaciones mandan.

## 13. Siguiente paso
**No empiezo la Fase 8 hasta que confirmes que esta funciona.** Cuéntame:
- si el Nodo, el fantasma y el Dato corrupto ya se sienten bien;
- si el morral de 6 es justo;
- si quieres el final verdadero antes de la Fase 8.
