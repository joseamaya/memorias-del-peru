# F4 · Bloque 4.2 — Fase 1 completa: La ciudad que se queda

**Estado:** **aprobado por el responsable el 2026-12-22** («de acuerdo con todas»: E1–E5); falta el nombre del protagonista (E6) · **Fecha:** 2026-12-22.
**Manda:** [ficha de F4](F4-produccion-campana-01.md) §3 (bloque 4.2) y las decisiones D1, D5 y D8 de [F4-0-arranque.md](F4-0-arranque.md).
**Qué es:** el detalle que el bloque necesita antes de empezar: qué se juega, qué se construye, en qué orden y cómo se prueba. Las decisiones están en §2 y sus veredictos en §10.

## 1. Punto de partida

La fase 1 existe hoy en versión de slice. Lo que hay y lo que falta, leído del código el 2026-12-22:

| Pieza | Hoy | Falta para la fase completa |
|---|---|---|
| Misiones principales | Una (`m01`) de tres etapas; la tercera es Carmenca, que es fase 2 | Tres misiones de fase 1 (D5) y separar Carmenca |
| Secundarias | Dos: el turno del agua y la manta | Dos más |
| Encargos | Agua, lana y maíz, dentro de `m01` y de una sola vez | Seis, fuera de la misión y repetibles con límite |
| Acontecimientos | Uno: la columna de la partida | Dos más |
| Población | 24 NPC, 8 con nombre, **definidos en código** (`city_population.gd`) | 30–40 ([sectores.md](../../campaigns/01_pachacutec/documentation/mundo/sectores.md) §1), en recursos |
| Actividades | Cada franja del horario declara una actividad, pero **ningún sistema del juego la lee**: el vecino llega a su ancla y se queda quieto | Que se les vea trabajar y conversar |
| Fases del mundo | `WorldState` guarda la fase como texto; ningún sistema la lee | `paz` → `noticia` con efecto visible (D8) |
| Protagonista | Una casa con lecho; nadie en ella | Madre, hermana y oficio de pirquero (D1) |

**Dos defectos encontrados al preparar este detalle:**

1. **POI-21 (casa de un ayllu) y POI-22 (depósito) no se pueden descubrir.** Su ficha los abre desde la fase 1 del mundo, y `DiscoveryService.world_stage` se queda siempre en 0: solo lo cambia una prueba. Se arregla con los estados del mundo (4.2.2). *(Precisión del 2026-12-22: eso basta para POI-22. POI-21 se descubre por misión, no por cercanía, y además necesita `s01_pirca`, en 4.2.9.)*
2. **La nota de 4.1.5 decía que los vecinos no usan el navmesh, y es falso.** `NpcDirector` pide cada ruta a `NavigationServer3D`. Con las casas recortadas, los 110 trayectos posibles entre las once anclas del Cusco llegan a su destino y ninguno cruza una casa (sonda del 2026-12-22, sin versionar). Rodear casas **no** es trabajo de este bloque; queda corregido en la [bitácora](../bitacora.md).

## 2. Decisiones del responsable

### E1 — ¿Contenido antes que el piloto de arte?

La ficha de F4 §5 pone el piloto de arte de S1 (4.7) **antes** de 4.2. El piloto espera tus referencias visuales (D3) y 4.2 no.

**Recomendación: empezar 4.2 en blockout y meter el piloto cuando lleguen las referencias.** Las cuatro primeras tareas son datos y sistemas, sin geometría. **Coste:** si el piloto obliga a cambiar el tamaño de las casas, se rehacen anclas y puntos de misión. Para acotarlo, el piloto entra como tarde antes de cerrar el bloque.

### E2 — ¿Estas tres misiones?

Están en §3. La trama es ficción (N) sobre lo que cuentan las crónicas: es canon y lo decides tú. Puedes aceptar, cambiar o descartar cada una por separado.

### E3 — ¿La hermana puede marcharse?

En la tercera misión el jugador decide si su hermana menor se va con la columna o se queda en el arrabal.

