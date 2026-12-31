# F4 · Bloque 4.3 — Fase 2 completa: Carmenca

**Estado:** **aprobado por el responsable el 2026-12-23** («de acuerdo con todas»: C1–C9); en curso desde el 2026-12-26 por encargo del responsable («Con Carmenca»), sin esperar a su partida cronometrada de la fase 1 (§9) · **Fecha:** 2026-12-23.
**Manda:** [ficha de F4](F4-produccion-campana-01.md) §3 (bloque 4.3) y las decisiones D5, D6, D7 y D8 de [F4-0-arranque.md](F4-0-arranque.md).
**Qué es:** el detalle que el bloque necesita antes de empezar. Las decisiones están en §2 y sus veredictos en §10.

## 1. Punto de partida

La batalla existe en versión de slice y no se bloquea: `carmenca_check`, `carmenca_flow_check` y `carmenca_alert_check` pasan. Leída, probada y medida el 2026-12-23, tiene seis problemas de diseño:

| # | Hoy | Por qué importa |
|---|---|---|
| 1 | **Se juega al revés.** El jugador sube y ataca el campamento chanca. El diario dice «Los chancas bajan por Carmenca» | Betanzos, Cieza y Sarmiento cuentan un ataque contra la ciudad (PCH-039), y la [biblia](../09_biblia_narrativa.md) §3.5, que «el arrabal aguanta» |
| 2 | **Los fosos no están en la batalla.** Quedan a unos 285–315 m del campamento | Cavarlos resta enemigos en una cuenta; nadie los ve funcionar |
| 3 | **El tercer y el cuarto foso no sirven.** El efecto se corta en dos | El jugador trabaja para nada y el juego no se lo dice |
| 4 | **Se gana sin jugar.** Con el jugador quieto, los seis aliados cierran las tres oleadas en 70 s sin fosos y en 50 s con dos o más | Lo que haga el jugador apenas cuenta |
| 5 | **Ganar no cambia nada.** La victoria cierra la misión y apaga los fuegos del campamento; el arrabal sigue igual | Falta el coste (D6) y falta el día siguiente |
| 6 | **Los cuatro fosos están juntos,** a 41 m como máximo unos de otros | La ficha de F4 pide cuatro entradas |

Cómo se midió el punto 4: una sonda sin versionar, con el jugador quieto a 8 m del estandarte y su salud normal. Cae dos veces sin fosos y una con dos, pero caer solo reinicia la oleada y los aliados acaban ganando.

Además, los chancas y los aliados son cápsulas, el campamento es de maqueta y la moral existe pero nunca baja (D7).

**Lo que sirve y se conserva:** el combate del jugador, el reparto de turnos de ataque, la formación de aliados, los fosos y su guardado, la manta y la vuelta tras la derrota.

## 2. Decisiones del responsable

### C1 — ¿Dónde se pelea?

| Opción | A favor | En contra |
|---|---|---|
| **A. En las entradas del arrabal,** y al final se persigue a los chancas hasta el campamento | Coincide con las crónicas y con la biblia; se defiende la casa, los fosos y las pircas que el jugador conoce; se aprovecha el arte aprobado | Hay que rehacer el recorrido de la batalla. El arrabal es el punto más lento del Cusco |
| B. En el campamento, como ahora | Barata: solo equilibrio y arte | Se queda todo lo de §1, puntos 1 y 2 |

**Recomendación: A.** El campamento se reaprovecha como último momento. Sarmiento cuenta una persecución de dos leguas; en el juego son unos 300 m.

### C2 — ¿Cómo se juegan las cuatro entradas?

**Recomendación: el jugador defiende dos; las otras dos se resuelven fuera de su vista.** Cuatro frentes a la vez no caben en el presupuesto ni se entienden desde el suelo. Las cuatro entradas son de Sarmiento; cuáles son en el terreno del juego es reconstrucción (R).

- **La víspera** se construye en las cuatro. Cada foso protege **su** entrada, sin tope.
- **El día** el jugador empieza en la del oeste, y a mitad de combate lo llaman a otra: la que quedó peor preparada.
- **Las otras dos** las sostienen Chanan Cury Coca y los vecinos. Lo que se preparó en ellas decide cuántos heridos hay después, no si se gana.

Los fosos se separan para que cada uno cierre un paso distinto. Las partidas antiguas conservan los que ya estén construidos, porque sus ID no cambian.

### C3 — ¿Los vecinos pueden caer?

