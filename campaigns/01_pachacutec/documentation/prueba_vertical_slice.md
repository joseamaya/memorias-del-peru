# Prueba humana de la vertical slice — F3

- **Versión:** 1.7 — 2026-12-21
- **Ámbito:** la slice de la campaña 01, de la mañana del arrabal a la batalla de Carmenca.
- **Duración prevista:** 30–45 min reales.
- **Estado:** pasada hecha y firmada el 2026-12-21, sin incidencias (§4). F3 cerrada.
- **Manda:** [docs/06](../../../docs/06_estrategia_de_pruebas.md) §4.1–4.2 en la validación visual y de mundo abierto, y la [ficha de F3](../../../docs/fases/F3-vertical-slice.md) en los criterios de fase.

## 0. Hoja rápida

Resumen de una página para tenerlo al lado mientras se juega. El detalle está en §2–§6; las anotaciones van al registro de §4.

**Antes de empezar:** perfil Medio, ventana de 1920 × 1080 y partida nueva con «Comenzar». Pon un cronómetro: 1 hora de juego son 2 minutos reales y el sol se pone hacia el minuto 20. El comando está en §2.

**Qué mirar en cada bloque:**

| Min | Bloque | Lo esencial | Mira sobre todo |
|---|---|---|---|
| 0–4 | Arrabal y casa | Entrar y salir de «Tu casa»; `Esc` y continuar | Que al continuar el ratón vuelva a mover la vista |
| 4–10 | Los tres encargos | Curáca → molendera, tejedora y agricultor → pila, atado y saco | Si encuentras cada sitio solo con el diario y lo que dicen los NPC. **Encuadre de los diálogos:** ¿la cámara queda demasiado pegada al NPC? |
| 10–16 | Secundarias | Decidir el turno del agua; tejer la manta | Que las conversaciones cambien y la manta quede colgada |
| 16–20 | La partida | Decidir quedarse con la curáca | El aviso sale una sola vez y la ciudad entra en guerra |
| 20–27 | El mirador | Buscar al oeste el montón de piedras sobre Carmenca | Si se encuentra sin etiqueta; el aviso no se repite |
| 27–32 | La defensa | E sobre los fosos de los accesos | No responden antes de quedarse; siguen hechos al volver |
| 32–42 | Carmenca | Tres oleadas (4, 6 y 8 chancas); caer una vez; tomar el estandarte | **Sensación del combate.** En la oleada de 8: chancas apelotonados, aliados que tiemblan o se meten en las tiendas. Tras ganar: salud completa, sin viñeta roja y el HUD legible |
| 42–45 | Cierre | Diario, dormir, «Continuar», `Esc → Volver al título`, `Esc → Salir` | Ratón capturado al continuar; puntero visible en el título |

**Lo que solo tú puedes comprobar** (ninguna prueba automática lo cubre del todo):

1. El ratón y los controles tras un diálogo, tras la pausa y tras «Continuar». En headless no se observa y el bot con ventana depende de sus esperas.
2. El encuadre de los diálogos y la distancia a los NPC.
3. Cómo se siente el combate y la formación de aliados, sobre todo en la oleada de 8 (hueco mínimo medido entre chancas: 0,92 m).
4. Si la orientación sin marcadores se sostiene durante 30–45 min.
5. El build exportado: el artefacto de la CI carga 11 diálogos y 31 POI. Si puedes, arranca también el `.exe` de Windows; ni la CI ni la pasada lo ejecutan.
6. Tirones al cruzar sectores o en mitad de una oleada.

**No lo anotes como fallo** (es deuda declarada en el [acta](../../../docs/fases/F3-acta-de-cierre.md) §5):

- todo el arte es blockout y no hay audio definitivo;
- los chancas nunca huyen y los aliados no mueren;
- el puntero sigue capturado mientras dura una conversación;
- la pausa no guarda (solo guarda la cama) y cargar en mitad de la batalla vuelve al inicio de la oleada;
- al caminar de espaldas atraviesas la formación de aliados.

