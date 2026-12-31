# 06 — Estrategia de pruebas

Principio: **una funcionalidad está terminada cuando se comprobó**, no cuando se escribió.

## 1. Niveles de validación

| Nivel | Qué detecta | Cuándo |
|---|---|---|
| 1. Importación / análisis | Errores de sintaxis, tipado, advertencias como errores, recursos rotos | Tras cada cambio |
| 2. Pruebas automatizadas headless | Contratos (Input Map, jerarquía de escenas, lógica pura) | Tras cada cambio de código |
| 3. Carga de escenas | Escenas que no instancian o producen errores al entrar al árbol | Tras cambios en escenas |
| 4. Verificación manual en ejecución | Sensación de control, visuales, audio | Al cerrar cada tarea con impacto jugable |
| 5. Mundo y persistencia | Sectores, streaming, navegación, NPC, guardado/carga y presupuesto | Al cerrar cada tarea de mundo o sistema nuevo |

## 2. Comandos

> Comandos verificados con Godot 4.7.2. `--check-only` no carga los autoloads; para scripts que los usan, validar con `--import` o con el ejecutor de pruebas.

Importar el proyecto y detectar errores de recursos y scripts:

```bash
godot --headless --path . --import
```

Validar un script concreto sin ejecutarlo:

```bash
godot --headless --path . --check-only --script res://core/player/player_fps.gd
```

> `--check-only` compila el script sin cargar los autoloads. Si el script referencia uno (por ejemplo, `PlayerFPS` usa `GameManager`), falla con "Identifier not found". En ese caso se valida con `--import` o con el ejecutor de pruebas, que sí cargan el proyecto.

Ejecutar las pruebas automatizadas:

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

Comprobar la carga y descarga asíncrona de sectores con escenas reales:

```bash
godot --headless --path . --script res://tests/sector_streaming_check.gd
```

Comprobar una ruta entre dos regiones de navegación unidas por un enlace:

```bash
godot --headless --path . --script res://tests/navigation_check.gd
```

Comprobar que Terrain3D carga y que una heightmap mínima se puede consultar:

```bash
godot --headless --path . --script res://tests/terrain3d_check.gd
```

Comprobar el sector gris de integración (Terrain3D, pirca Cyclops, navmesh, 20 NPC y guardado):

```bash
godot --headless --path . --script res://tests/grey_sector_check.gd
```

Comprobar el LOD con 60 NPC, el presupuesto de 25 animados y el snapshot:

```bash
godot --headless --path . --script res://tests/npc_lod_check.gd
```

Comprobar el blockout de F1.7 (casas y pircas Cyclops, multitud, vegetación y navmesh):

```bash
godot --headless --path . --script res://tests/sector_blockout_check.gd
```

Medir carga/descarga repetida de sectores (latencia, hitch y memoria):

```bash
godot --headless --path . --script res://tests/streaming_soak_check.gd
```

Comprobar el relieve regional de F2 (siete sectores, cumbres y río):

```bash
godot --headless --path . --script res://tests/region_terrain_check.gd
```

Auditar la geometría flotante del blockout (sectores, discos, cintas y plazas):

```bash
godot --headless --path . --script res://tools/blockout_float_audit.gd
```

El código de salida es `0` solo si la cara inferior de ningún volumen no exento supera los 0,30 m de hueco, ninguna cinta o disco flota y todo techo, toldo, viga o casa elevada tiene una malla de apoyo debajo (solape XZ y tolerancia de 0,35 m). El informe completo queda en `build/evidencia/blockout_float_audit.txt`.

Comprobar el streaming de los siete sectores sobre el terreno continuo:

```bash
godot --headless --path . --script res://tests/region_streaming_check.gd
```

Comprobar las ocho rutas, los siete navmeshes y la continuidad llacta–Cusco–frontera:

```bash
godot --headless --path . --script res://tests/route_network_check.gd
```

Comprobar el blockout de S3 (17 casas, nueve POI, colisiones y rutas):

```bash
godot --headless --path . --script res://tests/llacta_blockout_check.gd
```

Comprobar el blockout de S1 (28 casas, Coricancha, mercado, talleres y depósitos):

```bash
godot --headless --path . --script res://tests/cusco_blockout_check.gd
```

Comprobar los blockouts de S4, S5 y S6 y sus rutas:

```bash
godot --headless --path . --script res://tests/frontier_sectors_check.gd
```

Comprobar los 36 POI, el diario, el mapa y su persistencia:

```bash
godot --headless --path . --script res://tests/poi_discovery_check.gd
```

Comprobar el recorrido Cusco → frontera por el mundo continuo:

```bash
godot --headless --path . --script res://tests/region_walkthrough_check.gd
```

Comprobar el modo de revisión del blockout (cámara cercana, etiquetas y cenital):

```bash
godot --headless --path . --script res://tests/region_review_check.gd
```

Comprobar que el mundo se recorre a pie (jugador, colisión, streaming y rescate):

```bash
godot --headless --path . --script res://tests/region_player_check.gd
```

Criterio: el código de salida es `0` **y** la salida no contiene líneas `ERROR`, `SCRIPT ERROR` ni `WARNING` provenientes de `res://`. Para comprobarlo sin depender de la vista:

```bash
set -o pipefail
godot --headless --path . --script res://tests/run_tests.gd 2>&1 | tee /tmp/pruebas.log
python3 tools/check_output.py /tmp/pruebas.log
```

```bash
set -o pipefail
godot --headless --path . --import 2>&1 | tee /tmp/import.log
python3 tools/check_output.py /tmp/import.log
```

La CI de GitHub Actions (`.github/workflows/ci.yml`) comprueba en cada PR y push a `main`: inventario de pruebas, lint y formato de los GDScript nuevos, importación, límites de GDScript, pruebas, comportamiento del combate, recorrido de la llacta, mensajero y duda del acto I, arco completo, sector gris, LOD de 60 NPC, blockout de F1.7, streaming con carga/memoria, relieve regional de F2, streaming de sectores, rutas y navmesh, blockout de la llacta, del Cusco y del oeste, POI, recorrido regional, población, descanso y guardado, diálogo y diario, misión principal, actividades secundarias, mirador de Carmenca, obras de defensa, combate del jugador, batalla de Carmenca, flujo real de la batalla, antorcha de mano, modo de revisión y exportación de Linux/Windows; el build de Linux se arranca en headless. La salida de cada ejecución pasa por `tools/check_output.py`: cualquier error o advertencia ligado a `res://` falla el job. Si la CI falla, la entrega no está terminada.

Medir la batalla de Carmenca con la oleada completa (peor caso de F3):

```bash
godot --path . --disable-vsync --resolution 1920x1080 \
    res://tests/scenes/measure_battle.tscn -- --profile=1
```

