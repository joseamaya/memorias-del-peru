# F4 · Bloque 4.0 — arranque: propuestas para las decisiones D1–D9

**Estado:** **las nueve recomendaciones aceptadas por el responsable el 2026-12-21** («de acuerdo con todas»); queda elegir el nombre del protagonista · **Fecha:** 2026-12-21.
**Manda:** [ficha de F4](F4-produccion-campana-01.md) §2 (decisiones) y §3 (bloque 4.0).
**Qué es:** una propuesta con evidencia por cada decisión, la hoja de respuesta (§10) y el detalle del bloque 4.1 (§11).
**Veredicto:** el responsable aceptó las recomendaciones tal como están (§10). Las opciones descartadas se conservan como registro de lo que se consideró. Aceptar una recomendación no la ejecuta: cada una se aplica en el bloque que le corresponde.

Cada apartado tiene el mismo orden: qué se sabe, opciones, recomendación y qué queda sin verificar. La evidencia sale del repositorio —registro histórico, código y mediciones—; donde el agente propone algo que no está en una fuente registrada, lo dice.

## 1. D1 — El protagonista

**Qué se sabe.** La [biblia](../09_biblia_narrativa.md) §3.3 fija lo que no cambia: varón de 19–20 años, del ayllu de Chaco/Chacona, vecino del arrabal de Chocos-chacona, ni orejón ni capitán, sin habilidad excepcional al empezar. Nombre, oficio y familia son ficción necesaria (N) y están por escribir ([expediente](../../campaigns/01_pachacutec/documentation/expediente_historico.md) §10). El juego ya le da una casa con lecho en el arrabal y tres encargos de vecino (agua, lana, maíz); nadie lo nombra en los 11 diálogos de la slice.

**Oficio — tres opciones**, todas apoyadas en actividades que el expediente §6 da por documentadas:

| Opción | Qué aporta | Qué cuesta |
|---|---|---|
| **A. Pirquero** (levanta y repara muros de piedra) | Explica que sea él quien construye los fosos y las púas de la defensa (tarea 3.8, ya jugable); da sentido a la «obra» del epílogo: reconstruir es su oficio; se apoya en PCH-021 y PCH-035 | Ninguna mecánica nueva en la fase 1; pide una actividad de pirca en 4.2 |
| B. Pastor de llamas | Conoce la quebrada y el paso antes de la embajada (S4–S5); usa la honda con naturalidad (PCH-013, PCH-024) | Lo saca del arrabal, que es el hogar; choca con «vida urbana» como tono |
| C. Aguador y regador de la acequia | Encaja con el reparto del agua (secundaria ya hecha) y con la ruta R7 | Oficio poco visible en la guerra; no explica las obras |

**Recomendación: A, pirquero.** Es la única opción que une lo que la slice ya hace (preparar la defensa con las manos) con lo que la campaña promete al final (la obra), sin añadir un sistema.

**Familia — propuesta mínima:** una madre viuda que muele y teje en la casa, y una hermana menor. Dos personas, una casa: bastan para que «volver a casa» tenga a alguien y para que la partida de Viracocha (los vecinos que se van) le toque de cerca sin inventar un elenco. El padre murió antes de la campaña; no se usa como motor de venganza.

**Nombre.** El agente no propone un nombre como hecho: ninguna fuente del [registro](../../campaigns/01_pachacutec/documentation/registro_historico.md) recoge antropónimos de comuneros del Cusco del siglo XV. Candidatos para que el responsable elija o sustituya, todos N: **Yauri**, **Quispe**, **Guaman**. Antes de fijarlo hace falta una ficha nueva (PCH-043) con la fuente del nombre y su grafía según la convención de la campaña.

**Sin verificar:** la procedencia documental de los tres nombres candidatos; el agente los propone de memoria, sin fuente registrada.

## 2. D2 — Versión de las crónicas

**Qué se sabe.** El expediente §8 nombra a Betanzos **crónica rectora** y PCH-039 —verificada por el responsable el 2026-11-21— ya decide la mitad: el terreno sigue a Betanzos y Cieza (Carmenca al oeste, ciudad sin muralla, fosos y púas) y la maniobra a Sarmiento (cuatro entradas y arrabal). Los jefes chancas se presentan como versiones: un personaje dice «Uscovilca» y otro «Hastu Guaraca».