- **A favor:** la partida de Viracocha deja de ser algo que se mira; es la decisión de la fase 1 que más se puede notar después (casa con una persona menos en las fases 2 y 3, reencuentro en el epílogo).
- **En contra:** hay que escribir y probar dos versiones de la casa en todas las fases siguientes.
- **Límite propuesto:** ninguna opción la mata ni es la «correcta». El coste de la campaña sigue siendo el agricultor (D6).

**Recomendación: sí.** Alternativa barata: la hermana se queda siempre y la decisión recae en un vecino.

### E4 — ¿Qué sistemas entran?

La ficha pide sistemas solo cuando una experiencia los necesita. **Recomendación: ninguno nuevo de los grandes.**

| Sistema | Propuesta |
|---|---|
| Inventario y trueque | **No.** Los encargos se resuelven con banderas, como hoy. El mercado se escucha, no se compra. Hay una clase `Inventory` en Core que la campaña no usa: se deja como está |
| Reputación | **Contadores en `WorldState`**, como `rep_molendera` y `rep_chacra`. Sin hoja de personaje |
| Clima | **No** |
| Habilidad de oficio | **No como sistema.** Ser pirquero se ve en lo que puede hacer (reparar muros), sin números |

### E5 — Las dos observaciones de tu partida

- **«Agua de la acequia» y el punto es la pila.** Recomendación: corregir el texto de la molendera a la pila del arrabal, sin mover nada.
- **Vecinos a 160–290 m.** Recomendación: no moverlos aún. Con seis encargos, el conjunto cambia; se decide con el cronómetro de la pasada humana (4.2.12).

### E6 — Nombre del protagonista

**Yauri**, elegido por el responsable el 2026-12-22 entre los tres candidatos de D1. No tiene fuente como nombre de persona en el Cusco del siglo XV: es ficción (N) y así consta en la ficha PCH-043.

## 3. Las tres misiones principales

Las tres cumplen la regla de [docs/11](../11_diseno_de_mundo.md) §8.2: contexto, conflicto, decisión y consecuencia. Antes de programar cada una se escribe su ficha de escena con la [plantilla](../10_plantilla_guion_de_escena.md).

### M01 — La mañana del arrabal · estado `paz`

- **Contexto:** un día corriente. El protagonista sale de su casa, donde están su madre y su hermana, y Chanan Cury Coca le pide lo de siempre: que el barrio tenga agua, lana y maíz.
- **Conflicto:** los tres encargos ya jugables y una pirca caída que es su trabajo reparar.
- **Decisión:** la del agua (secundaria ya hecha) y en qué orden reparte la mañana.
- **Consecuencia:** la pirca queda en pie y se guarda. Al completarla llega el mensajero.
- **Qué se reaprovecha:** la etapa 1 actual, casi entera.

### M02 — Lo que trae el camino · `paz` → `noticia`

- **Contexto:** el mensajero llega por el camino del oeste: hay gente armada en los cerros y no vienen refuerzos. Aquí cambia el estado del mundo.
- **Conflicto:** el barrio no se pone de acuerdo sobre creerlo. Unos ya hacen el atado; otros dicen que es miedo.
- **Lo que se hace:** recoger qué se dice en el mercado, la plaza y el Coricancha; subir al mirador de Carmenca y verlo con los propios ojos.
- **Decisión:** contar lo visto a todo el barrio o solo a Chanan Cury Coca.
- **Consecuencia:** si lo cuenta a todos, más vecinos se marchan en M03 y los que quedan están avisados; si calla, se quedan más y hay reproche después. La diferencia se ve en quién está en la calle.

### M03 — La partida · estado `noticia`

- **Contexto:** Viracocha deja la ciudad con su heredero y los suyos. Se ve la columna; **el inca no aparece como personaje**, porque el [expediente](../../campaigns/01_pachacutec/documentation/expediente_historico.md) §3 lo da como referido.
- **Conflicto:** los parientes de la madre se van y ofrecen llevarse a la hermana.
- **Decisión:** que la hermana se vaya o se quede (E3); y el «Me quedo» que ya existe.
- **Consecuencia:** casa distinta desde esa noche; casas cerradas en el arrabal. Al quedarse termina la fase 1 y se abre Carmenca.
- **Qué se reaprovecha:** la etapa 2 actual y `DepartureColumn`.