Medir una batalla en el arrabal con 14 combatientes con modelo (F4, 4.3.1); falla si, peleando, la media baja de 60 FPS en Medio o de 30 en Bajo, o pasa de 350 draw calls o de 1,8 M de triángulos (excepción de la batalla):

```bash
godot --path . --disable-vsync --resolution 1920x1080 \
    res://tests/scenes/measure_arrabal_battle.tscn -- --profile=1
```

Con `--capture` guarda además una imagen de cada caso en la carpeta de usuario. Cualquier otro programa que use la gráfica o muchos núcleos falsea la medida: con otra sesión grabando vídeo, el mismo caso bajó de 61 a 41 FPS.

Medir la ciudad como la ve el jugador, en seis puntos y ocho direcciones (`paz`, `noticia` o `guerra`); falla si pasa de 350 draw calls:

```bash
godot --path . --disable-vsync --resolution 1920x1080 \
    res://tests/scenes/measure_cusco_around.tscn -- --profile=1 --phase=noticia
```

Auditar una escena antes de añadir arte (draw calls, primitivas, luces con sombra):

```bash
godot --path . --resolution 1280x720 -s res://tools/scene_audit.gd -- \
    --scene=res://campaigns/01_pachacutec/scenes/world/region_world.tscn --frames=20
```

Con `--breakdown` oculta cada grupo de primer nivel y mide su aportación, incluido
el pase de sombra. Es la herramienta que localizó el peso de la multitud del Cusco
(173 draw calls) y del pase de sombra (266) antes de optimizar.

## 3. Pruebas automatizadas

Un ejecutor propio mínimo en `tests/run_tests.gd` (`extends SceneTree`) carga cada archivo `tests/test_*.gd`, ejecuta sus métodos `test_*` y termina con `quit(codigo)` (0 = éxito, 1 = fallo). Toda prueba nueva se añade a esta sección en el mismo lote: `tools/check_test_inventory.py` comprueba que no falte ninguna y que todos los recorridos de integración se ejecuten en la CI.

**Política:** “pruebas en verde” significa que todas las de esta sección pasan.

**Aislamiento del guardado:** cada recorrido de integración que guarda llama a `SaveSandbox.use("<nombre del recorrido>")` (`tests/support/save_sandbox.gd`) antes de crear el mundo. Recibe su propia carpeta, `user://test-saves/<nombre>`, que se vacía al empezar: no lee ni borra la ranura del jugador en `user://saves`, no hereda el estado de una ejecución interrumpida y **puede ejecutarse a la vez que otro recorrido**. `run_tests.gd` hace lo mismo con `run_tests`, de modo que las pruebas de unidad tampoco escriben en la partida real ni dependen de ella. Antes del 2026-12-21 todos compartían `user://test-saves` y había que ejecutarlos en serie. Un recorrido nuevo que guarde usa `SaveSandbox.use`; no llama a `SaveManagerService.set_save_root` con una ruta común.

**Aislamiento del mundo:** `run_tests.gd` limpia `WorldState` antes de cada archivo de prueba. El catálogo de POI marca los descubrimientos de inicio y, sin esta limpieza, las pruebas siguientes los heredaban.

**Catálogo del build:** `tests/build_catalog_probe.gd` carga los diálogos, los POI, los vecinos del Cusco, sus frases, las pircas, los encargos, las notas del diario y las misiones con los cargadores del juego sobre el **paquete exportado**, donde los recursos de texto son `.tres.remap`. La plantilla de exportación ignora `--script`, así que se ejecuta con el binario del editor: `godot --headless --main-pack build/linux/memorias-del-peru.x86_64 --script "$PWD/tests/build_catalog_probe.gd"`. Debe imprimir `BUILD_CATALOG_OK origen=build dialogos=11/11 poi=31/31`; `origen=fuente` significa que leyó el proyecto y no un paquete. La CI lo ejecuta en el trabajo de exportación, para Linux y para Windows. Al arrancar así, el editor no encuentra la biblioteca de depuración de Terrain3D y lo avisa por la salida de error: es esperado y no afecta a la carga de recursos. `test_resource_catalog` cubre lo mismo sobre el árbol de origen.

### 3.1. Motor y jugador

| Archivo | Qué cubre |
|---|---|
| `test_input_map` | Las acciones del Input Map existen y tienen eventos |
| `test_player_wading.gd` | En seco no cambia nada; con agua frena, acorta el salto y cambia el sonido del paso |
| `test_player_scene_structure` | Jerarquía de `player_fps.tscn`: cámara, rayo de interacción y tipos |
| `test_pitch_clamp` | Límite vertical de la cámara en ±80° |
| `test_head_bob_no_drift` | El balanceo vuelve a la posición base sin acumular desplazamiento |
| `test_head_bob_max_step` | El balanceo no da saltos por tick |
| `test_player_eye_height` | El origen del jugador está a los pies; ojos a 1,60 m |
| `test_gravity_default` | Gravedad coherente con la del proyecto |
| `test_pause` | Pausa y señal `pause_changed` |
| `test_mouse_mode_for_pause` | Modo de ratón al pausar y reanudar |
| `test_mouse_capture_requires_focus` | El ratón se captura solo con la ventana enfocada, sin controles bloqueados ni UI con el puntero |
| `test_player_mouse_unlock` | Al liberar los controles (diálogo, diario o pausa) se vuelve a pedir la captura del ratón; con opciones de diálogo a la vista el puntero se suelta y se recaptura cuando desaparecen, aunque los controles sigan bloqueados |
| `test_player_collision_layers` | Capas y máscaras del jugador |
| `test_player_camera_dialogue` | Bloqueo de controles, encuadre del interlocutor, retorno de la cámara y arma oculta al cerrar el diario sin equipo |
| `test_jump` | El salto solo se aplica en el suelo y con los controles libres |
| `test_pause_menu` | El panel de pausa ofrece continuar, guardar, volver al título y salir, con textos traducidos; «Guardar» solo aparece si la escena sabe guardar, avisa si no se puede ahora y guarda en la ranura elegida |
| `test_footsteps_follow_bob` | Los pasos siguen el balanceo |
| `test_quit_stops_audio` | El cierre ordenado detiene el audio |

### 3.2. Interacción y objetos rituales