Lo que PCH-039 deja abierto es la fase 4:

| Punto | Betanzos | Cieza | Sarmiento |
|---|---|---|---|
| Jefe chanca | Uscovilca, preso y muerto en la defensa | Hastu Guaraca, que escapa con unos quinientos | Asto-huaraca y Tomay-huaraca |
| Adónde huyen | Xaquixaguana | — | Ichu-pampa |
| Segunda batalla | Xaquixaguana | — | Ichu-pampa |

**Recomendación:**

1. **El lugar se llama Xaquixaguana** en el mapa y en el diario, como en la crónica rectora y como ya lo escriben la biblia y el expediente; «Ichu-pampa» se cita en la Memoria como la versión de Sarmiento.
2. **Ningún jefe chanca aparece como personaje con nombre en pantalla.** Los nombres se oyen en boca de otros, como hoy. Así la fase 4 no tiene que elegir entre un Uscovilca muerto en Carmenca (Betanzos) y unos jefes vivos en la segunda batalla (Sarmiento).
3. **La segunda batalla necesita ficha propia** antes de diseñarse (PCH-044): PCH-039 cubre la defensa y solo menciona la huida.

**Sin verificar:** qué cuenta cada crónica sobre el desarrollo de la segunda batalla; el registro no lo recoge y el agente no lo da por sabido.

## 3. D3 — Guía visual

**Qué se sabe.** [docs/11](../11_diseno_de_mundo.md) §12 da una sola línea de dirección: *low poly detallado con luz de altura; piedra, adobe, ichu, tierra y tejido*. No hay guía visual en el repositorio. La [deuda de arte](F3-vertical-slice.md) §17 lista nueve áreas en blockout. S1 mide hoy **253 draw calls sin una sola textura**, con un límite de 350.

**Propuesta de proceso**, no de estética —la estética la decide el responsable:

1. **Una guía de una página**, `campaigns/01_pachacutec/documentation/guia_visual.md`: paleta por material (piedra, adobe, paja, tierra, tejido), densidad de polígonos por tipo de pieza, tamaño de textura, y tres reglas de lo que no se hace.
2. **Una pieza piloto antes que la guía completa:** una casa del arrabal y un vecino, hechos con script reproducible de Blender ([AGENTS.md](../../AGENTS.md) §6), colocados en el arrabal real y medidos.
3. **Presupuesto por pieza derivado del margen:** quedan 97 draw calls en S1. La guía fija cuántos materiales puede tener una casa y qué se agrupa en `MultiMesh`.
4. **Capturas fijas** del piloto a tres horas del día con `capture_region`; el responsable aprueba, corrige o descarta sobre imagen, no sobre texto.

**Lo que el responsable tiene que aportar:** referencias (fotos, ilustraciones, juegos) de lo que quiere que parezca y de lo que no. Sin eso, el piloto es una apuesta del agente.

**Piloto (2026-12-22):** arrabal hecho y aprobado; tres vecinos hechos y aprobados; los otros 25, vestidos y aprobados; el resto del Cusco, con [plan propuesto](F4-7-arte-del-cusco.md): [guía visual](../../campaigns/01_pachacutec/documentation/guia_visual.md). S1 aguanta texturas y vegetación en ese rincón ([medición](../08_entorno_y_rendimiento.md)).

## 4. D4 — Terrain3D y Cyclops

**Qué se sabe.** Los dos están instalados y en adopción provisional desde F1. Contra los seis criterios de [docs/13](../13_pipeline_de_escenarios.md) §7:

| Criterio | Terrain3D 1.1.0 | Cyclops 1.5.2 |
|---|---|---|
| Uso real en la campaña | Sí: terreno regional, rutas, navmesh y aliados (`region_terrain.gd`, `campaign_routes.gd`, `terrain_navmesh.gd`, `allied_warrior.gd`) | **Ninguno:** solo aparece en siete archivos de `tests/` del spike de F1. El blockout de los seis sectores se hizo por código con `BlockoutKit` |
| Godot 4.7.2 en Linux y Windows | Linux verificado; Windows se exporta en CI, **no se ha ejecutado** | Igual |
| Importa y exporta en CI | Sí, en cada PR | Sí |
| Presupuesto en la GPU de referencia | Sí, con paleta plana: 63–71 FPS, 253–261 draw calls, 181 MB | No aplica: no hay contenido hecho con él |
| Licencia | MIT | MIT |
| Se puede retirar sin rehacer contenido | No: el terreno entero depende de él | **Sí:** no hay nada que rehacer |
| Peso en el repositorio | 41 MB | 13 MB |