**Al terminar:** rellena §4 (bloques, incidencias y regresiones) y marca la decisión en el acta §6: continuar, recortar o replantear. Si una incidencia es repetible, apunta en qué bloque pasó y cómo reproducirla: con eso se abre la corrección.

## 1. Qué se prueba

Que la slice **se juega**: que el arrabal se entiende sin marcadores, que los encargos y las secundarias tienen consecuencia, que la defensa se prepara con lo que se hizo antes y que la batalla se puede completar. No se evalúa arte final, equilibrio fino ni audio definitivo: eso pertenece a F4.

Lo que se comprueba:

1. **Orientación sin marcadores:** el diario, los NPC y los puntos de referencia bastan para encontrar cada sitio.
2. **Misión:** las tres etapas avanzan con lo que se hace en el mundo y no se atascan.
3. **Secundarias:** el turno del agua cambia conversaciones; la manta llega a la batalla.
4. **Descubrimiento:** el mirador de Carmenca se encuentra sin etiqueta y queda en el diario.
5. **Defensa:** las obras se construyen solo después de decidir quedarse y se leen en la batalla.
6. **Batalla:** tres oleadas, aliados, derrota que reinicia la oleada y estandarte como cierre.
7. **Persistencia:** dormir guarda; cargar conserva hora, posición, misión, diario, obras y NPC.
8. **Día y noche:** la luz cambia sin saltos y la antorcha se enciende al caer el sol.
9. **Rendimiento percibido:** sin tirones al cargar sectores ni en mitad de la oleada.
10. **Conversación y HUD:** se puede hablar apuntando al cuerpo del NPC; la munición no aparece sin la honda en la mano y el arma no reaparece al cerrar el diario si estás desarmado.
11. **Pausa:** `Esc` abre el menú; continuar, volver al título y salir funcionan sin congelar la partida.

## 2. Preparación

Requisitos:

- Godot 4.7.2, Forward+, perfil **Medio** (el juego arranca así por defecto).
- Ventana a 1920 × 1080 o 1280 × 720, vsync libre.
- **Partida limpia.** «Continuar» toma la ranura automática del último guardado; si existe una partida de prueba anterior, se empieza con «Comenzar», que reinicia mundo, reloj y banderas.

```bash
godot --headless --path . --import
godot --path . --resolution 1920x1080 \
    res://campaigns/01_pachacutec/scenes/world/region_world.tscn
```

El jugador aparece en la plaza del arrabal de Chocos-chacona, a las 8:00, mirando a la plaza del Cusco.

Controles:

| Acción | Tecla |
|---|---|
| Andar | W A S D |
| Correr | Shift izquierdo |
| Saltar | Espacio |
| Hablar / interactuar / construir | E |
| Diario | J (Esc también lo cierra) |
| Atacar / cargar el golpe | Clic izquierdo |
| Bloquear / parar con el escudo | Clic derecho |
| Honda · porra · escudo | 1 · 2 · 3 |
| Pausa | Esc |
| Salir | Esc → Salir, o cerrar la ventana |

`Esc` abre el menú de pausa. Si el diario está abierto, primero lo cierra. El menú permite continuar, volver al título o salir. El guardado automático sigue siendo el de la cama: el menú de pausa no guarda.

Durante la prueba conviene anotar la hora del reloj en cada bloque: **1 hora de juego son 2 minutos reales**, y la partida empieza a las 8:00, así que el sol se pone hacia el minuto 20 de la sesión y la antorcha aparece de noche.

## 3. Recorrido cronometrado