| Archivo | Qué cubre |
|---|---|
| `test_interactable_contract` | Contrato de `Interactable` |
| `test_interaction_focus` | Enfoque por rayo y señales de foco, también si el objetivo se libera |
| `test_interaction_blocked_by_world` | Una pared bloquea el enfoque |
| `test_interaction_calls_interact` | La acción `interact` llama al objeto enfocado |
| `test_stamina_contract` | Límites y señal de estamina |
| `test_stamina_find_in` | Búsqueda del componente de estamina |
| `test_run_uses_stamina` | Correr consume y se detiene sin aliento |
| `test_ui_stamina_signal` | El HUD reacciona a la estamina |
| `test_localization_tables` | Las claves usadas por Core y campaña existen en sus CSV |
| `test_core_layering` | `core/` no referencia rutas, clases ni recursos de `campaigns/` |

### 3.3. Núcleo RPG

| Archivo | Qué cubre |
|---|---|
| `test_character_state` | Salud, ánimo, habilidades por uso y reputación |
| `test_inventory` | Huecos, equipamiento y consumibles |
| `test_dialogue` | Nodos, condiciones por bandera, objeto, habilidad y reputación |
| `test_journal` | Encargos y entradas de Memoria con sello y fuente |
| `test_combat` | Carga, daño, bloqueo, aliento y moral enemiga |
| `test_group_morale` | Ánimo de grupo: cuándo se rompe, heridas y fosos lo adelantan, la reacción tarda, quien huye no vuelve y cuenta una vez; la carrera salta un punto si se clava y termina fuera de la vista; el refugio tiene sitio para seis heridos |
| `test_combat_loadout` | Honda, porra y escudo; munición de piedras; alcance y bloqueo |
| `test_combat_input` | Munición ligada al arma equipada, clic del escudo que suelta el bloqueo, botón derecho que baja si la suelta se pierde y carga cancelada al bloquear o perder la suelta |
| `test_combat_feel` | Fases del golpe, parry de 0,15 s, bloqueo del 70 % y fichas del director |
| `test_campaign_state` | Banderas entre escenas |
| `test_dialogue_panel` | Panel de diálogo y opciones; con el juego en pausa no avanza ni elige |
| `test_journal_panel` | Diario y detalle de entradas |
| `test_house_ground` | Las casas del Cusco (con sus cocinas), las de la llacta y los dos refugios de altura están en suelo casi llano (10° como mucho) y aplanar el valle no toca Carmenca |
| `test_mountain_relief` | Las montañas no mueven el suelo donde se juega (rutas, sectores, río y ciudad: cambio cero exacto), tienen crestas y quebradas, y la sierra lejana empalma con el borde del terreno |
| `test_hud_hint` | Aviso contextual |
| `test_hud_interaction` | El aviso de interacción desaparece al perder el foco |
| `test_hud_combat` | Viñeta de salud y munición visible solo con la honda; la viñeta se dibuja debajo del texto del HUD (estado, subtítulos, aliento, salud, pausa y final) |
| `test_session_log` | Registro de sesión y marcas |

### 3.4. Configuración, gráficos y audio

| Archivo | Qué cubre |
|---|---|
| `test_graphics_profiles_load` | Los cuatro perfiles cargan; la escala de renderizado no baja al subir de perfil y la de Bajo es menor que la de Medio |
| `test_graphics_default_profile` | Perfil por defecto y selección por argumento |
| `test_graphics_settings_apply` | Aplicación de escala, upscaler, MSAA y antialiasing |
| `test_audio_manager_buses` | Buses y limitador |
| `test_model_validator` | Validación de modelos |
| `test_character_outfit` | El atuendo descarta una pieza nula sin leer su hueso |
| `test_chaquitaclla` | GLB de la chaquitaclla del Agricultor, validador, altura y estribo |
| `test_first_person_hands` | Mano de maniquí: antebrazo UAL1, falanges y poses abierta y puño |
| `test_main_scene_is_title` | La escena principal es la pantalla de título |
| `test_title_screen` | La portada traduce sus textos y, sin campaña, deshabilita Comenzar; «Continuar» y «Cargar partida» dependen de que haya alguna partida, y la lista de ranuras sustituye a los botones |

### 3.4.1. Mundo y persistencia (F1)