**Recomendación:**

1. **Terrain3D: adoptar**, con una condición que se cumple en el piloto de D3: repetir la medición de S1 con texturas y vegetación de detalle. Si el presupuesto no aguanta, la decisión vuelve a la mesa antes de producir más arte.
2. **Cyclops: retirar.** En dos fases de blockout no se usó ni una vez; el flujo real es código (`BlockoutKit`, `TerrainWall`, `HouseKit`) para el bloqueo y Blender para el arte final. Retirarlo quita 13 MB, un plugin del editor y siete archivos de prueba del spike. Es reversible: MIT, y queda en el historial de git.

**Alternativa a la retirada:** dejarlo instalado sin usarlo. Cuesta poco, pero mantiene en CI y en la documentación una herramienta que no forma parte del pipeline.

**Sin verificar:** ejecución en Windows de ninguno de los dos; rendimiento de Terrain3D con texturas.

## 5. D5 — Alcance de contenido

**La contradicción.** [docs/11](../11_diseno_de_mundo.md) §8.4 reparte **8** misiones principales por fase (2, 1, 2, 2, 1). El mismo documento en §14.1 y [docs/05](../05_plan_de_implementacion.md) piden **12–16**. La métrica de producto es 6–8 h de historia principal (docs/11 §15).

**La única medida que hay.** La slice son una misión principal de tres etapas, la batalla, dos secundarias y un descubrimiento, y el protocolo la cifra en 30–45 min. El recorrido automático, que no lee ni duda, la completa en 13 min.

| Hipótesis | Misiones | A 30–45 min por misión | Lectura |
|---|---|---|---|
| Tabla de §8.4 | 8 | 4–6 h | No llega a 6 h salvo que cada misión dure más que la de la slice |
| Mínimo de §14.1 | 12 | 6–9 h | Cumple el objetivo |
| Máximo de §14.1 | 16 | 8–12 h | Lo supera; es un tercio más de producción |

**Recomendación: 12 misiones principales**, repartidas 3 / 2 / 3 / 2 / 2 por fase, y **mantener las 15 secundarias y los 12 encargos** de §8.4. Doce es la cifra más baja que cumple las 6 h con el ritmo medido; subir a 16 no compra nada que el objetivo pida. Y una regla de control: **al cerrar la fase 1 (bloque 4.2) se cronometra** y la cifra se revisa con dato real, antes de producir las fases 3 y 4.

**Alternativa barata:** quedarse en 8 y bajar el objetivo a 4–6 h. Es un cambio de alcance de producto, no un ajuste; solo el responsable puede hacerlo.

**Observación de proceso:** la población de la slice está definida en código (`city_population.gd`, 24 llamadas a `_add_named` / `_add_ambient`), no en recursos. Con 60–100 NPC eso contradice «contenido por datos» ([AGENTS.md](../../AGENTS.md) §6); pasarla a recursos es la primera tarea de 4.2.

**Sin verificar:** la duración real de una pasada humana; el registro del 2026-12-21 no anotó cronometraje.

## 6. D6 — El coste

**Qué se sabe.** [docs/12](../12_campanas.md) §2.6 pone la condición: el vecino perdido tiene presencia previa y su ausencia se nota. Hoy **nadie muere** en Carmenca: los seis aliados son invulnerables y no tienen nombre ([acta](F3-acta-de-cierre.md) §5). Chanan Cury Coca es histórica (PCH-040) y no puede ser el coste.

Candidatos entre los ocho vecinos con nombre de la slice:

| Candidato | Presencia previa | Cómo se nota la ausencia |
|---|---|---|
| **El agricultor** | Encargo del maíz; parte en la disputa del agua, con tres desenlaces que ya se guardan; rutina diaria entre la puerta sur y el mercado | Su chacra queda sin regar —«campos sin cuidar» es el estado de posguerra de S2 en [sectores.md](../../campaigns/01_pachacutec/documentation/mundo/sectores.md) §12—; la molendera recuerda cómo acabó la disputa; el turno de agua queda libre |
| El muchacho del arrabal | Vecino de la calle del jugador; sin diálogo propio todavía | Golpe más duro y más fácil de volver sentimental |
| El anciano del ayllu | Rutina entre la plaza y el Coricancha; sin diálogo propio | Pérdida esperable; pesa menos |
| Un familiar (según D1) | La casa | El más cercano, pero es el recurso que la trama retirada ya usaba |