| Min | Bloque | Qué se hace | Qué debe pasar |
|---|---|---|---|
| 0–4 | Arrabal y casa | Recorrer la plaza, entrar en «Tu casa», mirar el lecho y salir. Probar `Esc`: abrir el menú y continuar. | Puertas legibles; el interior se abre y se cierra sin teletransportes; la mano de interacción no tapa la vista; al continuar vuelven el ratón y el movimiento. |
| 4–10 | Los tres encargos | Hablar con la curáca Chanan Cury Coca, que manda a por agua, lana y maíz; aceptar cada encargo con la molendera, la tejedora y el agricultor; cumplirlos en la pila, el atado del taller y el saco de los depósitos. | La curáca reparte los tres encargos; cada vecina o vecino acepta el suyo hablando; se puede hablar apuntando al cuerpo del NPC, no solo a los pies; al terminar los tres, la curáca cambia de conversación; el diario suma la etapa. |
| 10–16 | Secundarias | Volver a la molendera con el agua y decidir el turno (molienda, chacra o turnos). Llevar la lana a la tejedora y tejer la manta en el telar. | Las dos conversaciones cambian según lo decidido; la manta queda colgada y visible; el diario guarda una memoria por cada hilo. |
| 16–20 | La partida | Hablar otra vez con la curáca y decidir quedarse; mirar la columna de vecinos que sale al oeste. | Se cierra la etapa 1, se abre la 2, el aviso de la partida aparece una vez y la ciudad queda en fase de guerra. |
| 20–27 | El mirador | Salir del arrabal hacia el oeste y buscar el montón de piedras sobre Carmenca; asomarse al campamento de tiendas. | El lugar se descubre por cercanía, sin etiqueta ni marcador; el HUD avisa una vez y el diario recibe la memoria; al volver a pasar cerca no se repite el aviso. |
| 27–32 | La defensa | Construir obras en los accesos del arrabal (E sobre el foso abierto). | Antes de quedarse el foso no responde; después se cubre con ramas y púas, y sigue construido al volver. |
| 32–42 | Carmenca | Acercarse al campamento con la etapa 3; combatir las tres oleadas; dejarse vencer una vez y volver; tomar el estandarte. | La batalla empieza al entrar en el campamento (30 m del estandarte), no antes de descubrir el mirador; arranca con la porra y muestra «1: honda · 2: porra · 3: escudo»; dos chancas atacan a la vez y ninguno atraviesa al jugador; los aliados pelean a tu lado; al caer vuelves al borde del campamento con los vecinos, no a la casa; el estandarte cierra la misión. |
| 42–45 | Cierre | Abrir el diario (J), volver a casa, dormir para guardar, salir y cargar con «Continuar». Probar `Esc → Volver al título` y `Esc → Salir`. | El diario conserva las etapas y las memorias; al cargar se conservan hora, posición, misión, obras y NPC; Carmenca no se repite y la entrada del diario sigue cerrada; el título y la salida funcionan. |

Ruta de referencia —no es un marcador del juego, es una ayuda para la prueba—:

```text
        plaza del Cusco (este)
                │
   casa ── ARRABAL ── pila del agua
  curáca ── plaza ─── taller (telar, lana)
                │           │
          depósitos (maíz)  │
                │           │
        camino al oeste ────┴──► mirador de Carmenca ──► campamento chanca
```

### 3.1. Comprobaciones de regresión de la revisión

La pasada principal ya cubre varias. Estas son las que fallaron antes del PR #54, en la revisión del 2026-11-24, en la de la batalla del 2026-11-25 o en la revisión visual del 2026-12-06, y conviene mirar de nuevo. Las que necesitan dormir cambian el reloj; se pueden hacer en una segunda sesión corta con «Continuar».