| Archivo | Qué cubre |
|---|---|
| `test_world_clock` | Avance, pausa, franjas, `minutes_until`, día cruzado y round-trip |
| `test_world_state` | Fase, banderas, descubrimientos, estado de NPC, cambios físicos y round-trip |
| `test_save_round_trip` | Guardado versionado, sobrescritura, nombres inválidos, listado, recuperación del respaldo tras un cierre a medias o con el principal corrupto y ciclo mundo/reloj/jugador |
| `test_resource_catalog` | Diálogos y POI se cargan con las mismas entradas del juego (`register_directory` y `load_catalog`), que resuelven los `.tres.remap`, y el catálogo completo (11 y 31) está presente |
| `test_phase_content` | Todo texto que piden los datos y el código existe; cada ficha citada está en el registro y no espera aprobación; las notas del diario son válidas y cubren los ocho lugares de la fase; los lugares tienen clasificación; «Coricancha» y «mercado» no salen en pantalla (PCH-027) |
| `test_blockout_batch` | Fusión de la estática: una malla por zona, misma forma, color y colisiones; lo lejano y los materiales especiales siguen aparte |
| `test_arrabal_art` | Arte del arrabal: plantas fuera de plazas, casas, puertas y caminos; pircas con sus aberturas; tamaño de la piedra |
| `test_rest_cycle` | Descanso: hora de despertar, salto de día antes y después de la hora y aplicación al reloj |
| `test_npc_schedule` | Franjas diarias, cruce de medianoche, condiciones, ancla/actividad y validez |
| `test_sector_streamer` | Celdas, radio de carga, distancia, siempre cargado y registro de definiciones |
| `sector_streaming_check.gd` | Carga asíncrona de escenas reales, descarga por radio y sector siempre cargado |
| `streaming_soak_check.gd` | 60 ciclos de carga/descarga: latencia < 150 ms, hitch < 50 ms y memoria estable |
| `region_terrain_check.gd` | 3,5 × 2,5 km de relieve: siete sectores con alturas plausibles, cumbres y cauce bajo la vega |
| `region_streaming_check.gd` | Siete sectores cargan por cercanía, se descargan al alejarse y el terreno regional sigue cargado |
| `route_network_check.gd` | Ocho rutas dibujadas, siete navmeshes con enlaces, rutas continuas a Cusco/frontera y R7 como acequia que termina en el río; las rutas **llegan** a su destino (≤ 3 m): llacta → Cusco, llacta → frontera, Cusco → frontera y afueras → campamento de Carmenca; cruzar de lado a lado cada una de las 38 casas del Cusco da una ruta que la rodea; ningún vértice del navmesh se separa más de 1,2 m del suelo que se pisa |
| `llacta_blockout_check.gd` | S3 con 17 casas, 9 POI, 20 colisiones, plaza despejada, acequia sin cruzar casas y rutas al manantial y a las afueras; las tres paredes del corral siguen el terreno (coronación a 1,2 m ± 0,35 m en todo el recorrido) |
| `cusco_blockout_check.gd` | S1 con 38 casas (28 de ayllu y 10 del arrabal), 7 POI, Coricancha, mercado, talleres, depósitos, acequia entre calles y rutas a afueras y llacta; la planta estática que recorta el navmesh coincide con las 38 casas construidas |
| `city_dressing_check.gd` | Carga del Cusco (F4 4.7): de lejos se viste en varios fotogramas, con el jugador dentro de golpe, y las dos dejan las mismas piezas |
| `sanctuary_check.gd` | Plaza, acequia y santuario (F4 4.7): el jugador sube la escalinata andando y entra en la terraza; el pie no cuelga; la acequia lleva agua y tiene pasos |
| `trade_check.gd` | Puestos de trueque y almacén (F4 4.7): se llega a cada puesto y a cada cuarto sin atravesar otro; el jugador entra andando bajo los seis techos; anclas y encargos quedan libres |
| `neighborhood_check.gd` | Barrios del Cusco (F4 4.7): desde la plaza se llega a cada casa, cocina y ancla sin atravesar un muro; muros y cocinas con colisión; una partida guardada dentro de un muro sale al lado; ninguna de esas rutas pisa un foso |
| `canal_check.gd` | Acequia del Cusco: rutas entre todas las anclas de la ciudad; todas llegan y ninguna pisa el agua fuera de las losas |
| `river_check.gd` | Río en el Cusco: el agua se apoya en el cauce, las rutas entre anclas solo lo cruzan por los vados y el jugador anda cada vado de ida y de vuelta |
| `city_check.gd` | Ciudad habitable: aparición en el arrabal de Chocos-chacona, 10 casas de barrio, plaza del Cusco a 154 m y jugador sobre el terreno; la abertura oeste de la pirca cae sobre el camino principal y se cruza andando, sin saltar |
| `interiors_check.gd` | Cuatro interiores transitables: sala instanciada fuera del terreno, vestidos distintos, ninguna caja de maqueta a la vista, lecho bajo andino solo en la casa del jugador, leyendas visibles y vuelta exacta a la puerta |
| `family_home_check.gd` | Volver a casa (F4 4.2.4): quién está dentro por hora y fase, qué dice cada día, vuelta andando a la vista del jugador, casa ajena vacía y guardado/carga |
| `neighbours_check.gd` | Vecinos que trabajan y conversan (F4 4.2.5): nadie encima de otro y parejas juntas en 18 momentos, llegada andando, y paseo simulado de cinco minutos con frases espaciadas |
| `ford_lanes_check.gd` | Los tres vados se cruzan por cinco carriles, tres ángulos y los dos sentidos sin quedarse clavado |
| `footstep_floor_check.gd` | Los pasos del jugador suenan según el suelo: tierra en el campo, la orilla y la casa, piedra en los vados, la escalinata y la terraza, agua en el río y nada si está quieto |
| `wading_check.gd` | El agua del río frena: media velocidad, sin correr y salto corto; los tres vados se cruzan en seco, siempre se puede salir y una sala bajo tierra no se moja |
| `mission_guide_check.gd` | Se sabe qué hacer en M01 y M02: el diario dice dónde está cada paso y qué está hecho, quien se nombra está donde dice el texto a esa hora, los avisos esperan a que acabe la conversación y nada se repite al cargar |
| `neighbour_body_check.gd` | Los vecinos tienen cuerpo: andando, corriendo o saltando no se les atraviesa ni se les sube encima; quien camina espera ante el jugador y luego sigue; si aparece encima, deja salir |
| `neighbour_passage_check.gd` | Ningún vecino parado tapona un paso del Cusco ni de la casa, en tres fases, tres jornadas y ocho horas |
| `day_turns_check.gd` | Jornadas de los vecinos: en paz, noticia y guerra, de un día al siguiente cambian al menos 10 de 28 y las frases son otras, también la de quien pide un encargo; sitios libres; al despertar cada uno está en su sitio de hoy |
| `wall_repair_check.gd` | La pirca caída de M01 (F4 4.2.6): hueco que se cruza, hiladas, guardado a medias, cierre del paso y de la misión, y partida anterior con el muro en pie |
| `news_check.gd` | M02 (F4 4.2.7), una vez por decisión: llegada del mensajero, tres rumores en su sitio, carga a media misión, mirador, fuegos de noche, y quién queda en la calle antes y después de cargar |
| `departure_check.gd` | M03 (F4 4.2.8), una vez por decisión: la pregunta espera de un día a otro, los parientes salen al dejar la casa, quién queda dentro, casas cerradas, y todo igual al cargar en la noticia y en la guerra |
| `wall_dispute_check.gd` | S01, la pirca entre dos casas (F4 4.2.9): una vez de cada lado y otra cuando el vecino ya se fue; el primer trazo descarta el otro, y el muro, las conversaciones y la casa cerrada siguen igual al cargar y en la guerra |
| `store_account_check.gd` | S01, la cuenta del almacén (F4 4.2.9): plantarse, callar, avisar a Chanan o no decir nada; costales, conversaciones y recuerdo de cada final, al cargar y en la guerra |
| `daily_errands_check.gd` | Los seis encargos de siempre (F4 4.2.10): se abren con M01 hecha, se alcanzan los doce puntos, una carga a la vez, uno de cada por día, vuelven al dormir, se conservan al cargar y no mueven las misiones |
| `region_map_check.gd` | El mapa del jugador: M lo abre y cierra y se turna con el diario; ampliado, te deja en el centro con lo que miras arriba y la región cabe entera; el redondo está abajo a la izquierda sin tapar el HUD, gira con la vista y deja lo lejano en el borde; no nombra lo desconocido ni dibuja la ruta oculta; los encargos apuntan a su sitio |
| `journal_notes_check.gd` | La «Memoria» de la fase 1 (F4 4.2.11): los ocho lugares escriben su nota al llegar, cada decisión escribe la de su final y no la otra, y al cargar vuelven todas sin repetirse |
| `session_marks_check.gd` | Partida cronometrada (F4 4.2.12): el registro anota la primera misión, su final, la fase, los lugares y las pausas, en orden |
| `day_night_check.gd` | Ciclo día/noche: el reloj mueve sol, ambiente y niebla; cuatro franjas distinguibles y sin saltos de energía |
| `lantern_check.gd` | Antorcha de mano: apagada de día, encendida de noche, encendido gradual en el atardecer y sin sombras |
| `city_population_check.gd` | 26 NPC registrados, 10 nombrados a 0,9 ± 0,10 m del suelo, rutinas de mañana y noche, y 20 min simulados sin atravesar casas |
| `city_save_round_trip.gd` | Dormir en la casa del jugador, guardado automático y carga en una instancia nueva: hora, NPC, misión, inventario y obras |
| `manual_save_check.gd` | Guardado manual desde la pausa (F4 4.1.6): tres ranuras manuales, confirmación al pisar una ocupada, rechazo con aviso en batalla, puerta en vez de interior, carga en el mismo sitio, hora y estado con lugar en la pantalla de carga, y una partida con el formato anterior sigue cargando |
| `dialogue_check.gd` | Conversación y diario en el mundo: interactable de NPC con nombre, grafo traducido, bandera en `WorldState` y diario que abre y cierra con J; el puntero queda suelto mientras hay opciones y se recaptura en la línea siguiente y al cerrar |
| `mission_check.gd` | Misión principal: M01, M03 y M04 en orden, encargos en el mundo, partida de Viracocha, fase de guerra, diario y guardado a mitad |
| `mission_stage2_check.gd` | Cargar en M03 conserva la conversación de partida y `m01_queda` se fija recorriendo el grafo real de la curáca; cada paso lleva etiqueta |
| `mission_migration_check.gd` | Partidas auténticas de 4.1 (F4 4.2.3): las cuatro de `tests/fixtures/saves_v1` se retoman en su misión, con diario, fase y conversación, y se guardan en la versión actual. Otras cuatro de `saves_v2`, de cuando `m04` era la batalla (F4 4.3.7): sin ganar vuelven a la víspera con sus fosos y, ganada, no hay otra batalla; una misión añadida después de guardar se da por hecha. Casos sueltos: `-- v1`, `v2` o `despues` |
| `world_phases_check.gd` | Fases del mundo jugando (F4 4.2.2): de la paz a la noticia sin recargar el Cusco, con vecinos en el camino y la plaza, atados en el arrabal y POI-21 y POI-22 que se abren; autoguardado al cerrar el diálogo; NPC ausentes; ciclo guardar/cargar en las cinco fases; una partida de 4.1 en la etapa 2 pasa a la noticia sin pisar la ranura automática |
| `side_activities_check.gd` | Secundarias: reparto del agua con sus tres desenlaces y diario, manta tejida en el telar, negativo del telar sin encargo y guardado/carga |
| `side_manta_load_check.gd` | Cargar con la lana entregada y la manta sin aceptar conserva la oferta de la tejedora y su encargo |
| `mirador_check.gd` | Descubrimiento sin marcador: el mirador de Carmenca se descubre por proximidad, deja su memoria en el diario, muestra el campamento con las doce tiendas y su colisión, y sobrevive a la carga sin duplicar la entrada |
| `defense_works_check.gd` | Obras de defensa con pasos etiquetados: cuatro fosos, negativo antes de la víspera, luz para tres (F4 4.3.7), construcción persistente en `WorldState.changes`, geometría cubierta y guardado/carga sin perder obras; si falta un foso informa del paso en vez de colgarse; por cada entrada de la pirca hay paso junto al foso y ninguna ruta cruza un muro |
| `combat_check.gd` | Combate del jugador: arma y desarme, golpe de porra contra un chanca, golpe recibido, escudo que absorbe y honda que gasta piedra |
| `test_allied_follow` | Formación de los seis aliados en huecos distintos, puestos libres y separados junto a una tienda, órbita del espacio personal sin temblar en el borde, salida de una tienda, separación radial y tangencial en combate, radio de seguimiento menor que la fila de 1,2 m y ocho orientaciones a CAMP+8 sin recorrido ni reversos |
| `test_allied_cluster` | Salida agrupada de los seis aliados (0,15–0,75 m) en ocho orientaciones y junto a la tienda 7, sin recorrido ni reversos; la separación al seguir no cancela el avance, ningún aliado se queda atrás cuando el jugador se aleja 19 m y el rumbo de la formación se conserva al mirar en reposo pero sigue al jugador cuando se mueve; el rumbo de la formación sigue el movimiento en planta y no la mirada, ignora velocidades por debajo del umbral y solo usa la mirada sin rumbo previo |
| `test_battle_plan` | La batalla en datos (F4 4.3.5): cada momento con sus textos, sus grupos y su sitio de vuelta; abrir el foso del oeste no la empieza; marcha por el camino, espera, caída al foso y rodeo de muros; cede la entrada sin foso y nunca el vado |
| `test_carmenca_spawn` | Anillo de aparición: ningún hueco cae a menos de 6 m del jugador ni dentro de una tienda; el que cae encima se refleja al otro lado, los aliados nacen libres, el respaldo nunca devuelve un punto dentro de una huella, la guardia de la oleada es el campamento (50 m dentro, 120 m fuera), la histéresis sale a 60 m y no vuelve hasta 55 m, y los puestos del estandarte se resuelven contra las tiendas y quedan separados en oleadas de 2, 4, 6 y 8 |
| `test_camp_avoidance` | Layout de las doce tiendas, evitación tangencial de un cono y simulación de cada hueco de oleada hasta el centro sin entrar en una tienda |
| `test_mesh_pile` | Unión de mallas en memoria: conserva caras, sitio y orientación |
| `test_llacta_art` | Llacta: cada casa tapa la caja que choca y mira a la plaza, la calle no pisa casas y los telares quedan al aire libre |
| `test_quebrada_art` | Quebrada: ningún árbol corta un sendero ni el arroyo, la navegación rodea los andenes, el salto baja sin cortes hasta la poza y la colisión de cada roca sigue su forma |
| `test_quebrada_corral` | Corral de altura: solo se entra por la puerta, el sendero llega a ella, la navegación rodea los dos recintos y se descubre donde está |
| `test_caserio` | Caserío del camino: ninguna casa ni cocina pisa otra cosa, las puertas y los senderos quedan libres, los senderos llegan al corral y al camino del paso, una partida guardada dentro de una casa sale fuera y el lugar se descubre en el patio |
| `test_aftermath` | Después de Carmenca (F4 4.3.8): cuántos heridos deja cada reparto de fosos, sus tres días, qué fosos quedan hundidos y cómo revive la chacra regada |
| `test_defense_entries` | Entradas del arrabal: cada foso cierra la suya, conservan el ID guardado, están a más de 45 m, no pisan casas, árboles, anclas, camino ni chacra, y los surcos caben dentro del cerco |
| `test_paso_art` | Paso: los montones de piedra no cortan ningún camino, el refugio abre a su sendero, la navegación rodea el refugio y el altar, y los tres lugares están donde se descubren |
| `test_thin_leaf` | Ichu: queda la mitad de las caras y no se pierde ninguna hoja |
| `test_neighborhood_layout` | Trazado de los barrios: viste casas que existen y deja libres anclas, encargos, pircas de misión, puertas y senderos |
| `test_terrain_wall` | Muro de blockout que sigue el terreno: tramos sin aberturas, con una y con varias solapadas; coronación a 1,2 m sobre una ladera del 15 %, base que no flota, abertura sin malla ni colisión, una malla y un cuerpo, y colisionadores que siguen la pendiente |
| `test_save_sandbox` | Raíz de guardado por prueba: cada nombre recibe su carpeta bajo `user://test-saves`, dos raíces no comparten ranuras, `use` borra lo que dejó una ejecución anterior y un nombre con `..` o barras no sale de la base |
| `test_save_slots` | Ranuras de guardado: identificadores estables (`auto`, `manual_1`–`manual_3`), resumen con lugar, día y hora, partida sin lugar (formato anterior), partida más reciente, y la lista de ranuras describe cada una y pide confirmación antes de pisar una ocupada |
| `test_population_definition` | La población del Cusco sale de recursos (F4 4.2.1): 26 vecinos y 10 con nombre, ningún archivo sin listar, anclas, textos y diálogos existentes, detección de anclas mal escritas e IDs repetidos, y cambiar el diálogo de un vecino en una partida no toca el recurso compartido |
| `test_world_phases` | Fases del mundo (F4 4.2.2): lista cerrada de cinco y sin marcha atrás; cada sector con estados los declara todos; horarios y POI solo piden fases existentes; nombres mal escritos detectados; ningún objeto de fase dentro de una casa |
| `test_mission_catalog` | Misiones por datos (F4 4.2.3): catálogo ordenado, con textos, diálogos, fases, NPC y escenas que existen; referencias rotas detectadas; conversión de las banderas de las versiones 1 y 2, y tolerancia a datos dañados |
| `test_family_home` | La casa de Yauri (F4 4.2.4): alguien en casa a cualquier hora de cualquier fase, contando lo que tarda en volver; conversación distinta por día y fase, con grafos y textos que existen |
| `test_npc_look` | Vecinos con modelo: los 28 lo tienen, una sola pieza por persona, los que tienen nombre no comparten aspecto, clip para cada gesto y figura de blockout si falta |
| `test_work_spots` | Puestos de oficio (F4 4.7): datos, nadie trabaja en la calle sin puesto ni comparte el suyo, sitio exacto, manos sobre la labor y acarreo de ida y vuelta |
| `test_npc_posts` | Quién conversa con quién (F4 4.2.5): parejas por ancla, sin ausentes ni gente en casa, y puestos contiguos |
| `test_npc_barks` | Frases sueltas (F4 4.2.5): ninguna se repite seguida ni antes de decir las demás; cada fase jugable tiene las suyas, traducidas |
| `test_dialogue_days` | Conversaciones que duran varios días: la primera línea tiene una forma por jornada, todas distintas y traducidas |
| `carmenca_check.gd` | La batalla de principio a fin (F4 4.3.5), en 49 pasos: empieza al salir por la entrada del oeste y no al abrir el foso ni en el campamento; honda inicial y aviso de teclas; el foso traga a los primeros; caer repite el momento en curso; los grupos y los momentos se encadenan; cede la entrada sin foso, caer no la cambia y los vecinos retroceden; en la cuesta esperan y despiertan; acaba en el campamento vacío, con `m01_victoria`, el diario cerrado y la salud completa, y no se repite al cargar |
| `carmenca_flow_check.gd` | Movimiento entre las tiendas, con el plan de prueba `CampPlan` (la campaña pelea en el arrabal): tres oleadas desde CAMP+8: seis aliados y 2, 4 y 6 chancas; los aliados pelean 12 s por oleada y la prueba derriba a los chancas que queden, porque desde 4.3.4 no ganan solos; cierra en ≤ 90 s, ningún chanca espera fuera de alcance, el combate se mantiene separado sin solaparse (medido por fotograma, hueco mínimo ≥ 0,76 m), sin estancia de aliados con objetivo dentro de una tienda (≤2 fotogramas de tránsito) y la quietud se mide por fotograma (recorrido, reversos y neto) en CAMP+8 y junto a la tienda 7; tramo de retroceso con la entrada real (F4 4.1.8): caminando de espaldas el jugador no pasa a menos de 0,9 m de un aliado y la formación queda quieta después |
| `chanca_flee_check.gd` | Huida en el terreno real: siete salidas (campamento y las cuatro entradas) sin atascos hasta desaparecer; una oleada se rompe con la mitad en pie, la batalla sigue y nunca hay más de ocho chancas |
| `carmenca_line_check.gd` | Las entradas jugadas de verdad. La del oeste, con su foso: con el jugador quieto no se gana, al menos tres vecinos caen heridos y se sientan en el refugio, y dos chancas caen al foso; un jugador torpe que pelea gana con dos caídas como mucho. La que cede se gana peleando, sin foso y con él (dos caen). Con los honderos de la víspera y las piedras de la pausa en la entrada que cede, lo mismo: quieto se pierde y peleando se gana. Cada caso se puede lanzar solo: `-- quieto`, `pelea`, `cede`, `cede_foso`, `honda` u `honda_quieto` |
| `vispera_check.gd` | La víspera (F4 4.3.7): cada foso adelanta el reloj hora y media sin pasar del anochecer; el cuarto no se cava y dice por qué; el lecho avisa y al segundo uso amanece el día de la batalla; el mapa señala los fosos por cavar y la casa; antes no se pelea; se guarda y se carga a media tarde y al despertar; no hacer nada tampoco bloquea. La gente (4.3.7b): sin oír el discurso no hay tarde; nadie dentro de otro en el corro ni en los puestos, en las tres jornadas; el agricultor, los tres sitios de los honderos, el recuento y la despedida; en la batalla, quien no pelea va a casa. Casos sueltos: `-- discurso`, `gente`, `tarde` o `nada` |
| `dia_siguiente_check.gd` | Después de Carmenca (F4 4.3.8): el agricultor no está a ninguna media hora de las tres jornadas, ni al cargar, y nadie lo nombra con textos de antes; Chanan cuenta a los suyos y cierra M05, también si se duerme sin hablarle; los cuatro finales del agua y las cuatro respuestas de la víspera dicen lo suyo; cada cuenta de heridos, sus tres días, los fosos hundidos, la chacra que se seca y lo que dicen en casa. Casos sueltos: `-- vuelta`, `agua`, `callado` o `barrio` |
| `turno_check.gd` | El turno que queda libre (F4 4.3.9a): Chanan lo pide, la molendera contesta según cómo acabó el agua y el vecino del vado también; los tres finales, y no decidir, cambian la chacra, los puestos, el cántaro, las conversaciones y el diario, y se conservan al cargar; un foso hundido se vuelve a tapar, de día y una sola vez. Casos sueltos: `-- molendera`, `vecino`, `descanso`, `nadie` o `foso` |
| `reproche_check.gd` | Lo que no dijiste (F4 4.3.9b): el anciano espera en el arrabal con Chanan y su nieto delante; las seis respuestas cambian dónde están los dos y lo que dicen durante tres jornadas, y se conservan al cargar; una partida sin decisión en M02 no tiene reproche. Casos sueltos: `-- 1` a `6`, la respuesta, o `antigua` |
| `despues_check.gd` | Lo demás de después de Carmenca (F4 4.3.9c): el agua para los heridos está solo mientras los hay, una vez al día, y deja las manos libres al irse; el polvo de la bajada y la noche sin fuegos se avisan una vez y solo en el arrabal; tres vecinos salen a mirar esa noche; quien duerme se lo pierde. Casos sueltos: `-- encargo`, `carga`, `bajada`, `noche` o `tarde` |
| `pause_check.gd` | La pausa (F4 4.3.6): cada pareja de tareas y no hacer nada. Los puntos se enfocan y se usan; nadie se cura solo; al acabar dos, o el tiempo, llaman; guardias, vecinos, hondas y piedras cambian como dice el dato, y caer los repite igual. Cada caso se puede lanzar solo: `-- 0` a `-- 3` |
| `carmenca_alert_check.gd` | Guardia de la oleada en 13 pasos: 50 m (la oleada avanza, se tolera un chanca bloqueado en la ventana corta); **54/40 m** (el jugador está dentro, pero el chanca queda a 94 m, fuera del radio de visión de 90: la guardia debe forzar la persecución); 120 m con 4 chancas (vuelven a su puesto, no se acercan, no se amontonan y la rama de guardia los devuelve a `APPROACH`); 120 m con 8 chancas (los ocho puestos, `min_gap ≥ 0,9 m`) |
| `carmenca_seam_check.gd` | Regresión del aliado atascado en la costura de Terrain3D: ejecuta la salida anterior y la mala con `safe_margin = 0,001` y con `0,02`; con 0,001 reproduce **951 fotogramas / 1,51 m** y con 0,02 queda en **0 / 0,04 m** |
| `frontier_sectors_check.gd` | S4 quebrada, S5 paso y S6 frontera con POI, colisiones y rutas al oeste |
| `poi_discovery_check.gd` | 36 POI, inicio y proximidad, diario/mapa, fases, los tres que esperan a ganar la batalla y persistencia |
| `region_walkthrough_check.gd` | Recorrido Cusco–frontera de 2.758 m y 23 min a pie; siete sectores sin fallos y descubierto todo POI a cuyo radio llega la ruta; la ruta termina en la frontera, no en el punto alcanzable más cercano |
| `region_review_check.gd` | Cámara cercana, etiquetas de POI ocultas por defecto, tecla H con una etiqueta y vista cenital con T (las de interacción siempre visibles) |
| `region_player_check.gd` | Jugador en primera persona sobre el terreno, 9 m andados, plaza, streaming, rescate y marcador de S2 oculto |
| `test_navigation_service` | Consulta fuera del árbol, mapa no listo, longitud de ruta y punto más cercano |
| `test_npc_mover` | Ruta de NPC: avance por tramos, altura interpolada, fin de ruta y ruta vacía |
| `test_npc_ground_goal` | El destino del NPC sigue el suelo del punto desplazado en pendiente y la carga corrige la altura guardada |
| `test_npc_walk_height` | Al caminar, el cuerpo sigue el suelo muestreado y no la Y de la ruta del navmesh |
| `test_npc_lod` | Distancias de LOD, presupuesto 60 activos/25 animados, despawn, snapshot y horario |
| `navigation_check.gd` | Ruta entre dos regiones unidas por `NavigationLink3D`, con hueco de 5 m |
| `terrain3d_check.gd` | Terrain3D carga, crea una región y devuelve la altura importada |
| `grey_sector_check.gd` | Sector gris: navmesh horneado sobre Terrain3D, pirca Cyclops como obstáculo, 20 NPC que llegan caminando y guardado |
| `npc_lod_check.gd` | 60 NPC con 60 activos y 25 animados, despawn al alejar la vista, rutas y snapshot |
| `sector_blockout_check.gd` | 6 casas y pircas Cyclops, 120 de multitud, 180 de vegetación, navmesh con obstáculos y 60 NPC |