**Carmenca** pasa a ser la primera misión de la fase 2, sin cambios de juego; su contenido es del bloque 4.3.

## 4. Lo que no es historia principal

**Secundarias (4).** Dos hechas: el turno del agua y la manta de la defensa. Dos nuevas:

| ID | Historia | Lugar | Decisión y consecuencia |
|---|---|---|---|
| `s01_pirca` | **La pirca entre dos casas.** Dos familias discuten por dónde pasa el muro caído; el protagonista es quien lo levanta | POI-21, casa de un ayllu | Por dónde lo levanta. El muro queda ahí en todas las fases, y una de las familias se marcha en M03 |
| `s01_deposito` | **La cuenta del depósito.** El principal quiere llevarse maíz antes de irse; el agricultor lo subió con sus manos | POI-22, depósito | Callar, avisar a Chanan o plantarse. Lo que quede se recuerda en la fase 2 |

**Encargos (6).** Agua, lana y maíz salen de la misión cuando esta termina y se pueden repetir; se añaden leña para la casa, piedra para una pirca y grano para la madre. **Límite:** uno de cada por día de juego. **Pago:** reciprocidad —una frase, un contador y, a veces, comida en casa—, no moneda.

**Acontecimientos (3).** La llegada del mensajero, la columna de la partida (hecha) y los fuegos de Carmenca vistos desde el arrabal la primera noche de `noticia`.

**POI (8).** Los que se abren en la fase: POI-17 a POI-22 en S1, y POI-09 (terrazas) y POI-31 (mirador) en S2. E24, «El mercado de rumores», entra en M02; E25, «La ofrenda del Coricancha», queda como descubrimiento con su entrada en la Memoria.

## 5. Ficha de S1 para este bloque

| Aspecto | `paz` | `noticia` |
|---|---|---|
| Función | Hogar y ciudad que trabaja | Ciudad que duda y se vacía |
| Mercado y talleres | Abiertos, con vecinos trabajando | Mercado a medias; corrillos |
| Camino del oeste | Libre | Vigilado por vecinos del barrio; se puede pasar |
| Casas | Abiertas | Las de quienes se van, cerradas tras M03 |
| NPC | 26: los 24 actuales, la madre y la hermana | Hasta 34 con los que llegan del oeste; menos tras M03 |
| Interiores | 4: los tres actuales y el de POI-21 | Los mismos |

**Presupuesto.** El de la [ficha de F4](F4-produccion-campana-01.md) §6. S1 mide 253 draw calls de 350: este bloque puede gastar **30 como máximo**, para no comerse el margen del arte. Interior nuevo ≤ 15. NPC dentro de 60 activos y 25 animados.

## 6. Tareas

Cada una es una rama y un PR. Ninguna añade arte.