| Caso | Cómo | Qué debe pasar | Prueba automática |
|---|---|---|---|
| Salida oeste del arrabal | Salir del arrabal por el camino principal hacia el oeste y volver por él. | La pirca sigue la ladera a la altura de la cintura y deja el camino libre: se cruza andando, sin saltar, en los dos sentidos. | `city_check`, `test_terrain_wall` |
| Radio de Carmenca | Llegar al mirador y después bajar al campamento. | La batalla no arranca en el mirador (42 m); empieza al entrar en el campamento (30 m). | `carmenca_check` |
| Cargar en la etapa 2 | Tras el bloque 16–20, dormir, salir y «Continuar». | La curáca conserva la conversación de la partida y se puede decidir quedarse; la etapa pasa a 3. | `mission_stage2_check` |
| Manta pendiente | Entregar la lana, no aceptar la manta, dormir, salir y «Continuar». | La tejedora vuelve a ofrecerla y el encargo sigue en el diario. | `side_manta_load_check` |
| Victoria y carga | Ganar Carmenca, dormir, salir y «Continuar». | La batalla no se repite y la entrada del diario sigue cerrada. | `carmenca_check` |
| Derrota | Dejarse vencer en Carmenca. | Reapareces en el borde este del campamento (20 m), mirando al estandarte, con los vecinos y sin un chanca encima. | `carmenca_check` |
| Batalla sin bloqueos | En Carmenca, quedarse quieto durante una oleada o jugar con calma. | Los aliados cierran la oleada; ningún chanca se queda atrapado entre las tiendas ni espera quieto fuera de alcance —aunque el jugador se aleje a 50 m entre oleadas—; si se aleja más de 60 m del campamento, la oleada vuelve al estandarte y no lo persigue por la región; la tercera oleada termina. | `carmenca_flow_check`, `carmenca_alert_check` |
| Aparición fuera de tiendas | Mirar dónde aparecen los chancas de cada oleada. | Ninguno nace dentro de una tienda ni medio metido en el cono. | `test_carmenca_spawn`, `test_camp_avoidance` |
| Aliados separados | En la etapa del estandarte, antes de tocarlo, mirar al grupo unos segundos. Al ganar, los aliados se retiran y ya no se pueden observar. | Se reparten en seis huecos detrás de ti; si una tienda ocupa el hueco, se apartan; no se apilan, no tiemblan en el sitio (ni a 8 m del campamento ni junto a la tienda) y no pisan las tiendas. | `test_allied_follow`, `test_allied_cluster`, `carmenca_flow_check` |
| Hablar de pie | Acercarse a la curáca y apuntar al pecho, no a los pies. | Aparece «Hablar · …»; el NPC no está medio enterrado ni flotando. | `city_population_check` |
| HUD sin equipo | Desarmado, abrir y cerrar el diario; mirar la munición. | No aparece «Piedras: 12» ni el arma. | `test_combat_input`, `test_player_camera_dialogue` |
| Escudo y carga | Equipar escudo, clic izquierdo y soltar; cargar un golpe y abrir el diario o pausar. | El bloqueo se levanta y la carga se cancela; al volver no queda activa. | `test_combat_input` |
| Diálogo en pausa | Abrir un diálogo, pulsar `Esc` y probar `E` y `1–4`. | El menú manda: el diálogo no avanza ni fija banderas. | `test_dialogue_panel` |
| Ratón al volver al título | `Esc → Volver al título`. | El título tiene puntero y se puede pulsar con el ratón. | Pasada humana; el modo de ratón no se observa en headless |
| Ratón y controles tras diálogo, pausa y «Continuar» | Cerrar un diálogo, `Esc` para pausar y continuar, y cargar desde «Continuar». | El puntero vuelve a capturarse, se puede mirar y mover, y no queda bloqueado; el diálogo no deja los controles retenidos. | Pasada humana con ventana; el bot headless no lo observa. El bot con ventana pasa 76/0 esperando a que se liberen los controles (`restore_seconds = 0,4 s`) |
| Clic con el diario | Con el diario abierto, clic fuera del panel. | El puntero sigue visible y no se recaptura. | `test_mouse_capture_requires_focus` y pasada humana |
| Aviso fantasma | Liberar o teletransportar el NPC enfocado y pulsar `E`. | El aviso «Hablar · …» desaparece; no hay error de instancia liberada. | `test_interaction_focus` |
| Aturdimiento | Golpear a un chanca y observar su siguiente ataque. | No ataca antes de que termine la espera. | `test_combat` |
| Guardado a medias | No se simula a mano: se cubre con la prueba. | La ranura se recupera del respaldo `.bak`, también si el principal está corrupto. | `test_save_round_trip` |
| Salud tras ganar | Llegar herido al estandarte y tomarlo. | Terminas con la salud completa y sin la viñeta roja en el resto de la región. | `carmenca_check` |
| HUD con poca salud | Recibir golpes hasta que aparezca la viñeta. | El estado de la oleada, el aliento y los subtítulos se leen por encima de la viñeta. | `test_hud_combat` |
| Build exportado | Usar el artefacto de CI o exportar de nuevo. | Carga 11 diálogos y 31 POI; se puede hablar y descubrir. | Pasada humana sobre el build; `test_resource_catalog` solo cubre el árbol de origen |