**Recomendación: el agricultor.** Es el único candidato cuya pérdida ya está preparada por una decisión del jugador: lo que se resolvió en el reparto del agua cambia lo que se dice de él después. Cumple además el criterio de F4 «las decisiones de la fase 1 se notan después» sin contenido nuevo en la fase 1.

**Condición:** el coste no puede depender de la habilidad del jugador. Cae en la defensa de su entrada, fuera de la vista, y se sabe después; el jugador no puede salvarlo ni perderlo por jugar mejor o peor. La campaña no cambia el resultado histórico y tampoco convierte la muerte en una puntuación.

**Sin verificar:** el efecto emocional; solo se sabe jugándolo.

## 7. D7 — Deuda con decisión

Cinco puntos del acta §5 piden un sí, un no o un después.

| Punto | Estado en el código | Recomendación | Bloque |
|---|---|---|---|
| Guardado manual desde la pausa | `pause_menu.gd` no guarda; solo existe el autoguardado de la cama. [docs/11](../11_diseno_de_mundo.md) §10.1 ya lo prevé: manual, fuera de combate, tres ranuras | **Hacer.** Es diseño aprobado sin implementar, y sin él una sesión solo se cierra durmiendo | 4.1 |
| Puntero durante el diálogo | El panel acepta clics en las opciones, pero el ratón sigue capturado: no se ve el puntero | **Hacer: mostrar el puntero** mientras hay opciones y recapturarlo al cerrar. Hoy el clic existe y no se puede apuntar | 4.1 |
| Rumbo de la formación al retroceder | La formación sigue la vista, no el movimiento: caminando de espaldas el jugador atraviesa a sus aliados | **Hacer: rumbo por movimiento** cuando la velocidad supera un umbral; en reposo se conserva el último (ajustado el 2026-12-22) | 4.1 |
| Moral chanca y huida | La moral existe en `CharacterState`, pero `ChancaWarrior.take_damage` no la baja: la rama `FLEE` no se alcanza nunca | **Aplazar a 4.3.** Que una oleada huya cambia la duración y la sensación de la batalla: va con el equilibrio. Las crónicas hablan de huida, así que la rama no se borra | 4.3 |
| Aliados que no mueren | Invulnerables por diseño de slice | **Aplazar a 4.3**, junto con D6 | 4.3 |
| Guardado en combate | Cargar a mitad de pelea vuelve al inicio de la oleada | **Descartar:** queda como límite de diseño, coherente con §10.1 | — |

**Sin verificar:** el umbral de velocidad de la formación; se ajusta con `carmenca_flow_check` y a mano.

## 8. D8 — Fases del mundo

**Qué se sabe.** Hay dos listas de cinco que no coinciden. La biblia §3.5 tiene cinco fases **narrativas**. [sectores.md](../../campaigns/01_pachacutec/documentation/mundo/sectores.md) §12 describe cinco **estados** del territorio: paz, noticia, guerra, posguerra y obra. En el código, `WorldState` guarda la fase como texto libre; arranca en `paz`, la misión la pasa a `guerra` al empezar Carmenca, y **ningún sistema la lee**: hoy cambiar de fase no cambia nada en el mundo.

**Propuesta de correspondencia:**

| Fase narrativa | Estado del mundo | Cuándo cambia |
|---|---|---|
| 1. La ciudad que se queda | `paz` → `noticia` | Al llegar la noticia de la partida de Viracocha, dentro de la misión actual; el punto exacto se fija en 4.2 |
| 2. Carmenca | `guerra` | Al empezar la defensa (como hoy) |
| 3. Los emisarios | `guerra` | No cambia: la ciudad ganó un día, no la guerra |
| 4. Xaquixaguana | `guerra` → `posguerra` | Al volver de la segunda batalla |
| Epílogo político | `posguerra` → `obra` | Con la borla |

**Recomendación:** aceptar la tabla y fijar dos reglas. Primera: los cinco estados son una lista cerrada en `WorldState`, no texto libre, para que un error de escritura falle en una prueba. Segunda: cada sector declara por datos qué props, NPC y rutinas activa en cada estado; el cambio se guarda y se ve, sin reconstruir el sector, como ya pide sectores.md §12.