### 3.7. Mundo abierto (previstas, F1–F3)

Estas pruebas **todavía no existen**, salvo las de reloj, estado, guardado, horario y streaming, que ya están en §3.4.1. Se escriben con su sistema, en el mismo PR, y entonces se incorporan a §3.1–§3.4. La lista fija el contrato mínimo:

| Área | Prueba prevista | Criterio |
|---|---|---|
| NPC LOD | `test_npc_lod` | Cerca/medio/lejos; límite de animados y de sombras |
| Misiones | `test_quest_state` | Etapas, condiciones, consecuencias y guardado |
| Descubrimientos | `test_discovery_registry` | POI, mapa y rumor; sin duplicados |
| Contenido | `test_content_ids` | IDs, textos y fichas existen; ninguna referencia rota |
| Rendimiento | `test_sector_budget` | Draw calls, primitivas y VRAM dentro del presupuesto |
| Recorrido | `world_slice_check.gd` | 30–45 min de slice: salir, descubrir, trabajar, volver y guardar |

Pruebas de la slice de F3, que se escriben con cada tarea de la [ficha de F3](fases/F3-vertical-slice.md):

| Área | Prueba prevista | Criterio |
|---|---|---|
| Ciudad | `city_check` | Aparición en el arrabal; arrabal, plaza y Coricancha sin huecos ni flotantes |
| Interiores | `interiors_check` | Entrar y salir de las cuatro casas; ≤ 15 draw calls cada una |
| Día y noche | `day_night_check` | Cuatro franjas distinguibles sin saltos; FPS estable |
| Población | `city_population_check` | 26 NPC, 10 nombrados, 20 min sin atascos |
| Misión | `mission_check` | Tres etapas con estado y consecuencia persistente |
| Secundarias | `side_activities_check` | Dos actividades con consecuencia; descubrimiento sin marcador |
| Defensa | `defense_works_check` | Fosos y púas persistentes y leídos por la batalla |
| Batalla | `carmenca_check` | Empieza al salir por el oeste; los momentos se encadenan sin bloqueos; acaba en el campamento vacío |