**Recomendación: caen heridos y se retiran; no mueren.** Un vecino que recibe demasiado deja la línea y el jugador lo nota. Vuelve en el momento siguiente si alguien lo saca de allí. Después de la batalla se le ve herido en el barrio.

**Solo muere el agricultor,** como ya decidiste en D6: en otra entrada, fuera de la vista y sin depender de cómo juegues.

Alternativa: que mueran vecinos sin nombre. Pesa más, pero convierte la muerte en marcador de habilidad, que es lo que D6 quiso evitar.

### C4 — ¿Los chancas huyen?

**Recomendación: sí, y es la forma normal de ganar cada momento.** Los golpes, las caídas de compañeros y los fosos bajan la moral; el grupo se rompe y corre cuesta arriba. No hace falta matar a todos: la batalla dura menos, se entiende mejor y las tres crónicas hablan de huida. Quien huye no vuelve a atacar.

### C5 — ¿Cuánto debe costar?

**Recomendación:** tres metas que se comprueban con pruebas, y tu mano para lo demás.

1. Con el jugador quieto, la línea **no** gana.
2. Una persona que juega por primera vez cae entre cero y dos veces.
3. La batalla completa dura entre 10 y 15 minutos.

Caer reinicia el momento, no la batalla, y los fosos y vecinos siguen como estaban. No se añade selector de dificultad; si hace falta, va con la accesibilidad en 4.8.

### C6 — ¿Qué hace un pirquero en una batalla?

**Recomendación: tapar la brecha.** En la pausa entre momentos, Yauri puede repetir su oficio y cerrar el paso con piedra, llevar piedras a los honderos o sacar a un herido. Tiene tiempo para **dos de las tres cosas**, y cada una se nota en el momento siguiente.

No propongo pasar la batalla entera sin pelear: exige un segundo diseño completo.

### C7 — ¿Estas dos misiones?

D5 fijó dos misiones para esta fase; están en §3. La trama es ficción (N) sobre lo que cuentan las crónicas: es canon y lo decides tú.

### C8 — ¿Aparece Cusi Yupanqui?

La biblia dice que dirige la defensa, y todavía no se le ha visto. **Recomendación: que aparezca en la víspera, con sus tres capitanes, y hable al barrio entero, no a Yauri.** Se le ve también de lejos durante el combate. Es un joven de la edad del jugador, según Sarmiento. Necesita un modelo nuevo; su aspecto es reconstrucción (PCH-001).

Alternativa barata: que solo se hable de él hasta la fase 3.

### C9 — ¿Qué se enseña y qué no?

- **El estandarte.** Tomarlo cierra hoy la batalla y **no tiene fuente en nuestro registro**. Recomendación: cambiarlo por algo que sí la tiene, la huida, y terminar al llegar al campamento vacío. Si prefieres conservarlo, queda declarado como ficción.
- **Los cuerpos.** Cieza cuenta que los vencedores desollaron y rellenaron cuerpos chancas. Recomendación: no mostrarlo; citarlo en la Memoria como lo que narra Cieza.
- **El jefe chanca.** Betanzos lo da por preso y muerto ese día; Cieza lo hace escapar. Recomendación: que nadie lo vea caer y que los vecinos cuenten versiones distintas.

## 3. Las dos misiones principales

Antes de programar cada una se escribe su ficha con la [plantilla](../10_plantilla_guion_de_escena.md).

### M04 — La víspera · estado `guerra`

- **Contexto:** los fuegos de Carmenca llevan noches encendidos. Mañana bajan. Cusi Yupanqui habla en la plaza del arrabal (C8).
- **Conflicto:** hay cuatro entradas y no llegan las manos ni la luz del día para las cuatro.
- **Lo que se hace:** abrir y tapar fosos, levantar una pirca, avisar a los vecinos, despedirse en casa.
- **Decisión:** a quién se manda a cada entrada. Entre ellos está el agricultor, que pide quedarse en la de su chacra. **Digas lo que digas, muere;** cambia lo que se recuerda de esa conversación.
- **Consecuencia:** cuatro entradas mejor o peor preparadas, a la vista antes de dormir. Dormir empieza el día.

**Riesgo de esta decisión:** si el jugador cree que lo mató él, parecerá un castigo. Los textos posteriores dicen que fue él quien quiso estar allí.

### M05 — Carmenca · estado `guerra`

Secuencia controlada, de la mañana al mediodía (Betanzos).