**Consecuencia:** la fase 1 pasa a tener dos estados, y el cambio a `noticia` es el primer caso real del sistema; se construye en 4.2, no antes.

**Sin verificar:** nada; es una decisión de diseño.

## 9. D9 — Orden de producción

| Opción | A favor | En contra |
|---|---|---|
| **A. Arte al cierre de cada fase narrativa** (la de la ficha §5) | El presupuesto se mide con geometría real desde S1; cada fase se cierra jugable y vista; un error de la guía visual se paga una vez | El contenido de las fases 3 y 4 empieza más tarde |
| B. Todo el contenido en blockout y el arte al final | La campaña se juega entera antes; la historia se valida pronto | El mayor riesgo del presupuesto se descubre al final; meses sin nada que enseñar |
| C. Solo S1 con arte y el resto en blockout hasta el final | Valida la guía y el presupuesto pronto sin frenar el contenido | S2–S6 acumulan la deuda de arte; dos estilos conviven mucho tiempo |

**Recomendación: A**, con un atajo tomado de C: la guía visual y el arte de S1 van primero y solos (piloto de D3), y solo entonces se decide si las fases 3 y 4 se cierran con arte o se adelantan en blockout.

## 10. Hoja de respuesta

Respondida el 2026-12-21: «de acuerdo con todas».

| # | Recomendación del agente | Veredicto |
|---|---|---|
| D1 | Pirquero; madre y hermana menor; nombre a elegir entre Yauri, Quispe y Guaman, o el que digas, con ficha PCH-043 | Aceptada; nombre elegido el 2026-12-22: **Yauri** |
| D2 | «Xaquixaguana» en mapa y diario; ningún jefe chanca con nombre en pantalla; ficha PCH-044 para la segunda batalla | Aceptada |
| D3 | Guía de una página y piloto (una casa y un vecino) medido en el arrabal; tú aportas referencias | Aceptada |
| D4 | Terrain3D adoptado, condicionado a la medición del piloto; Cyclops retirado | Aceptada |
| D5 | 12 misiones principales (3/2/3/2/2), 15 secundarias y 12 encargos; se cronometra al cerrar la fase 1 | Aceptada |
| D6 | El agricultor; cae fuera de la vista y sin depender de la habilidad del jugador | Aceptada |
| D7 | Hacer en 4.1: guardado manual, puntero en diálogo y rumbo de la formación. Aplazar a 4.3: moral y aliados. Descartar: guardado en combate | Aceptada |
| D8 | Tabla de §8; estados como lista cerrada; activación por datos y por sector | Aceptada |
| D9 | Arte al cierre de cada fase; S1 primero como piloto | Aceptada |

**Dónde se aplica cada una:** D1, D5 y D8 en el bloque 4.2 (la [biblia](../09_biblia_narrativa.md) §3.3 y [docs/11](../11_diseno_de_mundo.md) §8.4 ya recogen oficio, familia y cifra); D2 en 4.5, con su ficha antes; D3 y D4 en el piloto de arte de 4.7, que incluye la retirada de Cyclops como tarea propia; D6 en 4.3; D7 en 4.1 y 4.3; D9 fija el orden de la [ficha](F4-produccion-campana-01.md) §5.

Las dos observaciones de la partida siguen abiertas: el texto de la molendera («de la acequia», cuando el punto es la pila del arrabal) y la distancia entre los vecinos de los encargos (160–290 m).

## 11. Detalle del bloque 4.1 — deuda jugable de la slice

D7 se aceptó como está, así que el detalle queda firme. Cada tarea es una rama y un PR. Ninguna toca arte ni añade contenido de campaña.