## 4. Verificación manual

### 4.1. Validación visual

Se exige cuando una tarea cambia escenarios, personajes, iluminación, materiales, props o interfaz. El agente prepara la evidencia y señala lo que ve; **el veredicto estético es del responsable**.

**Tomas fijas.** Cada revisión repite las mismas tomas, anotadas en la ficha de la tarea con nombre, posición, objetivo, inclinación y perfil. Se hacen con la cámara real del jugador, no con cámara libre, y con HUD, manos y arma ocultos. Resolución: 1280×720 (1920×1080 si el criterio es la interfaz). Escenas disponibles:

| Escena | Qué enseña |
|---|---|
| `tests/scenes/capture_title.tscn` | Portada |
| `tests/scenes/capture_region.tscn` | Región completa desde el mirador |
| `tests/scenes/capture_routes.tscn` | Rutas y red de caminos |
| `tests/scenes/capture_cusco_blockout.tscn` | S1 Cusco preimperial |
| `tests/scenes/capture_oficios.tscn` | Tejer, moler y acarrear en su puesto del Cusco; con `--todos`, una foto de cada puesto; con `--seguido`, fotogramas para vídeo |
| `tests/scenes/capture_vecinos.tscn` | Vecinos con modelo: retrato, cuerpo entero, espalda, grupos y cinco gestos del elenco en el arrabal |
| `tests/scenes/capture_carmenca_arte.tscn` | Muestra de 4.3.10a: un chanca, Cusi Yupanqui y una tienda, de cerca, a 5 y a 15 m y junto a dos vecinos |
| `tests/scenes/capture_arrabal.tscn` | Arrabal a la altura de los ojos: cinco sitios y tres horas, para comparar antes y después |
| `tests/scenes/capture_ayllu.tscn` | Barrios del Cusco a la altura de los ojos, a tres horas; `--solo=` y `--hora=` eligen vistas |
| `tests/scenes/capture_avance.tscn` | Planos del [avance corto](avance_corto.md), fotograma a fotograma; `--tam=`, `--solo=` y `--prueba` |
| `tests/scenes/capture_objects.tscn` | Cuatro salas, fosos, pila, cargas y manta; escribe lo que cuesta entrar y las draw calls de cada sala |
| `tests/scenes/capture_llacta_blockout.tscn` | S3 Llacta del valle |
| `tests/scenes/capture_west.tscn` | Quebrada, paso y frontera |