| # | Tarea | Qué cambia | Criterio de aceptación | Cómo se prueba |
|---|---|---|---|---|
| 4.2.1 | Población por datos | Los 24 vecinos y las once anclas pasan de `city_population.gd` a recursos | Mismo comportamiento que hoy; añadir un vecino no toca código | `city_population_check` sin cambiar sus cifras; prueba de catálogo; carga en el build exportado |
| 4.2.2 | Estados del mundo | Lista cerrada de cinco estados; cada sector declara por datos qué NPC, rutinas y props activa; el estado llega a `NpcDirector` y a `DiscoveryService`; autoguardado al cambiar | Cambiar de estado se ve sin recargar el sector; un nombre mal escrito falla en una prueba; POI-22 se descubre al pasar y POI-21 queda abierto para su misión (4.2.9) | Prueba de estados; ciclo guardar/cargar en cada uno; `poi_discovery_check` jugando, sin forzar el valor |
| 4.2.3 | Misiones por datos | `MissionController` lleva varias misiones en orden; puntos de encargo y cambios de diálogo salen a recursos; `m01` se separa en M01, M03 y Carmenca | La slice se juega igual que hoy de principio a fin | `mission_check`, `mission_stage2_check` y `carmenca_flow_check`; **migración de una partida de 4.1 guardada en cada etapa** |
| 4.2.4 | La casa del protagonista | Madre y hermana con rutina y diálogo; nombre en el diario; ficha PCH-043 | Al volver a casa hay alguien, y dice algo distinto según el día y el estado | Rutina y diálogo por estado; ciclo guardar/cargar |
| 4.2.5 | Vecinos que trabajan y conversan | La actividad de cada franja se ve (postura o gesto de blockout); parejas que conversan; frases breves con límite de frecuencia | En un paseo de cinco minutos se ve trabajar y conversar; ninguna frase se repite seguida | Prueba de actividades y de frecuencia; `npc_lod_check` en presupuesto |
| 4.2.6 | M01 y el oficio | Reparar una pirca como acción persistente; texto de la pila (E5) | M01 completa sin marcador; la pirca sigue en pie al cargar | Recorrido de M01; ciclo guardar/cargar a media misión |
| 4.2.7 | M02 y la noticia | Mensajero, rumores, mirador, decisión; fuegos de noche | Las dos opciones se juegan y dejan una calle distinta | Recorrido por cada opción |
| 4.2.8 | M03 y la partida | Decisión de la hermana, casas cerradas, cierre de fase | Las dos opciones se juegan; la casa cambia y se conserva | Recorrido por cada opción; carga después de la partida |
| 4.2.9 | Secundarias nuevas | Primero, la ficha histórica del depósito (§9); después, `s01_pirca` y `s01_deposito`, con el interior de POI-21 | Cada desenlace deja huella visible y guardada | Recorrido por desenlace |
| 4.2.10 | Encargos | Los seis, repetibles una vez al día | Se pueden ignorar; nunca bloquean la historia | Prueba de límite diario y de reinicio al dormir |
| 4.2.11 | Memoria y clasificación | Entradas del diario de la fase; fichas históricas que falten | 100 % del contenido nuevo con ID, texto y clasificación | Prueba de catálogo; enlaces |
| 4.2.12 | Cierre de la fase | Medición, pasada humana **cronometrada** y protocolo | Criterio de paso de §8 | `measure_cusco` en Bajo y Medio; tu partida |

**Estado (2026-12-22):** 4.2.1 a 4.2.11 implementadas y probadas. En 4.2.12 están hechos el recorte de dibujo, la medición y el [protocolo](../../campaigns/01_pachacutec/documentation/prueba_fase_1.md); faltan la pasada humana y repetir los FPS con el equipo libre. La noticia se abre con la llegada del mensajero.

**Orden:** 4.2.1 → 4.2.2 → 4.2.3 y después el contenido. 4.2.8 necesita a la hermana de 4.2.4. 4.2.5 se puede intercalar.

## 7. Persistencia

| Qué se guarda | Dónde | ID |
|---|---|---|
| Estado del mundo | `WorldState`, campo `phase` que ya existe | `paz`, `noticia`, `guerra`, `posguerra`, `obra` |
| Misión y etapa | Banderas | Una por misión, con el patrón de `m01_etapa` |
| Decisiones | Banderas | `m02_aviso`, `m03_hermana`, `s01_pirca`, `s01_deposito` |
| Pircas reparadas | Cambios físicos de `WorldState` | Uno por muro |
| Encargos del día | Bandera con el número de día, bandera de carga y cambio de `WorldState` con el total | `encargo_*` |

**Partidas antiguas.** Separar `m01` cambia lo que significa `m01_etapa`. 4.2.3 sube la versión del guardado y convierte: etapa 1 → M01; etapa 2 → M03; etapa 3 → Carmenca. Quien cargue en las dos últimas no juega M02: se da por hecha, sin decisión tomada, y los textos posteriores tienen que admitir ese caso.

## 8. Criterio de paso