| # | Tarea | Qué cambia | Criterio de aceptación | Cómo se prueba |
|---|---|---|---|---|
| 4.1.1 | Raíz de guardado por prueba | Las 15 comprobaciones que usan `set_save_root` reciben una carpeta propia en lugar de compartir `user://test-saves` | Dos comprobaciones que guardan pueden ejecutarse a la vez sin pisarse | Ejecución en paralelo de dos de ellas; suite y CI en verde |
| 4.1.2 | Corral de la llacta | Las tres paredes de `llacta_blockout.gd` pasan a `TerrainWall`, con la entrada libre | Ninguna pared enterrada ni flotante; altura constante sobre el suelo | Prueba de alturas sobre el corral; `blockout_float_audit` sin flotantes |
| 4.1.3 | Catálogo del build en CI | Un paso de CI arranca el build exportado y comprueba que carga los 11 diálogos y los 31 POI | La carga del artefacto exportado deja de comprobarse a mano | Paso nuevo en `ci.yml`; falla si falta un `.tres.remap` |
| 4.1.4 | Perfiles Bajo y Medio | La escala de renderizado de Bajo (0,75) baja por debajo de la de Medio (0,68), o se intercambian | Bajo mide más FPS que Medio en la referencia y los dos cumplen su umbral | `measure_cusco` y `measure_battle` en los dos perfiles, tres pasadas |
| 4.1.5 | Navmesh local | Las casas del Cusco se tallan en el navmesh de S1; el de S2 se extiende hasta el campamento | Un NPC rodea una casa sin anclas con holgura; hay ruta hasta el campamento | `city_population_check` sin nadie dentro de una huella; ruta de navegación nueva hasta el campamento; hitch y carga de sector dentro de presupuesto |
| 4.1.6 | Guardado manual | «Guardar» en la pausa, fuera de combate y de secuencias; tres ranuras y el autoguardado; pantalla de carga con lugar, día y hora ([docs/11](../11_diseno_de_mundo.md) §10.1) | Se guarda en cualquier punto seguro y se carga en el mismo sitio, hora y estado | Ciclo guardar/cargar por ranura; intento de guardar en batalla rechazado con aviso; partida antigua sigue cargando |
| 4.1.7 | Puntero en el diálogo | El ratón se libera mientras hay opciones y se recaptura al cerrar | Las opciones se eligen con el ratón viendo el puntero; teclado y mando siguen igual | Comprobación de modo de ratón al abrir y cerrar; regresiones de pausa y diario del protocolo |
| 4.1.8 | Rumbo de la formación | Los aliados forman según el movimiento del jugador en marcha y conservan el último rumbo en reposo | Al caminar de espaldas el jugador no atraviesa los puestos; sin temblor | `carmenca_flow_check` con un tramo de retroceso; `test_allied_cluster` |

**Estado (2026-12-21):** 4.1.1 a 4.1.8 implementadas y probadas: el bloque 4.1 queda a falta de la revisión y el merge del responsable. En 4.1.8 el reposo conserva el último rumbo en vez de seguir la vista (confirmado por el responsable el 2026-12-22; bitácora). 4.1.5 destapó dos defectos anteriores: el enlace S5–S6 unía S6 consigo mismo y las búsquedas largas agotaban el límite de polígonos (bitácora). En 4.1.3 el paso de CI no arranca el binario exportado, como decía la tabla: la plantilla de exportación ignora `--script`, así que el editor abre el paquete del build.

**Orden propuesto:** 4.1.1 → 4.1.2 → 4.1.3 → 4.1.4 → 4.1.5 → 4.1.6 → 4.1.7 → 4.1.8. Las tres primeras no dependen de ninguna decisión; 4.1.4 y 4.1.5 necesitan la GPU de referencia libre de carga; las tres últimas dependen de D7.

**Persistencia.** Solo 4.1.6 cambia lo que se guarda: añade ranuras con ID estable (`manual_1`–`manual_3`) junto a la automática, sin tocar el formato de la partida. Su prueba incluye cargar una partida guardada antes del cambio.

**Presupuesto.** Ninguna tarea añade geometría salvo 4.1.2, que sustituye tres cajas por tres mallas. 4.1.5 puede subir el tiempo de carga de S1 y S2: se mide contra el límite de 150 ms.

**Fuera del bloque:** moral chanca, muerte de aliados y equilibrio (4.3); actividades de NPC (4.2); arte (4.7).

## 12. Siguiente paso

1. ~~El responsable rellena la hoja de §10~~ — hecho el 2026-12-21.
2. Bloque 4.1 en curso, en el orden de §11.
3. El responsable elige el nombre del protagonista y aporta referencias visuales para el piloto de arte.
4. Con eso se escribe el detalle del piloto (4.7). El [del bloque 4.2](F4-2-fase-1.md) se aprobó el 2026-12-22, sin esperar al nombre.