```bash
godot --path . --resolution 1280x720 res://tests/scenes/capture_llacta_blockout.tscn
```

Las capturas se escriben en `build/evidencia/`; las aprobadas, en la documentación de la campaña.

**Antes y después.** Antes de tocar la escena se guarda la tanda base en `campaigns/<campaña>/documentation/img/<tarea>/antes/`; después del cambio, la misma tanda en `.../despues/`. Una tanda anterior no se sobrescribe: si hace falta otra iteración, se usa `antes_2`/`despues_2` o una carpeta con fecha.

**Blockout regional.** La prueba humana de F2 tiene un protocolo propio con rutas, checkpoints, registro de incidencias y veredicto en [prueba_blockout.md](../campaigns/01_pachacutec/documentation/mundo/prueba_blockout.md). Las capturas de trabajo van a `build/evidencia/`; las aprobadas, a `campaigns/01_pachacutec/documentation/img/f2_blockout/`.

**Vertical slice.** La pasada humana de F3, de 30 a 45 minutos, tiene su propio protocolo cronometrado, con registro de bloques e incidencias, en [prueba_vertical_slice.md](../campaigns/01_pachacutec/documentation/prueba_vertical_slice.md); el veredicto se firma en el [acta de cierre de F3](fases/F3-acta-de-cierre.md).