| Momento | Lugar | Qué pasa | Cómo acaba |
|---|---|---|---|
| 1. La bajada | Entrada del oeste | Se los ve bajar. Honda desde la pirca; los fosos frenan a los primeros | El grupo se rompe y retrocede |
| Pausa | Arrabal | Dos de tres: tapar, llevar piedra, sacar a un herido (C6) | Llaman desde otra entrada |
| 2. La entrada que cede | La peor preparada | Se pelea entre las casas; los vecinos retroceden y Chanan Cury Coca aguanta | El arrabal resiste |
| 3. La cuesta | Camino a Carmenca | Los chancas huyen y se los sigue hasta el campamento | Campamento vacío; silencio |
| Vuelta | Arrabal | Se recuenta a la gente. Falta el agricultor | Fin de la fase 2 |

- ~~**Decisión:** en la cuesta, perseguir o volver con los heridos.~~ Retirada por el responsable el 2026-12-30 ([A4](F4-3-8-dia-siguiente.md)).
- **Límites:** como mucho 8 chancas y 6 vecinos a la vez, como hoy. No se muestran cifras de ejército.

## 4. El arrabal después del asalto

El estado del mundo sigue en `guerra` hasta la segunda batalla (D8). El cambio lo marca una condición nueva, «después de Carmenca», igual que hoy existe la de la partida.

| Qué cambia | Cómo se ve |
|---|---|
| El agricultor falta | Su puesto en la puerta sur y en el mercado, vacío; su chacra, sin regar; quien habla de él recuerda cómo acabó la disputa del agua |
| Heridos | Los que cayeron, sentados en los patios unos días |
| Fosos y pircas | Rotos donde se peleó; se pueden arreglar |
| Conversaciones | Madre, hermana si está, Chanan y vecinos; el reproche a quien calló en M02, pendiente desde 4.2 |
| Camino del oeste | Abierto: deja paso a la fase 3 |

**Contenido no principal,** según [docs/11](../11_diseno_de_mundo.md) §8.4:

| Tipo | Propuesta |
|---|---|
| Secundaria `s02_turno` | **El turno que queda libre.** El agua del agricultor: quién riega su chacra. Depende de cómo se resolvió `s01_agua` |
| Secundaria `s02_reproche` | **Lo que no dijiste.** Una familia pide cuentas por la noticia de M02. Si se contó a todos, la conversación es otra: quién se fue por ello |
| Encargo | Agua para los heridos, una vez al día |
| Acontecimientos | La bajada al amanecer; la primera noche sin fuegos en Carmenca |
| POI (3) | Entrada del oeste, campamento abandonado y chacra del agricultor. Hoy ningún POI de S1 o S2 se abre en esta fase |

La chacra del agricultor solo existía en los diálogos. Desde 4.3.2 está junto al vado del camino principal, que es la entrada que defiende ([PCH-067](../../campaigns/01_pachacutec/documentation/registro_historico.md)).

## 5. Lugares, arte y presupuesto

| Sector | Función en el bloque | Arte que entra |
|---|---|---|
| S1, arrabal | Batalla y día siguiente | Entradas, daños y heridos. Las casas ya están |
| S2, tramo de Carmenca | Bajada, cuesta y campamento | Tiendas, camino y mirador |
| S2, resto | No se toca | Terrazas, vado y corrales se visten con la fase 3, que es cuando se cruzan |

**Personajes nuevos:** guerrero chanca con dos o tres variantes, Cusi Yupanqui y sus capitanes. Los vecinos de la línea son los del barrio, con su cara. Los modelos salen del generador actual, sin descargas; la ropa chanca es reconstrucción sobre PCH-003, PCH-024 y PCH-030.

**Medido el 2026-12-23,** Medio, 1080p:

| Caso | FPS | Draw calls |
|---|---|---|
| Batalla actual en el campamento, 8 chancas y 6 aliados, todos cápsulas | 65,6 | 156 |
| Cusco en `guerra`, sin batalla, media de once puntos | 64,0 | 275 en el peor punto |
| De ellos, el arrabal | unos 55 (18,3 ms) | 201 |

Con Chrome abierto. La primera fila se midió además con otras pruebas en marcha: puede ser algo pesimista.

**Este es el riesgo principal del bloque.** El arrabal ya baja de 60 FPS sin batalla, y C1 mete allí catorce personajes. Por eso la primera tarea es una prueba con números, antes de escribir contenido. El margen que se esperaba de poner a cubierto a los vecinos resultó ser de 0,2–0,3 ms.