## 4. Registro de la pasada

Se rellena durante o justo después de jugar. Una fila por bloque.

> **Pasada del 2026-12-21.** El responsable jugó la slice completa y comunicó el resultado: **sin incidencias**, decisión **continuar a F4**. El agente transcribe ese resultado; no hay observaciones por bloque porque no se dictaron.

| Min | Bloque | Bien / regular / mal | Observación |
|---|---|---|---|
| 0–4 | Arrabal y casa | Bien | |
| 4–10 | Los tres encargos | Bien | |
| 10–16 | Secundarias | Bien | |
| 16–20 | La partida | Bien | |
| 20–27 | El mirador | Bien | |
| 27–32 | La defensa | Bien | |
| 32–42 | Carmenca | Bien | |
| 42–45 | Cierre | Bien | |

Incidencias (bloqueos, caídas, textos cortados, FPS, errores en consola):

| # | Min | Qué pasó | Dónde | Repetible |
|---|---|---|---|---|
| — | — | Sin incidencias | — | — |

Regresiones de §3.1:

| Caso | Bien / regular / mal | Observación |
|---|---|---|
| Salida oeste del arrabal | Bien | |
| Cargar en la etapa 2 | Bien | |
| Manta pendiente | Bien | |
| Victoria y carga | Bien | |
| Hablar de pie | Bien | |
| HUD sin equipo | Bien | |
| Escudo | Bien | |
| Derrota | Bien | |
| Batalla sin bloqueos | Bien | |
| Aliados separados | Bien | |
| Aturdimiento | Bien | |
| Salud tras ganar | Bien | |
| HUD con poca salud | Bien | |
| Encuadre de los diálogos | Bien | |
| Build exportado | Bien | |

**Duración real de la pasada:** 30–45 min (sin cronometraje anotado) · **Perfil:** Medio · **Hora de juego al terminar:** no anotada

## 5. Qué no se prueba aquí

- **Arte final:** casas, personajes, campamento, estandarte y obras son blockout; el arte llega en F4.
- **Equilibrio fino:** 4, 6 y 8 chancas con 60 de salud y 6 aliados son números de bloqueo. Los aliados no mueren en la slice.
- **Guardado en mitad de la batalla:** por diseño vuelve al inicio de la oleada; no es un fallo.
- **Guardado manual desde la pausa:** no existe; el guardado automático es el de la cama. Decidir si entra en F4.
- **Windows:** esta pasada se hace en Linux/editor; la CI exporta Windows, pero no se ejecuta en la pasada humana.
- **Sonido definitivo:** la música y los ambientes son sustitutos declarados ([docs/07](../../../docs/07_convenciones_historicas.md) §4).
- **Textos finales:** la tabla de localización es de trabajo; las correcciones de estilo van al cierre de F4.

## 6. Cómo se cierra

La pasada alimenta el [acta de cierre de F3](../../../docs/fases/F3-acta-de-cierre.md). El acta no se firma sin:

1. esta tabla rellena;
2. las incidencias repetibles anotadas con su bloque;
3. la decisión del responsable: **continuar**, **recortar** o **replantear** ([docs/05](../../../docs/05_plan_de_implementacion.md) §Fase 3).