**Qué se revisa:**

1. **Cámara del jugador:** horizonte, encuadre y escala de puertas, casas, personas (1,70 m) y caminos.
2. **Materiales y formas:** paleta de blockout, siluetas y escala; la guía visual definitiva se escribe con el arte de F3.
3. **Legibilidad:** textos, HUD, siluetas y objetos interactuables.
4. **Anacronismos:** lista de [docs/07](07_convenciones_historicas.md) §4.
5. **Comparación:** qué mejora, qué empeora y qué no cambió.

**Rendimiento.** En la misma sesión, medir con `tools/scene_audit.gd` (draw calls, primitivas y luces con sombra) y, si cambia el sector, con `measure_cusco_around.tscn`, `measure_cusco.tscn`, `measure_blockout.tscn` o `measure_battle.tscn`: tres pasadas por perfil, mediana, p1 y carga del sistema. Presupuesto en [docs/08](08_entorno_y_rendimiento.md) §4.

**Evidencia.** Las capturas aprobadas se versionan en la documentación de la campaña; las de trabajo pueden quedar en `build/` (ignorado por Git). La ficha de la tarea anota tomas, comandos, cifras, veredicto y fecha; el PR enlaza la carpeta y resume el antes/después.

**Cierre.** Una tarea visual no se marca terminada sin capturas antes/después, medición, revisión del responsable y deudas declaradas. Lo que falte queda como *no verificado*.

### 4.2. Mundo abierto (F1–F3)

Al cerrar una tarea de mundo:

1. **Recorrido:** entrar al sector, cruzarlo en varias direcciones, salir y volver; sin bloqueos ni caídas.
2. **Streaming:** medir carga, hitch y memoria en un recorrido de 10 minutos; anotar el peor caso.
3. **Navegación:** una ruta de NPC entre casa, trabajo y puerta; una ruta del jugador entre comunidad y paso.
4. **Guardado:** guardar, salir, cargar y comprobar posición, misión, NPC, inventario, hora y un cambio del mundo.
5. **Vida:** comprobar que al menos tres NPC siguen su rutina y que el mundo cambia con la hora.
6. **Descubrimiento:** encontrar un POI sin marcador y verificar que el diario y el mapa lo registran.
7. **Rendimiento:** `scene_audit.gd` por sector, `measure_cusco.tscn` en la ciudad y `measure_battle.tscn` en la batalla.
8. **Histórico:** revisar la clasificación del sector y sus fichas.

### Duración de la partida

Con `--session`, el registro anota cuándo empieza y termina cada misión, las
decisiones, los lugares y las pausas (`session_marks.gd`). La duración sale de
ahí, sin cronómetro externo:

```bash
godot --path . -- --session PCH-DUR-1
python3 tools/session_duration.py PCH-DUR-1
```

El script da la duración de cada misión y de la fase 1 con las pausas
descontadas, las decisiones, los encargos y los lugares. `--json` sirve para
adjuntar la medición a un informe. Mide una sola sesión y una partida nueva. El
protocolo vigente es el de la [fase 1](../campaigns/01_pachacutec/documentation/prueba_fase_1.md).