**Medido el 2026-12-26 (4.3.1):** con batalla, 60,5 FPS en la entrada y 60,9 entre las casas en Medio; 68,5 y 69,0 en Bajo. **C1 es viable en FPS, sin margen**: 54–56 en la peor dirección. Los triángulos llegan a 1,71 M, por encima de los 1,2 M generales; el responsable admite **hasta 1,8 M solo durante la batalla** (2026-12-26). Con el mapa en pantalla (2026-12-27), la entrada queda en 59,9 FPS, una décima bajo el objetivo. [Tablas](../08_entorno_y_rendimiento.md).

**Límites:** los de la [ficha de F4](F4-produccion-campana-01.md) §6, con 60 FPS en Medio también en el peor momento de la batalla.

## 6. Tareas

Cada una es una rama y un PR.

| # | Tarea | Criterio de aceptación | Cómo se prueba |
|---|---|---|---|
| 4.3.1 | **Prueba de rendimiento:** 14 personajes con modelo peleando en la entrada del oeste | ≥ 60 FPS en Medio y ≥ 30 en Bajo. **Si no llega, se para y se decide contigo** | Medición nueva, tres pasadas. **Hecha:** cumple, con 1,8 M de triángulos admitidos en batalla |
| 4.3.2 | Cuatro entradas y fosos separados | Cada foso cierra un paso; partida antigua sin perder obras | `defense_works_check`; rutas de vecinos. **Hecha** (2026-12-27): oeste, noroeste, noreste y vado; [imagen](../../campaigns/01_pachacutec/documentation/img/entradas/entradas.jpg) |
| 4.3.3 | Moral y huida | Un grupo se rompe y huye; nadie se queda atascado | Pruebas de moral; recorrido de huida. **Hecha** (2026-12-27): `test_group_morale` y `chanca_flee_check` |
| 4.3.4 | Vecinos que caen heridos | Se retiran y vuelven; con el jugador quieto la línea no gana | `carmenca_flow_check` con su criterio invertido. **Hecha** (2026-12-27): el criterio va aparte, en `carmenca_line_check` |
| 4.3.5 | Batalla por momentos, descrita en datos | Los tres momentos y la derrota se juegan enteros; `carmenca_battle.gd` se reparte, porque ya tiene 400 líneas | `carmenca_check` rehecho. **Hecha** (2026-12-27), sin tu prueba. Cede la peor preparada entre noroeste y noreste. Falta Chanan Cury Coca en la pelea |
| 4.3.6 | La pausa y el oficio | Cada acción se nota en el momento siguiente | `pause_check`: cada pareja de acciones, y ninguna. **Hecha** (2026-12-28), sin tu prueba |
| 4.3.7 | M04, la víspera | Se juega sin marcador; las cuatro entradas se leen antes de dormir | Recorrido; guardar y cargar a media víspera. **Reglas** (4.3.7a) **y gente** (4.3.7b) **hechas** el 2026-12-30; faltan la prueba humana; el discurso va a unos 50 FPS en Medio, **aceptado** por el responsable: [detalle](F4-3-7-vispera.md) |
| 4.3.8 | El coste y el día siguiente | El agricultor falta en todas partes; los textos cubren los tres finales del agua | Recorrido por desenlace; carga posterior. **Guion aprobado** (A1–A6) y **hecha** en dos partes, la ausencia (4.3.8a) y el barrio (4.3.8b), el 2026-12-30, sin prueba humana: [detalle](F4-3-8-dia-siguiente.md) |
| 4.3.9 | Secundarias, encargo, acontecimientos y POI | Cada desenlace deja huella visible y guardada | Recorrido por desenlace. **Guion aprobado** (T1–T8) y **hecha en tres partes**, el turno y los fosos (4.3.9a), el reproche (4.3.9b) y el encargo, los avisos y los lugares (4.3.9c), el 2026-12-30, sin prueba humana: [detalle](F4-3-9-secundarias.md) |
| 4.3.10 | Personajes chancas, Cusi Yupanqui y campamento | Aprobados por ti en imagen | Capturas fijas; medición. [Propuesta](F4-3-10-arte.md) **aprobada** (M1–M8) el 2026-12-31 |
| 4.3.11 | Memoria y fichas históricas | Todo el contenido nuevo con ID, texto y clasificación | `test_phase_content`; enlaces |
| 4.3.12 | Equilibrio, medición y cierre | Criterio de paso de §8 | `measure_battle` en el arrabal; tu partida |