- [ ] La fase 1 se juega entera sin marcadores, de despertar a «Me quedo».
- [ ] Cada decisión de M02, M03 y las secundarias se ve en la calle, no solo en el diario.
- [ ] Se guarda y se carga en cualquier punto; una partida de 4.1 sigue cargando.
- [ ] S1 dentro de presupuesto en los dos estados. *Draw calls, primitivas y memoria, sí (296 como máximo); FPS, por repetir con el equipo libre.*
- [x] Todo el contenido nuevo clasificado (`test_phase_content`).
- [ ] Pasada humana cronometrada. **Con ese dato se revisa la cifra de 12 misiones** (D5) antes de producir las fases 3 y 4.

## 9. Riesgos y límites

| Riesgo | Mitigación |
|---|---|
| 4.2.3 rompe la slice al generalizar la misión | No añade contenido: su criterio es que todo siga igual |
| `region_world.gd` y `npc_director.gd` están en 399 líneas, con límite de 400 | Lo nuevo va en archivos propios; si hace falta, se extrae antes en su propio commit |
| Las decisiones multiplican variantes | Tres con huella larga como máximo: aviso, hermana y depósito |
| Vecinos que trabajan sin personajes animados quedan pobres | Gesto de blockout ahora; la animación es de 4.7 |

**Si no cabe,** se recorta en este orden: encargos de seis a cuatro, `s01_deposito`, frases breves de ambiente. No se recortan las tres misiones, los estados del mundo ni la migración.

**Fuera del bloque:** arte y audio (4.7), equilibrio y coste de Carmenca (4.3), mapa dibujado (4.8), inventario, clima y viaje rápido.

**Medido el 2026-12-22, mirando en las cuatro direcciones a 960 × 540:** el mercado llega a 419 draw calls y el arrabal a 352 **ya antes de este bloque**. La cifra oficial de 253 sale de una sola cámara fija. Hasta 4.2.8 el bloque suma como máximo 6 en el arrabal y 5 en el mercado, y 4 en la plaza; está dentro de sus 30, pero el sector supera los 350 en esos dos puntos. En las casas del este (POI-21) son 488 antes de `s01_pirca` y 495 después; junto al almacén, 524 sin los costales y 526 con ellos. Se resuelve en 4.2.12, antes del arte.

**Resuelto en 4.2.12:** el peor punto queda en 296 draw calls. Cifras y método en [docs/08](../08_entorno_y_rendimiento.md).

**Sin verificar:** la duración de la fase y que treinta y cuatro vecinos con actividad quepan en presupuesto.

**Hueco histórico:** el depósito del Cusco (POI-22) no tiene ficha en el [registro](../../campaigns/01_pachacutec/documentation/registro_historico.md). `s01_deposito` no se escribe hasta tenerla; si no aparece fuente, la secundaria cambia de lugar o se recorta.

**Fuente encontrada (2026-12-22), y contradice la premisa:** en Betanzos los primeros depósitos públicos son **posteriores** a la guerra, y la secundaria ocurre antes. Está en la ficha propuesta PCH-050. **Decisión del responsable (2026-12-22):** es el almacén del ayllu (R). Cambia el nombre del POI-22 y del encargo del maíz; los depósitos del Inca quedan para la fase `obra`.

## 10. Hoja de respuesta

| # | Recomendación del agente | Veredicto |
|---|---|---|
| E1 | Empezar 4.2 en blockout; el piloto de arte entra cuando haya referencias | Aceptada |
| E2 | M01 «La mañana del arrabal», M02 «Lo que trae el camino», M03 «La partida» | Aceptada |
| E3 | La hermana puede marcharse o quedarse; ninguna opción la mata | Aceptada |
| E4 | Sin inventario, trueque, clima ni hoja de personaje en este bloque | Aceptada |
| E5 | Corregir el texto a la pila; no mover vecinos hasta cronometrar | Aceptada |
| E6 | Nombre del protagonista: Yauri, Quispe, Guaman u otro | **Yauri** |

Respondida el 2026-12-22.