**Margen de la batalla (decisión del responsable, 2026-12-27):** se gana dentro de este bloque, en el arrabal y no en el mapa. Hoy la entrada va a 59,9 FPS en Medio con el mapa y la memoria de vídeo a 249 MB de 250. Por eso hay que hacer sitio antes de añadir el arte de 4.3.10, y 4.3.12 no se cierra sin ≥ 60 FPS en Medio con el mapa en pantalla y ≤ 250 MB.

**Orden:** 4.3.1 decide si C1 es viable. Después, 4.3.2 a 4.3.6 dejan la batalla jugable en maqueta y **la pruebas tú antes de seguir**: si no divierte, no se viste. Luego, historia (4.3.7 a 4.3.9) y arte (4.3.10).

## 7. Persistencia

| Qué se guarda | Dónde |
|---|---|
| Obras de las cuatro entradas | Cambios de `WorldState`, con los ID actuales `defensa_1` a `defensa_4` |
| Reparto de vecinos y conversación con el agricultor | Banderas `m04_*` |
| Victoria | `m01_victoria`, que ya existe y no se renombra |
| Heridos, daños y perseguir o volver | Banderas y cambios `m05_*` |
| Secundarias | `s02_turno`, `s02_reproche` |

**La batalla no se guarda a medias** (D7). Se guarda sola al dormir la víspera y al ganar.

**Partidas antiguas.** Hoy `m04` es la batalla y pasaría a ser la víspera. La migración lleva a quien esté en Carmenca al comienzo de la víspera, y da por hechas las dos misiones a quien ya ganó, con el agricultor caído y sin conversación previa. Los textos tienen que admitir ese caso.

## 8. Criterio de paso

- [ ] La batalla se completa sin bloqueos y sin marcadores.
- [ ] Con el jugador quieto no se gana.
- [ ] Cada foso construido se ve actuar en su entrada.
- [ ] La ausencia del agricultor se nota en el barrio sin abrir el diario.
- [ ] Se guarda y se carga antes y después; una partida de la fase 1 sigue cargando.
- [ ] Rendimiento dentro de presupuesto en el peor momento, medido.
- [ ] Todo el contenido nuevo, clasificado.
- [ ] **Sensación de combate aprobada por el responsable.**

## 9. Riesgos y límites

| Riesgo | Mitigación |
|---|---|
| El arrabal no aguanta la batalla a 60 FPS | 4.3.1 va primero. Salidas: menos personajes a la vez, pelear en el borde exterior o volver a C1-B |
| La batalla se alarga o confunde | Prueba humana en maqueta antes del arte |
| Los personajes se atascan entre casas y pircas | Los momentos usan pasos ya recorridos por vecinos; recorridos de atasco como los de hoy |
| Las variantes de texto se multiplican | Tres decisiones con huella larga como máximo: agricultor, perseguir o volver, y reproche |
| Tu partida de la fase 1 cambia algo de esto | El bloque no empieza hasta que la hayas jugado |

**Si no cabe,** se recorta en este orden: la decisión de la cuesta, `s02_reproche`, las variantes de guerrero, la pausa (de tres acciones a dos). No se recortan las cuatro entradas, el coste ni la migración.

**Fuera del bloque:** los emisarios (4.4), el resto de S2, el sonido de la batalla (audio de 4.7), un selector de dificultad y cualquier arma nueva.

**Sin verificar:** la duración, el rendimiento en el arrabal y la sensación. No se ha buscado ninguna fuente nueva para esta propuesta; se apoya en las fichas del [registro](../../campaigns/01_pachacutec/documentation/registro_historico.md).

## 10. Hoja de respuesta

| # | Recomendación del agente | Veredicto |
|---|---|---|
| C1 | Se defiende el arrabal; el campamento es el final | Aceptada |
| C2 | Cuatro entradas; el jugador pelea en dos | Aceptada |
| C3 | Los vecinos caen heridos; solo muere el agricultor | Aceptada |
| C4 | Los chancas se rompen y huyen | Aceptada |
| C5 | Quieto no se gana; de cero a dos caídas; 10–15 minutos | Aceptada |
| C6 | En la pausa, dos de tres: tapar, llevar piedra o sacar a un herido | Aceptada |
| C7 | M04 «La víspera» y M05 «Carmenca» | Aceptada |
| C8 | Cusi Yupanqui habla al barrio en la víspera | Aceptada |
| C9 | Sin estandarte; los cuerpos, solo en la Memoria; el jefe chanca, en versiones | Aceptada |

Respondida el 2026-12-23.
