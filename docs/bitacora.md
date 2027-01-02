# Bitácora de cambios

Registro cronológico de los cambios y decisiones del desarrollo. Una fila por entrega, con la fecha; el commit se localiza con `git log` o en el PR.

La bitácora **no es una fuente de verdad**: no crea reglas ni prevalece sobre `docs/00`–`09` ni `AGENTS.md` ([AGENTS.md](../AGENTS.md) §3). Conserva el porqué de lo que se hizo.

Una decisión relevante se anota con su motivación, las alternativas consideradas y sus consecuencias. Los ADR se retiraron el 2026-11-14; su registro histórico vive aquí.

## 2026-12-31 — 4.3.10a: la muestra del arte de Carmenca

**Qué hay:** un guerrero chanca, Cusi Yupanqui, una tienda, una porra y un escudo ([imagen](../campaigns/01_pachacutec/documentation/img/carmenca_arte/muestra.jpg)). Están en el repositorio, pero **el juego no los usa** todavía. El responsable **aprobó su aspecto** ese mismo día; entran en 4.3.10b y 4.3.10c, después de su partida de la batalla (M8).

- **El chanca** se reconoce por las trenzas y los cordones que describe Cieza, la manta cruzada y el escudo. Se ve distinto de un vecino a 15 m.
- **Todo sale de los generadores del proyecto,** sin descargas. Las piezas nuevas están en `pch_chancas.py`.

**Fallo antiguo encontrado:** `torso_weights` reparte mal la ropa entre los huesos de la espalda y deja un escalón en el pecho. Se corrige solo en los modelos nuevos (`even_spine`). Rehacer a los doce vecinos cambiaría algo ya aprobado, así que lo decide el responsable.

**Herramienta:** se generó con Blender 5.3.1, no con la 5.3.0 que fija AGENTS. Un vecino regenerado sale con la misma geometría y el mismo color.

## 2026-12-31 — 4.3.10: propuesta para el arte de Carmenca

**Qué es:** un [plan](fases/F4-3-10-arte.md) para vestir a los chancas, a Cusi Yupanqui y el campamento, con ocho decisiones (M1–M8), **aprobadas por el responsable** ese mismo día. La muestra se hace ya; el resto espera a su partida de la batalla.

**Encontrado al prepararlo:**

- Los seis vecinos que pelean junto al jugador también son cápsulas. La ficha del bloque solo hablaba de los chancas; se propone incluirlos.
- Cieza de León, cap. XC, describe la ropa y el peinado de los chancas: es la primera descripción de su aspecto que tiene el proyecto. Es de un siglo después, así que usarla en 1438 es reconstrucción.
- No se ha encontrado ninguna fuente sobre sus tiendas.

**Medido:** 235 MB de vídeo en el peor punto de la batalla, igual que el 30. Quedan 15 y la propuesta usa unos 11. Los FPS de ese día no valen, porque el equipo estaba ocupado.

## 2026-12-30 — 4.3.9c: agua, polvo y una noche sin fuegos

**Qué cambia:** se completa la 4.3.9 ([imagen](../campaigns/01_pachacutec/documentation/img/dia_siguiente/lo_demas.jpg)).

- **Agua para los heridos:** un encargo más, que solo está mientras hay heridos. No los cura antes.
- **La bajada:** la mañana de la batalla hay polvo sobre la loma de Carmenca hasta que empieza la pelea.
- **La noche sin fuegos:** tres vecinos salen a la entrada del oeste, con Chanan. Solo la primera noche.
- **Tres lugares** que se descubren después de ganar: la entrada del oeste, el campamento vacío y la chacra del vado.

**Dos campos nuevos en los datos:** `required_flag` en los lugares y `needs` en los encargos. Vacíos, todo sigue como antes. Un lugar que espera su bandera tampoco da nombre a la partida guardada: si no, «El campamento vacío» se leería antes de la batalla.

**Medido** a 1920×1080, en Medio, el peor de ocho ángulos: 64 FPS sin el polvo y 63 con él; 60 la tarde de los heridos y 59 en la entrada del oeste de noche. Como mucho, 297 dibujos y 0,95 M de triángulos. Se midió sin sincronía vertical y con la máquina libre, así que no se compara con las cifras de 4.3.9a y 4.3.9b.

## 2026-12-30 — 4.3.9b: el anciano pide cuentas

**Qué cambia:** desde el día siguiente a la batalla, y una vez oída la cuenta de Chanan, el anciano del ayllu espera a Yauri en el arrabal, con ella y su nieto delante ([imagen](../campaigns/01_pachacutec/documentation/img/dia_siguiente/el_reproche.jpg)). Pregunta por qué se calló la noticia o, si se contó, si se volvería a contar.

- **Seis respuestas,** tres por cada caso. Cambian dónde están los dos y lo que dicen: se quedan en el arrabal, el anciano deja de contestar, se lleva al muchacho a su ayllu o espera a su hijo por las tardes en el camino del oeste.
- **Por datos:** dos condiciones nuevas del mundo, `reproche` (la respuesta) y `abuelo` (dónde están). El código solo escribe la Memoria (`ElderReproach`).
- **Partidas sin decisión en M02:** no hay reproche.

**Medido** en la plaza del arrabal a 1920×1080, en Medio, el peor de ocho ángulos: 52 FPS con los tres esperando y 54 después; 245 dibujos y 0,80 M de triángulos. Sigue por debajo de los 60 FPS, como antes.

**Visto y sin tocar:** la gente que abandona la ciudad al final de M03 sigue siendo de figuras lisas, sin modelo (`DepartureColumn`). No tiene tarea asignada.

## 2026-12-30 — 4.3.9a: quién riega la chacra

**Qué cambia:** Chanan pide desde el día siguiente que se pregunte quién regaría la chacra del agricultor. Decide el jugador: la molendera, el vecino del vado o nadie ([imagen](../campaigns/01_pachacutec/documentation/img/dia_siguiente/el_turno.jpg)).

- **Se nota** en la chacra, que revive en dos días o sigue seca; en quién acarrea agua del río con un cántaro; en el batán vacío por las tardes si va ella, y en lo que dicen.
- **Las opciones** con el nombre de un vecino solo aparecen si se ha hablado con esa persona.
- **Los fosos hundidos** se vuelven a tapar de día, por hora y media. Se guarda como otro valor del mismo cambio (3): el guardado no cambia de versión.
- **Por datos:** tres condiciones nuevas del mundo, `turno`, `turno_molendera` y `turno_vecino`. El código solo lleva el diario, el día de la decisión y cuánto revive la chacra (`FarmTurn`).

**Por qué se riega en la entrada y no en los surcos:** un acarreo va en línea recta y el cerco se abre por un solo lado. Meterlo dentro pedía otro sistema de rutas para dos vecinos.

**Medido** en el vado a 1920×1080, en Medio, el peor de ocho ángulos, **con la máquina ocupada por otros programas**: 44 FPS sin decidir, 44 si riega ella y 46 si riega él; 241 dibujos y 1,02 M de triángulos. Añadir el acarreo no cambia nada apreciable, pero sigue por debajo de los 60 FPS, como antes de esta tarea.

**Partidas ganadas antes de este cambio:** Chanan lo pide igual, aunque ya hayan pasado días.

**Pendiente:** al empezar la fase 3, el turno sin decidir contará como descanso. Lo aplica 4.4.

## 2026-12-30 — 4.3.9: guion aprobado de lo que queda por decidir

**Qué es:** el [guion](fases/F4-3-9-secundarias.md) de las dos secundarias, el encargo, los dos acontecimientos y los tres lugares que el bloque 4.3 ya tenía aprobados. Ocho decisiones, T1 a T8, **aprobadas por el responsable** el mismo día. No hay código.

**Encontrado al contrastarlo**
- La acequia pasa a unos 75 m de la chacra del vado; el río, a unos 10. Se regará a cántaros.
- Un lugar solo sabe de fases del mundo, así que no puede abrirse «después de la batalla», y un encargo no puede caducar. Hacen falta dos campos nuevos en los datos.
- La batalla no rompe ninguna pirca. Queda por reparar solo lo que sí se rompe, los fosos.
- Que Chanan Cury Coca pelee en la segunda entrada seguía sin tarea. Se propone para 4.3.12.

## 2026-12-30 — 4.3.8b: el barrio después de Carmenca

**Qué cambia:** la batalla deja marcas que se ven sin abrir el diario ([imagen](../campaigns/01_pachacutec/documentation/img/dia_siguiente/el_barrio.jpg)).

- **Heridos:** de uno a cuatro vecinos, tres días de rodillas junto a las casas. Uno siempre, uno por cada otra entrada sin foso y uno si la pausa acabó con alguien sin levantar.
- **Fosos hundidos:** los que estaban hechos en las dos entradas donde se peleó. Se guarda como otro valor del mismo cambio (2), así que el guardado no cambia de versión.
- **La chacra** se apaga el segundo día y queda pajiza el cuarto. El color sale del sombreador común (`wither`), sin otro modelo.
- **La madre, la hermana y la calle** hablan de lo que ha pasado. Nadie prepara ya la batalla.

**Por qué los heridos son esos cuatro vecinos:** ninguno tiene encargos ni monta guardia, y los cuatro estaban en la plaza la víspera.

**Partidas ganadas antes de este cambio:** hay un herido y los fosos quedan como estaban, porque no consta dónde se peleó.

**Medido** a 1920×1080 en la GPU de referencia, peor de ocho direcciones, antes y después de ganar:

| Sitio | FPS antes | FPS después | Dibujos después | Triángulos después |
|---|---|---|---|---|
| Plaza del arrabal | 44 | 47 | 251 | 0,87 M |
| Entrada del oeste | 46 | 46 | 277 | 0,94 M |
| Vado | 42 | 44 | 233 | 0,99 M |

El cambio no empeora nada, pero **el arrabal no llega a los 60 FPS** en esta medición, tampoco antes de la batalla. No se ha buscado la causa.

**Descartado:** teñir la chacra multiplicando el color. El verde pasaba a naranja vivo.

## 2026-12-30 — 4.3.8a: falta el agricultor

**Qué cambia:** al ganar Carmenca, el agricultor deja de estar. Chanan cuenta a los suyos en la entrada del oeste y con eso acaba M05. En su chacra quedan el vecino que peleó a su lado y la chaquitaclla clavada en el surco ([imagen](../campaigns/01_pachacutec/documentation/img/dia_siguiente/la_ausencia.jpg)).

- **La ausencia es del vecino, no de su horario.** `NpcDefinition.gone_key` nombra una condición del mundo; mientras no sea cero, no está en ninguna hora, fase ni partida cargada.
- **La molendera** lo recuerda según cómo acabó el agua, y **Yauri**, ante la herramienta, según lo que le dijo la víspera.
- **El turno del agua sin decidir** se cierra en el diario, sin decisión.
- **La Memoria** guarda lo que costó la batalla.

**Partidas ganadas antes de este cambio:** M05 sigue cerrada, el agricultor falta desde que se carga y Chanan hace la cuenta la próxima vez que se le hable. No cambia la versión del guardado.

**Lo que se corrigió por el camino**
- Chanan recitaba los fosos después de ganar.
- Una misión terminada con menos etapas de las que tiene hoy se retomaba en la primera. Ahora cuenta como acabada entera.

## 2026-12-30 — 4.3.8: guion del día siguiente

**Encargo del responsable:** redactar el guion de la 4.3.8. La prueba humana de la batalla **sigue pendiente**.

**Qué se propone:** el [guion](fases/F4-3-8-dia-siguiente.md), sin código todavía. Chanan cuenta a los suyos, el vado sin el agricultor, los heridos y lo que cada uno recuerda. Seis decisiones (A1–A6), **aceptadas todas** por el responsable ese mismo día.

**Lo que se encontró al prepararlo**
- Tras ganar, el agricultor recupera su rutina y Chanan sigue recitando los fosos de la víspera.
- El turno del agua puede llegar a la batalla sin decidir: los finales son cuatro, no tres.
- La decisión de la cuesta (perseguir o volver) no se llegó a hacer. Se quita.
- El registro no tiene fuentes sobre cómo se velaba o enterraba a un vecino. El guion no muestra ningún rito.

## 2026-12-30 — 4.3.7b: la gente de la víspera

**Qué cambia:** Cusi Yupanqui habla en la plaza del arrabal, de 10:00 a 15:00, ante un corro de trece vecinos y con tres capitanes. Al acabar son al menos las dos y empieza la tarde. Sin oírlo no se cava ni llega la batalla; si se pierde, vuelve al día siguiente.

- **El agricultor** está en su chacra, junto al vado. Se guarda cuál de las tres respuestas le dio Yauri, para 4.3.8.
- **Los dos honderos** van a donde se les diga y tiran allí desde el principio. Se puede cambiar hasta dormir.
- **Chanan** hace el recuento de las cuatro entradas, una línea por cada una.
- **La despedida** con la madre y la hermana es opcional. No estaba escrita en el guion; el responsable aprobó sus textos ese mismo día.
- **Las entradas** tienen un capitán toda la tarde y más vecinos desde las 17:00. A las 18:00 ya es de noche y no se verían.
- **En la batalla, quien no pelea se mete en la casa más cercana.** El agricultor no.

**Decisiones de detalle**
- Fuera de sus horas, Cusi Yupanqui y los capitanes se alojan en una casa del arrabal: entran y salen andando, sin aparecer de golpe.
- Los horarios preguntan por el momento de la víspera (`vispera`) y por el sitio de los honderos (`honderos`). No hay código por vecino.
- Los honderos se suman a los dos que consiguen piedras en la pausa. Con los cuatro tirando y foso, el jugador quieto sigue perdiendo.
- Ganar la batalla y despertar el día de la batalla guardan ahora la partida.

**Rendimiento:** los vecinos se simplifican antes con la distancia (`lod_bias` 0,35). El discurso baja de 1,32 a 1,08 M de triángulos, pero **no llega a 60 FPS**, sino a unos 50: [medición](08_entorno_y_rendimiento.md). El responsable lo aceptó, solo para el discurso; la alternativa era reducir el corro.

## 2026-12-30 — 4.3.7a: las reglas de la víspera

**Qué cambia:** la noche antes de la batalla es una misión aparte. `m04` pasa a ser la víspera y la batalla, `m05`.

- **Luz para tres fosos.** Cada uno adelanta el reloj hora y media, sin pasar de las 20:00. El cuarto no se cava y dice por qué.
- **Dormir empieza la batalla.** El lecho avisa la primera vez y duerme la segunda. Antes de dormir, salir por el oeste no la empieza.
- **El mapa** señala los fosos por cavar mientras haya luz y, siempre, la casa.
- **En la batalla ya no se cava.** Durante la pausa se podía abrir un foso y cambiar la entrada que cede.

**Guardado, versión 3:** quien estaba en Carmenca sin ganar vuelve al comienzo de la víspera con sus fosos, también si tenía los cuatro. Quien ya ganó no la juega ni la ve en el diario. Se prueba con partidas auténticas generadas antes del cambio (`tests/fixtures/saves_v2`).

**Decisiones de detalle**
- El tope sale de los fosos hechos y no de una bandera nueva. Una partida con tres o cuatro ya no puede cavar más.
- Pasadas las 20:00 aún se puede cavar si no se llegó a tres: el límite es el número, no la hora.
- Chanan pierde «Esta noche no se duerme»; la frase que anuncia el discurso llega con 4.3.7b.

## 2026-12-30 — 4.3.7: guion de la víspera

**Encargo del responsable:** seguir con el 4.3. La ficha del bloque pedía su prueba de la batalla antes de la historia; esa prueba **sigue pendiente** y se deja escrito.

**Qué se propone:** el [guion de M04](fases/F4-3-7-vispera.md), sin código todavía. Discurso de Cusi Yupanqui, luz para tres fosos de cuatro, dos honderos que repartir, la conversación con el agricultor y dormir para empezar la batalla. Seis decisiones (V1–V6), **aceptadas todas** por el responsable ese mismo día.

**Lo que se encontró al prepararlo**
- «Esta noche no se duerme», que dice Chanan al quedarse, contradice que dormir empiece la batalla. Se propone otra frase.
- `m04` es hoy la batalla: separarla en dos misiones exige la versión 3 del guardado.
- Levantar una pirca en la víspera repetiría la tarea de la pausa (4.3.6). Se propone quitarla.

## 2026-12-30 — El relieve de los personajes, a la mitad

**Por qué:** la batalla de Carmenca usaba 249 MB de vídeo de 250, y faltan los modelos chancas (4.3.10). El responsable pidió ganar el margen dentro del 4.3.

**Qué cambia:** los doce mapas de relieve se importan a 512 y no a 1024 (`process/size_limit`). Los originales siguen a 2048 en el repositorio: se deshace cambiando ese número. El responsable lo aprobó viendo la [comparación](../campaigns/01_pachacutec/documentation/img/personajes_relieve/a_la_mitad.jpg).

**Qué se nota:** a 2 m, casi nada; la túnica clara pierde una trama de rayas que era un defecto. A 75 cm desaparece el tejido fino y los surcos de los gorros se ven más gruesos.

**Memoria:** las texturas de la escena del arrabal bajan de 54,8 a 42,8 MB. En la batalla se pasa de 249 a **235 MB** en el peor punto: quedan 15 para el arte de 4.3.10.

**FPS, sin cambio, como se esperaba:** 59,5 en la entrada y 60,1 entre las casas, con mapa y en Medio, en la mejor de dos o tres pasadas. Hubo otros programas a ratos y varias pasadas salieron bajas, así que esas décimas no sirven para comparar con la medida del 27. El tiempo de GPU es el mismo, 15,7–15,8 ms. Llegar a 60 en la entrada sigue pendiente (4.3.12).

**Descartado:** bajar también el mapa de sombras del sol a 1024. Ahorra 7,6 MB, pero las sombras se ven en todo el juego.

## 2026-12-28 — 4.3.6: la pausa

**Decidido por el responsable:** el plan de la 4.3.6. Entre la bajada y la entrada que cede hay un respiro en la entrada del oeste: tres tareas y **tiempo para dos**. Acaba al terminar la segunda, o a los dos minutos; ese límite no se enseña en pantalla.

| Tarea | Si se hace | Si no |
|---|---|---|
| Tapar la entrada del oeste | Todos van a la otra entrada | Dos vecinos se quedan de guardia |
| Llevar piedras | El jugador vuelve a 12 y dos vecinos usan honda | Sigue con las que le queden |
| Sacar a los heridos | Vuelven a la línea | Faltan en el momento 2 |

**Reglas:** siempre van al menos tres vecinos. Caer en el momento 2 lo repite con lo que se hizo en la pausa y con las piedras que se tenían al empezarlo. En la cuesta vuelven a ser seis, y el muro desaparece.

**Cómo está hecho:** la pausa son datos (`BattlePause`, dentro de `carmenca.tres`): sitios, tiempos, cuántos guardan y cuántos tiran. `PauseTasks` lleva las tareas; `EntryBarricade`, el muro, y `AllySling`, la honda del vecino, que necesita ver al chanca. El reparto lo decide `BattleLine`.

**Lo que se aprendió**
- **El refugio de los heridos de la bajada estaba dentro de una casa** (1064, 302) y no se podía llegar a ellos. Pasa a (1052, 300), y una prueba exige que todos los refugios queden al aire libre.
- **La segunda entrada era demasiado para quien no levantaba a los heridos.** Con cinco y cinco chancas, el jugador simulado caía una vez con varias parejas. El segundo grupo **pasa de cinco a cuatro**, así que la cifra de la entrega anterior queda superada.

**Equilibrio simulado, con cinco y cuatro** (una partida por caso, ocho peleando): se gana siempre. Cinco, sin caídas, en 71–76 s. Tres, con una caída antes de ganar: sin hacer nada y con dos heridos, en las dos entradas; y con muro y piedras pero dos heridos sin levantar, en el noreste. Quieto no se gana en ninguna de las tres probadas, aun con muro, piedras y ningún herido.

**Rendimiento:** **sin verificar.** La tarjeta gráfica estaba ocupada por otros trabajos en todas las medidas. En esas condiciones, el mismo sitio dio 36,0 FPS antes de la batalla y 38,8 y 42,3 en la pausa: no se aprecia un coste propio de la pausa, pero la cifra absoluta no vale. Hay que repetirla con la máquina libre; el objetivo de 60 sigue siendo de la 4.3.12.

**Límites:** el muro no borra el foso: en la pausa aún se puede cavar. Los personajes de la batalla siguen siendo de maqueta, y la duración queda por debajo de los 10–15 minutos previstos. Falta la prueba humana.

## 2026-12-27 — 4.3.5, segunda parte: la entrada que cede

**Qué se añade:** el momento 2, entre la bajada y la cuesta. Los chancas entran por el noroeste o el noreste: **por la que no tenga foso**; con las dos igual, por el noroeste. Se elige al empezar el momento, y caer no la cambia.

**Cómo se juega:** cinco chancas y luego otros cinco. Al llegar los segundos, los vecinos retroceden hasta las casas. Si las dos entradas tienen foso, dos caen dentro.

**Cómo está hecho:** un momento puede tener un gemelo en otra entrada (`twin`) y un segundo puesto (`fall_back`). Todo sigue en `carmenca.tres`.

**Lo que se aprendió**
- **Al romperse, huían hacia dentro del barrio:** la única ruta a las afueras salía por el oeste. Ahora se van por donde entraron (`flees_back`).
- **El puesto de los vecinos tiene que llegar más lejos aquí:** con 12 m salían tarde y el jugador peleaba solo. Con 16 m, el jugador simulado gana sin caer.

**Equilibrio simulado:** peleando se gana en 69–78 s, sin caídas, con foso y sin él. Quieto no se gana en ninguna de las dos entradas.

**Rendimiento, por debajo del objetivo:** en Medio, 1080p, con la batalla en marcha, 58,0 FPS en el noroeste y 57,8 en el noreste; 50,6 y 48,6 en la peor dirección. 311 draw calls, 0,97 M de triángulos y 246 MB como mucho. Una pasada por entrada, con personajes de maqueta: los definitivos pesarán más. Queda para la 4.3.12, que no se cierra sin 60.

**Pendiente:** Chanan Cury Coca debía aguantar entre las casas y **no aparece todavía**; el texto no la nombra para no prometerla.

## 2026-12-27 — 4.3.5, primera parte: la batalla baja al arrabal

**Decidido por el responsable:** el plan de la 4.3.5. La segunda entrada será la peor preparada entre noroeste y noreste, nunca el vado: allí muere el agricultor, fuera de la vista. Hasta la víspera (4.3.7), la batalla empieza al salir por la entrada del oeste. Va en dos PR: esta trae los momentos 1 y 3; la siguiente, el 2.

**Qué cambia**
- **La bajada:** cinco chancas y luego seis bajan de Carmenca hasta la entrada del oeste, donde los vecinos sostienen el paso. Se empieza con la honda.
- **El foso actúa a la vista:** los dos primeros caen dentro y los demás pierden ánimo por verlos. Desaparecen el enemigo que restaba cada obra y el ánimo que quitaba (`loss_per_work`).
- **La cuesta:** tres grupos esperan camino arriba y despiertan al acercarse. Acaba en el campamento vacío. El estandarte se retira (C9).
- **Caer repite el momento.** Al romper un grupo se recobran 50 puntos de salud, y cada momento empieza con la salud entera: sin eso, el jugador torpe caía siempre en el segundo grupo.

**Cómo está hecho:** la batalla son datos (`data/batalla/carmenca.tres`): momentos, grupos, caminos y sitios. `carmenca_battle.gd` pasa de 401 líneas a unas 260; los chancas los lleva `BattleHost` y los vecinos, `BattleLine`.

**Lo que se aprendió**
- **Había que rodear los muros.** Vecinos y chancas iban siempre recto. Ahora, en el arrabal, piden la ruta una vez por segundo (`BattleWalk`).
- **Las rutas atravesaban las pircas del arrabal.** No estaban en el navmesh, y la primera versión de esta PR daba por hecho que sí. Ya están, y `defense_works_check` comprueba que ninguna ruta cruza un muro. También cambia por dónde salen los vecinos.
- **Quien huía pegado al muro se atascaba en la esquina de la entrada.** Daba por alcanzado cada punto de la ruta a 1,5 m y cortaba la esquina; ahora, a 0,5 m. `chanca_flee_check` sale también desde el muro.
- **Con el foso hecho, por el noroeste y el noreste no cabía nadie.** La pirca norte se acorta 5 m por un lado y 2 m por el otro, y el foso del noreste se corre 2,5 m: las tres entradas miden ahora entre 8 y 9 m. Los fosos ya construidos se conservan.
- **El enlace entre la ciudad y las afueras atravesaba la pirca** del oeste. Su extremo pasa a estar fuera de la entrada.
- **Los chancas llegaban metidos unos en otros:** el director del combate sabía separarlos, pero nadie se lo pedía.
- **Lejos del jugador se usa la altura del terreno** y no solo su colisión, para que nadie lo atraviese.
- **La línea de vecinos estaba demasiado atrás:** el jugador recibía todos los golpes y ellos, ninguno.

**Equilibrio simulado:** quieto no se gana la bajada, ni con foso. Un jugador torpe que pelea gana los dos momentos sin caer o con una caída.

**Rendimiento, sin dar por bueno:** medido en Medio con otro programa ocupando la máquina. En la entrada del oeste, 50,6 FPS con batalla y 54,7 sin ella; en la cuesta, 61,4. En las mismas condiciones, `measure_arrabal_battle` dio 56,1 donde el día 26 daba 60,5. Hay que repetirlo con la máquina libre; el punto (1050, 305) ya es lento sin batalla.

**Pruebas:** las de movimiento entre tiendas siguen en el campamento con un plan de prueba (`CampPlan`).

**Pendiente:** que los vecinos que no pelean se pongan a cubierto; y la duración, que sin la pausa (4.3.6) queda por debajo de los 10 minutos.

## 2026-12-27 — 4.3.4: los vecinos caen heridos y la línea ya no gana sola

**Antes:** los chancas solo atacaban al jugador y los vecinos eran invulnerables: con el jugador quieto ganaban en 44 s. **Ahora** (C3, C5) cada chanca va a por quien tenga más cerca. El vecino que recibe demasiado se retira andando, se sienta a la espalda de la línea y vuelve al cerrarse la oleada. Nadie muere.

**Valores** (`vecinos_linea.tres`): aguantan 60 y pegan 4 cada 1,4 s; antes, 12 cada 1,2 s. El ánimo que quita cada foso baja de 8 a 5, porque con cuatro fosos la línea volvía a ganar sola.

**Cómo se eligieron:** simulando la batalla con un jugador quieto y con otro torpe, que va al más cercano y nunca se cubre. Quieto no gana en ninguno de los 9 casos (0, 2 y 4 fosos; tres posiciones). Peleando gana en los 6 (0 y 2 fosos), con entre cero y tres caídas y en 34–108 s. Con 5 de daño ya se ganaba quieto en cinco de las seis combinaciones con fosos: hay poco margen y el equilibrio fino sigue siendo de 4.3.12.

**En pantalla:** el estado dice cuántos vecinos siguen en pie, y un aviso cuando uno se retira.

**Consecuencia:** `carmenca_flow_check` ya no exige que los aliados cierren las oleadas; mide su movimiento. Su margen de cruce vuelve a 0,25 s: con los chancas repartidos no hace falta el de 0,40.

**Pendiente:** que alguien tenga que sacar al herido para que vuelva es de la pausa (4.3.6).

## 2026-12-27 — 4.3.3: los chancas pierden el ánimo y huyen

**Antes:** la moral existía, pero ningún golpe la bajaba; había que derribar a todos. **Ahora** (C4) cada herida y cada compañero caído o huido la bajan. Cuando a uno no le queda, corre, y eso arrastra a los demás.

**Cómo queda:** un grupo de ocho se rompe tras caer cuatro o cinco. Cada foso construido les quita ánimo antes de empezar, sin tope: el tercero y el cuarto ya sirven de algo. Los valores están en `chancas_moral.tres`.

**La huida:** siguen el camino hacia el oeste con la malla de navegación, a 4,4 m/s, y desaparecen a 60 m o fuera de la vista. Quien huye no vuelve, no cuenta para la oleada y los vecinos no lo persiguen; el jugador sí puede alcanzarlo.

**Detalles:** los avisos de la batalla ya no esperan en la cola de subtítulos: decían «Oleada 2» cuando la tercera huía. `carmenca_flow_check` tolera (hasta 4.3.4) un cruce entre aliados de 0,40 s en vez de 0,25: al huir un chanca, dos vecinos buscan al mismo rival y se acercan 0,27 s sin tocarse.

**Sin resolver:** con el jugador quieto la batalla se sigue ganando (44 s; antes, 41). Es 4.3.4.

## 2026-12-27 — 4.3.2: cada foso cierra una entrada

**Antes:** los cuatro fosos estaban juntos y no cerraban nada. **Ahora** cada uno está en un paso del arrabal: oeste, noroeste, noreste y vado del camino principal. El responsable aprobó el aspecto sobre [imagen](../campaigns/01_pachacutec/documentation/img/entradas/entradas.jpg).

**Hecho:** las entradas son datos (`s1_entradas.tres`); un tramo de pirca de 20 m estrecha la del noreste; el agricultor tiene su chacra junto al vado, y sale en el mapa. Los vecinos rodean los fosos. Ficha [PCH-067](../campaigns/01_pachacutec/documentation/registro_historico.md), firmada por el responsable el mismo día.

**Decisión:** la chacra y el foso del sur iban a estar en mitad del arrabal. Una vista aérea enseñó que el río lo cruza, y el paso real es el vado: allí se movieron.

**Consecuencias:** los ID no cambian, así que una partida antigua conserva sus fosos, en el sitio nuevo. Los pasos de los extremos del río quedan sin foso. En la batalla siguen contando dos fosos como mucho hasta 4.3.5.

**Rendimiento:** la batalla va a 60,3 FPS en la entrada y a **59,9 entre las casas**, en Medio y con el mapa: una décima bajo el objetivo. Vídeo, 249 MB de 250 ([docs/08](08_entorno_y_rendimiento.md)).

## 2026-12-27 — El jugador tiene un mapa

**Encargo del responsable:** «agrega un mapa para guiarnos en el juego, de esa manera sabemos dónde vamos». Aprobó el mapa grande, pidió además uno redondo y permanente como el de una imagen que adjuntó, y lo quiso abajo a la izquierda. La primera versión, un papel con sombras y curvas de nivel, no le convenció; señaló como modelo el plano de su proyecto Memorias del Tiempo, y aprobó el rehecho con ese estilo («me convence»). Estaba previsto en 4.8 y se adelanta.

**Hecho:** con M se amplía el mapa; el redondo acompaña siempre, gira con el jugador y deja los encargos lejanos en el borde. Los dos enseñan la posición, el río con sus vados, los caminos, las casas y los encargos en curso.

[Mapa redondo](../campaigns/01_pachacutec/documentation/img/mapa/redondo.jpg) y [mapa ampliado](../campaigns/01_pachacutec/documentation/img/mapa/grande.jpg).

**Cambia el diseño:** docs/11 pedía un mapa dentro del diario, sin GPS y sin minimapa permanente. Jugando no se entendía adónde ir. La alternativa era un mapa sin posición ni encargos, con la ayuda como opción de accesibilidad; se descartó porque no resolvía el problema. Sigue sin haber marcadores en el mundo ni ruta trazada, y lo no descubierto no tiene nombre. Consecuencia: parte de la orientación pasa del paisaje a la pantalla.

**Decisiones técnicas:**

- Del terreno se hornea solo la pendiente, en grises, con `tools/bake_region_map.gd`; un shader decide qué es llano y qué ladera, nítido a cualquier escala. Hay que repetirlo si el terreno cambia. Autoría propia.
- Agua, caminos, casas y muros van en una sola orden de dibujo, que luego solo se mueve.
- Del modelo se toman el estilo, los colores y la forma de la flecha (mismo autor, licencia MIT); el código se escribió aquí. No se copian sus viajes con un clic, porque aquí andar es parte del juego, y sí se añaden encargos, que allí no hay.
- La barra de aliento pasa a la derecha del mapa.
- La flecha es roja, así que los encargos son dorados.

**Rendimiento en la batalla (medido con la gráfica libre, Medio, 1080p, tres pasadas con mapa y cuatro sin él):** el mapa cuesta unos 0,1 ms de GPU y entre 17 y 24 draw calls (314 de 350 en la entrada). Entre las casas, 60,6 FPS con mapa y 60,7 sin él. En la entrada, **59,9 con mapa** y 60,4 sin él: una décima por debajo del objetivo de 60. La memoria de vídeo llega a 249 MB de 250, con mapa y sin él. **Decisión del responsable (2026-12-27):** no se toca el mapa, porque casi no hay nada que ganar en él; el margen se saca del arrabal al construir el [4.3](fases/F4-3-carmenca.md). Bajo no se ha medido con mapa.

**Visto y sin tocar:** POI-15, «Vado del río», está a unos 70 m del río; POI-01, «Casa de la familia», se confunde con «Tu casa».

## 2026-12-26 — 4.3.1: el arrabal aguanta la batalla, sin margen

**Encargo del responsable:** seguir con Carmenca. El detalle pedía esperar a su partida cronometrada de la fase 1; sigue pendiente y no bloquea esta prueba, que no toca contenido.

**Qué se hizo:** una medición (`measure_arrabal_battle`) con ocho chancas y seis vecinos con modelo, peleando de verdad en la entrada del oeste y entre las casas. El juego no cambia.

**Resultado:** 60,5 y 60,9 FPS en Medio, 68,5 y 69,0 en Bajo. Cumple el criterio de la tarea, pero la peor dirección baja a 54–56 y los triángulos llegan a 1,71 M, con 1,2 M de límite.

**Decisión del responsable:** se admiten hasta 1,8 M de triángulos solo durante la batalla. La alternativa era pelear con menos gente. Con mallas simplificadas quedan 1,55 M y se gana menos de 1 FPS; para caber en 1,2 M habría que bajar a unos cinco combatientes.

**Aprendido:** las primeras medidas daban 41–50 FPS porque otra sesión grababa vídeo en la misma gráfica. Solo cuentan las tomadas con la máquina libre.

## 2026-12-26 — El camino del paso tiene un caserío

**Encargo del responsable:** el caserío que preveía el mapa conceptual, aplazado hasta ahora. Eligió el sitio y aprobó el aspecto sobre una muestra («me convence»).

**Hecho:** cinco casas y dos cocinas alrededor de un patio, con era, dos huertos, corral y sendero al camino del paso. Es un sector nuevo, S7, con 220 draw calls de límite, y un lugar del diario, POI-33. Sin modelos ni texturas nuevos.

[Imagen](../campaigns/01_pachacutec/documentation/img/caserio/antes_despues.jpg). Ficha histórica: PCH-066, pendiente de firma.

**El sitio:** se midió la pendiente de toda la zona. En la quebrada los mejores huecos rondan los 9–13°, por encima de los 10° que admite PCH-060. Se propusieron dos sitios fuera: un espolón sobre el río, estrecho, y este rellano, que no obliga a tocar el terreno. Queda más cerca de la llacta que de la quebrada, y por eso se llama «del camino».

**Decisiones técnicas:**

- `NeighborhoodLayout` admite casas propias con giro (`homes`): el dato lo leen el arte, la colisión y el navmesh.
- El enlace de navegación entre la llacta y la quebrada pasa ahora por el caserío.
- `test_mountain_relief` exceptúa S7: compara con el suelo anterior a las montañas, y el caserío se trazó sobre el nuevo.
- Una partida guardada donde ahora hay una casa saca al jugador fuera, como en los barrios.

**Límite:** no queda margen para poner gente. Más de 90 draw calls son del Cusco, que sigue cargado a lo lejos cuando se viene de él.

## 2026-12-26 — La quebrada tiene su corral de altura

**Encargo del responsable:** construir el corral que la ficha de la quebrada preveía y faltaba. Aprobó el aspecto sobre una muestra («me convence»).

**Hecho:** cerca de piedra seca irregular con un corral menor adosado, 45 m ladera arriba del refugio de pastores, y un sendero que los une. Es un dato más del trazado de la quebrada; solo los palos, los cantos y los enseres tienen código (`QuebradaCorral`). Se añade al diario como POI-32.

[Imagen](../campaigns/01_pachacutec/documentation/img/quebrada/corral.jpg). Ficha histórica: PCH-065, pendiente de firma.

**El sitio:** no hay suelo llano libre en la quebrada. Se eligió el punto menos empinado cerca del refugio, unos 17°, y el terreno se suaviza a la mitad debajo del corral.

**Está vacío:** no hay llamas en el juego, y su ficha (PCH-014) no tiene una fuente consultada. Ponerlas es otra decisión, y la quebrada tiene tres draw calls de margen.

**Pendiente:** el caserío de la quebrada, aplazado por el responsable.

## 2026-12-26 — El paso tiene refugio, mirador y nieve

**Encargo del responsable:** el último sector en maqueta de los tres pedidos, el paso (S5). Aprobó el aspecto sobre una muestra («me convence»). Es solo el arte.

**Hecho:** refugio de piedra en el que se entra, mirador con murete, altar con una piedra en pie, montones de piedra junto al camino, peñas, paja y manchas de nieve. Un modelo nuevo, hecho con `pch_models.py`; ninguna descarga.

Comparación: [antes y después](../campaigns/01_pachacutec/documentation/img/paso/antes_despues.jpg). Ficha histórica: PCH-064, pendiente de firma.

**Cambian de sitio:**

- El mirador (POI-23), unos 190 m, al hombro nordeste. El anterior estaba en una hondonada y no se veía el valle.
- El refugio (POI-24), 7 m. Pisaba el camino principal.
- El altar (POI-30) no se mueve, pero se descubre a 20 m en vez de a 12. Con los cambios, el camino a la frontera dejaba de descubrir lugares por el paso.

**Aprendido:**

- El jugador no sube escalones: un piso elevado necesita rampa.
- En un sitio abierto, partir las piedras en zonas pequeñas no descarta nada y suma llamadas de dibujo: de 196 a 150 al juntarlas, con algún retoque menor.

**Reparto del código:** lo común a las dos laderas, esparcir y asentar rocas, pasa de `QuebradaArt` a `SlopeArt`. La quebrada queda idéntica: 502 elementos comparados uno a uno.

**Fotograma lento, explicado:** algunas mediciones daban uno de unos 125 ms. Sale solo mientras se monta el sector, cuando el guion planta al jugador dentro de golpe. Ya montado, el peor es de 19 ms, y llegando a 40 m/s, de 28 ms. En el juego solo puede darse al cargar una partida guardada en el paso.

**Pendiente:** el caserío de la quebrada y el corral de altura.

## 2026-12-26 — La quebrada tiene roca, agua y queñual

**Encargo del responsable:** seguir con el resto de construcciones; después de la llacta, la quebrada (S4). Aprobó el aspecto sobre una muestra («me convence»). Es solo el arte: los recursos siguen sin recogerse.

**Hecho:** salto en dos caídas con poza y arroyo hasta el río, cueva en la que se entra, cuatro andenes de papa que siguen la ladera, cantera, refugio de pastores, 44 queñuas, paja y rocas sueltas. Cinco modelos de roca nuevos, hechos con `pch_rocas.py`; ninguna descarga.

Comparación: [antes y después](../campaigns/01_pachacutec/documentation/img/quebrada/antes_despues.jpg). Ficha histórica: PCH-063, pendiente de firma.

**Cambia el terreno:** dos rellanos pequeños, bajo la poza y la cueva. El corte que dejan alrededor es la pared de roca.

**Aprendido:**

- `get_height` de Terrain3D devuelve el punto de la rejilla más cercano, sin interpolar: en ladera falla hasta 1,1 m. Para apoyar algo se usa `TerrainNavmesh.height_at`.
- La malla de navegación sale solo del terreno. Lo que no se cruza andando hay que declararlo en `QuebradaBlockout.OBSTACLES`, o los vecinos trazan rutas a través.
- Montar todas las rocas de una vez paraba el juego 131 ms. Repartido y con colisiones más baratas, 26 ms.

**Cambio en una comprobación:** `blockout_float_audit` no mira el agua que cae (tipo «Salto»), que está en el aire por definición. Ningún límite se ha aflojado.

**Pendiente:** el paso (S5), el caserío de la quebrada (aplazado por el responsable) y el corral de altura.

## 2026-12-26 — El Cusco vuelve a pasar de 60 FPS

**Problema:** medido a 1080p de verdad, el Cusco daba 47,5 FPS en Medio. El presupuesto pide 60.

**Causa:** el terreno costaba unos 10 ms por imagen. El sombreador de Terrain3D está hecho para pintar 32 texturas a mano y mezclaba hasta ocho lecturas por píxel, cuando aquí hay una sola hierba y nada pintado.

**Hecho, sin cambiar el aspecto:**

- `terreno_regional.gdshader`: el sombreador de Terrain3D reducido a lo que se usa. Cerca mezcla cuatro muestras, como antes; desde unos 30 m, una. **Si algún día se pintan texturas o agujeros en el terreno, hay que volver al original.**
- El centro de las plazas del Cusco y del arrabal es opaco, como el de la llacta.
- Ichu: cada hoja estaba modelada dos veces, por delante y por detrás. `ThinLeaf` deja una y `hoja_fina.gdshader` la pinta por los dos lados. A media distancia las matas salen algo más finas.
- Las escenas `measure_*` pintan siempre a 1920×1080 por dentro (`MeasureWindow`), sea cual sea el monitor.

**Resultado:** 67,9 FPS en el Cusco y 74,7 en la llacta. Tabla en [docs/08](08_entorno_y_rendimiento.md).

**Visto de paso:** la roca en las pendientes (`auto_slope`) y las manchas de color (`macro_variation`) de Terrain3D nunca se vieron, porque la mezcla automática no estaba activada; la entrada del 2026-12-24 sobre las montañas decía lo contrario. El color de los cerros sale del mapa de `MountainRelief`. Se retiran esos ajustes y la carga de la textura de roca; los archivos `terreno_roca*.webp` se quedan sin uso.

**Descartado:** bajar la escala de imagen o quitar vegetación, que sí se notan; acortar la sombra del sol y quitar la del terreno, que no ahorraban nada medible.

## 2026-12-24 — La llacta deja de ser una maqueta

**Encargo del responsable:** mejorar el resto de construcciones. El Cusco ya estaba vestido; faltan la llacta (S3), la quebrada (S4) y el paso (S5). Se empieza por la llacta. Aprobó el aspecto sobre una muestra («me convence»). Es solo el arte de S3, adelantado del bloque 4.4: sin vecinos, misiones ni interiores nuevos.

**Hecho:** las 17 casas con los modelos del arrabal y la puerta hacia la plaza, una calle de tierra pisada, corrales de piedra suelta, huertos, árboles, humo, plaza con losas, manantial, telares al aire libre y una quema de cerámica. No cambia ninguna colisión, salvo los troncos nuevos. Se reutilizan las piezas de los barrios del Cusco (`NeighborhoodArt`, `PlazaArt`), que ahora admiten otro pueblo.

Comparación: [antes y después](../campaigns/01_pachacutec/documentation/img/llacta/antes_despues.jpg). Ficha histórica: PCH-062, pendiente de firma.

**La ventana de medir no era de 1080p.** El monitor actual del equipo de referencia es de 1600×900 y el sistema recorta la ventana a 1600×831, aunque se pida `--resolution 1920x1080`. Para esta entrega se pintó a 1920×1080 por dentro. Con esa medida, la llacta no llegaba a 60 FPS y hubo que optimizar. **Las cifras «1080p» anteriores no son fiables si se tomaron con este monitor**, y no quedó anotado cuál se usó. El Cusco da 43 FPS con el método nuevo: ver [docs/08](08_entorno_y_rendimiento.md).

**Dos ahorros sin cambio de aspecto:**

- El centro de la plaza de la llacta es opaco y solo el borde roto es transparente. Antes se pintaban el terreno y la tierra, uno sobre otro.
- El búfer de subida a la gráfica tiene un tope de 16 MB (`rendering_device/staging_buffer/max_size_mb`; el motor trae 128). Crecía al cargar y no se encogía. Afecta a todo el juego: 23 MB menos de memoria de vídeo, y la carga tarda lo mismo.

**Descartado:** subir el límite de 250 MB, o bajar la resolución de las texturas de los vecinos.

## 2026-12-24 — Vecinos con piel, tela y sombra propias

**Encargo del responsable:** personajes más realistas. Aprobó el resultado sobre una muestra de cuatro («me convencen»); después se rehicieron los 20 aspectos.

**Causa:** piel, ojos, pelo y lana compartían un único acabado sin relieve. Las arrugas eran rayas negras pintadas, las cejas eran tiras pegadas, los ojos eran grandes y muy blancos, y la ropa casi no tenía pliegues.

**Hecho:**

- Cada modelo lleva un mapa de relieve: poros, arrugas, tejido y pliegues. Una sola imagen, común a todos, dice cuánto brilla cada zona. `NpcLook` gana los campos `relief` y `roughness`; sin ellos, el material es el de antes.
- Los vértices guardan la sombra de los huecos: cuello, axilas y bajo el manto.
- Ojos menos abiertos y sin brillo pintado, cejas de pelo, y cintas y gorros de lana con bultos.

**Dos fallos antiguos corregidos de paso:** la raya oscura de la mejilla, porque la cara se recortaba con un rectángulo que partía triángulos y ahora se reparte por piezas enteras; y la pierna que atravesaba la falda larga en cada paso, porque la tela seguía poco a la pierna.

Comparación: [antes y después](../campaigns/01_pachacutec/documentation/img/personajes_relieve/antes_despues.jpg).

**Memoria:** 36 MB de texturas de vecinos, 16 más que antes. La primera muestra apuntaba a unos 140. Lo que ahorra: color a 1024 (a 2048 no se distingue de cerca), rugosidad compartida, y los ocho vecinos de la calle usan el relieve de la malla que comparten.

**Rendimiento** (1280×720, 24 vecinos delante, pasadas alternas): de 12,7 a 13,4 ms por imagen, con los mismos draw calls. Las cifras están en [docs/08](08_entorno_y_rendimiento.md).

**Descartado:** otra base de personajes más realista. Es un recurso externo nuevo, obliga a rehacer el elenco y necesita aprobación.

**Pendiente:** el pelo sigue siendo de mechones gruesos, las caras no parpadean ni mueven la boca y las trenzas se quedan tiesas al agacharse.

## 2026-12-24 — Montañas con crestas y quebradas

**Encargo del responsable:** hacer más realistas las montañas de alrededor. Aprobó el resultado sobre una muestra.

**Causa:** las laderas eran una rampa recta con ondas suaves y parecían dunas. El terreno acababa a 2 km y al este no había nada detrás. Las nubes salían cortadas por un arco, porque su cúpula (6 km) quedaba más lejos de lo que alcanza a ver la cámara (4 km).

**Hecho:**

- `tools/build_mountain_relief.py` calcula fuera del juego la forma que deja el agua en una sierra, y también su color. El juego solo lee el resultado.
- `MountainRelief` suma ese cambio a la altura de siempre. En rutas, sectores, río y ciudad vale cero exacto: casas, caminos y navegación no se mueven.
- `MountainBackdrop` dibuja la sierra lejana hasta 8 km, sin colisión ni sombra.
- La cámara del jugador ve hasta 14 km y las nubes quedan por detrás de la sierra. Su shader ya no calcula ruido donde no hay nube.
- La roca aparece con algo menos de pendiente que antes (`auto_slope` de 1,6 a 2,1).

Comparación: [antes y después](../campaigns/01_pachacutec/documentation/img/montanas/antes_despues.jpg).

**Descartado:** más ondas o ruido sobre la rampa, que no crea quebradas; simular la erosión al cargar, que tarda unos 25 s; y el fondo de ruido de Terrain3D, que no respeta el valle.

**Rendimiento** (1280×720, mediana de tres pasadas alternas, fps antes → después): Cusco al norte 91 → 90, al sur 91 → 89 y al este 84 → 77; llacta 94 → 90; quebrada 123 → 120; paso 139 → 140. Había otros programas abiertos y entre pasadas hubo saltos grandes. Suma de 6 a 11 draw calls y entre 60 000 y 85 000 primitivas. Preparar el terreno al cargar pasa de 1,8 a 2,6 s.

**Visto de paso, ya ocurría antes:** al amanecer y al anochecer el cielo queda más oscuro que los cerros, y a medianoche hay un resplandor como de sol. No se ha tocado.

**Pendiente:** las lomas pegadas a los caminos siguen suaves, porque ahí el suelo no se toca. El relieve no es topografía real: haría falta un modelo de elevación.

## 2026-12-24 — Los refugios de altura, en suelo llano

**Motivo:** última parte del encargo del valle. En la quebrada no hay todavía un caserío, aunque se venía nombrando así: el mapa conceptual lo prevé (4–6 casas), pero no se ha construido. Lo que había era un refugio de pastores a 25°. Al repasar el resto del mapa apareció otro en el paso, a 19°.

**Hecho:** un rellano de 6 m de radio bajo cada uno. Quedan en 9° y 7°, y sus muros tienen cimiento hasta el suelo. El rellano del paso se funde en 60 m: con 30, el suelo atravesaba la nieve de al lado.

Comparación: [antes y después](../campaigns/01_pachacutec/documentation/img/valle/refugios_antes_despues.jpg).

**Se deja como está:** el tambo abandonado de la frontera, a 11°.

**Pendiente:** el caserío es contenido nuevo; necesita su ficha y la aprobación del responsable.

## 2026-12-24 — La llacta se asienta en un rellano

**Motivo:** segunda parte del encargo del valle. Las 17 casas de la llacta estaban en una ladera de 21° a 28°. Aquí la causa no eran las lomas, sino la propia cuesta que baja hacia el este.

**Hecho:** `ValleyFloor.settle_town` abre un rellano de 75 m de radio que cae suave valle abajo y se funde con la ladera hasta los 360 m. La peor casa queda en 6,8°. Ninguna se ha movido.

Comparación: [antes y después](../campaigns/01_pachacutec/documentation/img/valle/llacta_antes_despues.jpg).

**Descartado:** un borde más corto, que dejaba cortes de más de 45° alrededor, y bajar el pueblo hasta la orilla del río, que obligaba a rehacer los caminos.

**Pendiente:** la quebrada.

## 2026-12-24 — El Cusco se asienta en el fondo del valle

**Lo vio el responsable jugando:** había casas en cuestas tan empinadas que parecía que se venían encima. Los pueblos deben estar en el valle.

**Causa:** las lomas del relieve se sumaban igual en las montañas que en el fondo del valle. De las 38 casas del Cusco, 20 estaban en más de 15° y la peor en 26°.

**Decisión del responsable:** aplanar el valle, primero el Cusco y después la llacta.

**Hecho:** `ValleyFloor` apaga las lomas en 190 m alrededor de la plaza y las devuelve poco a poco hasta los 345 m. El río corre en un cauce más tendido. La pendiente típica pasa de 17° a 6° y la peor de 26° a 9°. Carmenca, con su mirador y su batalla, no cambia.

Comparación: [antes y después](../campaigns/01_pachacutec/documentation/img/valle/antes_despues.jpg).

**Descartado:** mover casas o asentarlas en andenes. Al suavizar también las orillas del río no hizo falta.

**Encontrado al probarlo:** el jugador podía quedarse clavado en el borde de las piedras de un vado. Ya pasaba antes (3 de 90 cruces con el terreno anterior): el suelo del vado eran tramos pegados y el motor de física chocaba en las juntas. Ahora es de una sola pieza.

**Corregido el mismo día:** quitar las juntas redujo los atascos, pero no la causa. El jugador también se clavaba sobre la losa lisa. El juego trabaja a más de 3 400 m de altura, donde los decimales del motor son demasiado gruesos para el margen de choque por defecto (0,001 m). El jugador pasa a 0,02, como ya tenían los guerreros. En un barrido de 80 cruces por vado, los dos que fallaban pasan de 1 y 2 atascos a ninguno.

**Pendiente:** la llacta (sus casas están en más de 15°) y la quebrada.

## 2026-12-24 — Los pasos del jugador vuelven a sonar

**Causa:** los sonidos se asignaban en las escenas de la campaña lineal. Al retirarlas (2026-11-20), el jugador se quedó sin pasos y ninguna prueba lo notó.

**Hecho:** `FootstepFloors` pone tierra por defecto y piedra donde el cuerpo que se pisa lo declara: vados, santuario y pircas. Se sube el chapoteo unos 2 dB para igualarlo con los demás pasos.

**Límite:** las losas de la plaza y de la acequia son solo dibujo sobre el terreno, sin cuerpo propio, y suenan a tierra.

## 2026-12-24 — El agua del río frena

**Lo vio el responsable jugando:** se podía entrar en el río sin consecuencias. Cruzar por las piedras o por cualquier otro sitio daba igual.

**Decisión del responsable:** que mojarse cueste tiempo. Dentro se anda a media velocidad, no se corre y el salto es más corto. Suena a chapoteo y salpica. Por los vados se pasa en seco, a velocidad normal.

**Descartado:** ahogarse o que arrastre la corriente, porque el agua cubre unos 40 cm como mucho; y frío o ropa mojada, porque pedía un sistema nuevo solo para esto.

**Cómo:** `PlayerWading` (core) solo sabe cuánta agua cubre los pies. `RiverWading` (campaña) se lo dice con `CampaignRegion.water_level_at`, que coincide con el agua dibujada. En el aire se conserva: saltando no se cruza en seco.

**Límites:** vale para todo el río, no para la acequia. No se guarda nada: al cargar se calcula de nuevo.

## 2026-12-24 — Se sabe qué hacer en la primera misión

**Lo vio el responsable jugando:** no se entendía qué había que hacer. Sus dos partidas acababan menos de medio minuto después de hablar con Chanan.

**Causa:** el juego decía qué hacía falta, pero no dónde ni qué llevabas hecho. La pila está junto a la salida y no respondía hasta hablar con la molendera, a 170 m.

**Decisión del responsable:** arreglar las indicaciones, sin flechas ni iconos.

**Hecho:**
- Chanan dice dónde está cada uno, con referencias que se ven: el río, las piedras, la cuesta.
- El diario lista las tareas de la misión, con el sitio, el paso siguiente y lo hecho. Se abre por la misión en curso; antes, por la primera entrada.
- Avisos breves al hablar con Chanan, cuando alguien pide algo y al acabar cada tarea.
- La pila, la lana y el maíz responden antes de tiempo y dicen quién los necesita.
- Los tres rumores y el mirador de M02 tenían el mismo problema y usan lo mismo. M03 ya decía dónde ir y no se toca.

**Se quitó** «antes de que oscurezca»: no había ningún límite de tiempo.

**Sin resolver:** el texto de Carmenca («prepara el barrio y resiste») también es vago; se revisa en el bloque 4.3.

## 2026-12-24 — Los vecinos tienen cuerpo

**Lo vio el responsable jugando:** se podía pasar por encima de otra persona, como si uno estuviera arriba.

**Causa:** los guerreros tenían cuerpo; los vecinos, no. El jugador los atravesaba y la cámara pasaba por su cabeza, o por encima de quien trabaja de rodillas.

**Hecho:** cada vecino lleva un cuerpo que solo estorba al jugador, más alto que un salto. Quien va andando y se lo encuentra delante se para; a los 2,5 segundos sigue su camino a través de él. Si un vecino aparece justo encima, el cuerpo no actúa hasta que se separan. Así nadie queda encerrado.

**Se descartó** que los vecinos rodeen al jugador: pide esquiva en la navegación de todos y no hace falta para lo que se notaba.

**Límites:** los vecinos siguen sin chocar entre sí. Un vecino que se cansa de esperar todavía se atraviesa.

## 2026-12-23 — El río se cruza por vados

**Decisión del responsable:** un vado de piedras grandes, tosco como el resto.

**Hecho:** tres pasos de piedras planas de orilla a orilla. Dos son anchos, donde el camino principal y la ruta del río cruzan el agua. El tercero son pasaderas frente a la calle del arrabal. Los vecinos solo cruzan por ahí y pisan las piedras; el jugador puede vadear por cualquier sitio. [Imagen](../campaigns/01_pachacutec/documentation/img/rio/vados.jpg).

**Por qué ahí las pasaderas:** es por donde cruzaban ya los vecinos. Se probaron 30 m más al este y el peor rodeo entre dos sitios del Cusco subía a 64 m. Donde están es de 54; sin cerrar el río eran 44.

**De paso, el agua:** el río era una lámina a nivel sobre una ladera. En el Cusco quedaba más de un metro por encima de la orilla norte y desde el arrabal no se veía. Ahora va de orilla a orilla siguiendo el suelo, en toda la región.

**De paso, un fallo del motor:** `Geometry2D.is_point_in_polygon` daba por metidos en un muro del taller puntos a 170 m. La función que usa el juego para apartar al jugador de los muros hace ahora su propia comprobación.

**Sin resolver:** el río se corta en seco al este del arrabal, donde termina su trazado. Ya pasaba.

**Aprobado por el responsable:** el aspecto de los vados, el mismo día, y el texto de PCH-059, el 2026-12-24.

## 2026-12-23 — Oficios: todos los vecinos

**Decisión del responsable:** extender la muestra a todos.

**Hecho:** quien trabaja en la calle tiene un puesto con su objeto: telar, batán, cesta, carga o huerto. Hay una labor nueva, escoger grano o lana, y dos chacras junto a la puerta sur, donde se cosechaba sin plantas. En la plaza y el santuario se conversa. El curaca, el mensajero, el principal y el niño ya no se agachan. [Imagen](../campaigns/01_pachacutec/documentation/img/oficios/todos.jpg).

**Cómo:** el objeto se declara en el propio puesto, así que vecino y objeto no pueden separarse. El reparto se calculó con un script que prueba todas las fases, jornadas y horas.

**Se vio al probar:** sin el gesto vacío del curaca, el arrabal quedaba sin nadie trabajando la primera mañana, justo donde empieza la partida. Un vecino que charlaba allí muele ahora.

**Avance:** regrabado. El plano 1 enseña a la tejedora en su telar; los cortes del 4, la cosecha y el batán; en el 5 el mensajero habla con el curaca.

**Aprobado por el responsable** el mismo día: los oficios y el avance nuevo. El texto de PCH-058 sigue pendiente.

## 2026-12-23 — Oficios: muestra de tres vecinos

**Lo vio el responsable** en el avance: la gente se agacha y no levanta nada.

**Causa:** había un solo gesto de trabajar, el de cosechar, para cualquier oficio y sitio.

**Hecho:** una franja del horario puede apuntar a un puesto de oficio (`WorkSpot`), con sitio exacto, gesto y objeto. La tejedora teje en su telar, la molendera muele en un batán nuevo y una vecina lleva costales al almacén y vuelve a por otro. [Imagen](../campaigns/01_pachacutec/documentation/img/oficios/muestra.jpg).

**Cómo:** acarrear usa un clip que ya estaba. Tejer y moler no existían en las bibliotecas: se calculan una vez moviendo las manos sobre la labor. Cuesta unos 6 ms por gesto y altura de cuerpo.

**Alternativa descartada:** cambiar solo la animación. Sin sitio fijo, el gesto caería lejos del objeto.

**Falta:** el resto de vecinos, que siguen con el gesto de cosechar, si la muestra convence. Después se regraban los planos del avance.

## 2026-12-23 — Avance corto: guion y primer montaje

**Decisión del responsable:** preparar un vídeo promocional, empezando por el guion.

**Hecho:** [guion de 36 s](avance_corto.md), aprobado con sus cinco propuestas (V1–V5), y cuatro vídeos: vertical y horizontal, de 36 y 15 s. Se graban y se montan con dos herramientas, sin tocar el juego.

**De paso:** componer los planos destapó dos fallos que ninguna prueba veía, el resplandor de los fuegos y los vecinos en el río. Van corregidos aparte.

**Por qué corto y ahora:** la fase 1 ya se puede enseñar; la batalla de Carmenca se va a rehacer. El tráiler completo espera a tenerla.

**Alternativa descartada:** recuperar el tráiler del 2026-11-19. Contaba la trama retirada.

## 2026-12-23 — Corrección: el resplandor de los fuegos chancas

**Se vio** al probar encuadres para el avance: desde el mirador, de noche, el humo encendido era una mancha roja de bordes verticales.

**Causa:** las cuatro tarjetas de humo están medidas para verse a 300 m, desde el arrabal. A 42 m se suman hasta saturar.

**Hecho:** el humo se atenúa por debajo de 130 m y el brillo cae más suave hacia el borde. Desde el arrabal conserva el efecto. [Antes y después](../campaigns/01_pachacutec/documentation/img/fuegos_chancas/antes_despues.jpg). Mismas dos llamadas de dibujo.

## 2026-12-23 — Corrección: vecinos dentro del río

**Se vio** al probar encuadres para el avance: la madre estaba de pie en el río, en la calle del arrabal.

**Causa:** el puesto `arrabal_calle` caía a 3,4 m del eje del río regional, que mide 9 m de ancho. Lo usan siete vecinos. La corrección de la acequia solo miraba la acequia.

**Hecho:** el puesto pasa 14 m más cerca de las casas. `day_turns_check` comprueba ahora que nadie tenga su sitio en el río, en las tres jornadas y las tres fases; con el dato anterior fallaba con cinco vecinos.

**Sin resolver:** el río separa el arrabal de la plaza sin puente ni vado a la vista, así que quien va de un lado a otro lo cruza andando por el agua. Hace falta decidir cómo se cruza. Resuelto el mismo día con los vados.

## 2026-12-23 — Corrección: el navmesh no se apoyaba en el suelo

**Se vio** al revisar cómo se usan los addons.

**Causa:** `TerrainNavmesh` horneaba con `get_height`, el dato crudo de la heightmap, y no con la superficie interpolada que se pisa. Las cintas de los caminos ya se habían corregido por lo mismo en F2; el navmesh no.

**Hecho:** usa `get_surface_height`. El desvío máximo baja de 2,76 a 0,92 m. En la quebrada (S4) los escalones falsos abrían huecos: la superficie transitable pasa del 90,7 al 99,9 % y sus polígonos, de 3.255 a 205. En los otros cinco sectores la superficie no cambia. `route_network_check` vigila ahora el desvío.

**Al cambiar las rutas salieron dos cosas.** Una ruta pisa unos 10 cm la esquina de un huerto, que se recorta sin margen. Se probó a darles entre 0,1 y 0,3 m: con poco no basta y con más se cierra el paso junto a una casa. Se deja, y `neighborhood_check` admite 0,25 m en el borde de un huerto; con muros y cocinas sigue igual de estricta. Y `region_walkthrough_check` exigía ocho lugares descubiertos, un número que dependía del zigzag anterior; la ruta, más recta, roza seis. Ahora exige que se descubra todo lugar a cuyo radio llega.

**Límite:** los vecinos ya tomaban la altura del terreno al andar, así que a la vista no cambia nada en la ciudad. El metro que queda viene del horneado cada 6 m.

## 2026-12-23 — Quien pide algo lo pide cada día de otra manera

**Decisión del responsable:** extender las jornadas a quienes dan encargos y pistas.

**Hecho:** la primera línea de 40 conversaciones tiene ahora tres formas, una por jornada (80 textos nuevos, PCH-057). `DialogueNode` gana `day_texts`; Core solo recibe el número de la jornada y no sabe de campañas. Opciones, efectos y pistas no cambian.

**Criterio de escritura:** se puede hablar con alguien por primera vez en cualquier jornada, así que cada variante dice por sí sola qué hace falta y dónde.

**Límite:** cambia la primera línea, no el resto de la conversación. Tras aceptar un encargo y antes de cumplirlo, el vecino lo vuelve a pedir, como antes.

## 2026-12-23 — Corrección: todos los días eran el mismo

**Lo vio el responsable jugando la fase 1:** al despertar, los vecinos hacen y dicen lo mismo que el día anterior.

**Causa:** el horario dependía de la hora y de la fase, nunca del día, y siempre se despierta a las 8:00. Medido: los 28 vecinos, en tres horas del día, repetían 84 de 84 puestos. Solo la madre y la hermana cambiaban de conversación. Había además entre 3 y 5 frases de ambiente por fase y actividad. docs/11 §7.2 ya pedía la condición de día.

**Hecho:** una condición nueva, `jornada`, que alterna tres días. Dieciocho vecinos cambian de sitio o de tarea; la guardia del camino y el corrillo de la plaza se mantienen, pero no siempre con la misma gente. 42 frases nuevas y 18 respuestas (PCH-057). De un día al siguiente cambian ahora 18 vecinos en paz, 13–15 con la noticia y 16–17 en guerra. Prueba nueva: `day_turns_check.gd`.

**Se queda igual a propósito:** quien da un encargo o un rumor sigue donde el diario dice, y repite su petición hasta que se cumple.

**Alternativa descartada:** sortear el sitio cada día. No se podría probar que nadie acaba encima de otro ni en un muro.

## 2026-12-23 — Corrección: vecinos dentro de la acequia

**Lo vio el responsable jugando la fase 1:** una persona metida en el canal del Cusco.

**Causa:** el mapa de paso de los vecinos recortaba casas, puestos y santuario, pero no la acequia. Al vestirla en la Z3 pasó de cinta pintada a canal con agua y bordes, y nadie lo cerró. De 112 rutas que la cruzan, 110 iban por el agua. La prueba de la Z3 miraba que hubiera losas en los caminos, no que los vecinos las usaran.

**Hecho:** el canal se recorta del mapa de paso, salvo en las losas. El trazado y los pasos viven ahora en `cusco_canal.gd`, que usan el dibujo y el mapa. Se añaden dos pasos de losa, en el oeste y en el este: con uno solo había rodeos de hasta 90 m; ahora el mayor es de unos 54 m, y ahí también cuentan las casas. Prueba nueva: `canal_check.gd`.

**Límite:** el jugador sí puede meterse en el agua; esto solo guía a los vecinos.

## 2026-12-23 — F4 4.3: propuesta de detalle de Carmenca

**Hecho:** [detalle del bloque](fases/F4-3-carmenca.md), con nueve decisiones para el responsable. No se ha tocado código.

**Lo que mostró la revisión de la batalla actual:** el jugador ataca el campamento, cuando las crónicas y la biblia cuentan que se defiende el arrabal; los fosos quedan a unos 300 m del combate y solo cuentan dos de los cuatro; con el jugador quieto, los aliados ganan solos en 50–70 s; y ganar no cambia nada en la ciudad. Que los aliados ganen solos lo exigía la propia prueba de la slice, para descartar atascos.

**Riesgo señalado:** el arrabal ya está por debajo de 60 FPS en `guerra` sin batalla. La primera tarea es medirlo.

**Veredicto del responsable (2026-12-23):** de acuerdo con las nueve. Lo que más cambia: se defiende el arrabal en vez de asaltar el campamento, los chancas huyen, los vecinos caen heridos y desaparece el estandarte. El bloque no empieza hasta que juegue la fase 1.

**Corrección:** la tabla de docs/11 §8.4 daba una misión a la fase 2 y sumaba 11; D5 fijó dos.

## 2026-12-23 — F4 4.7: interiores y objetos (Z5)

**Hecho:** las cuatro salas tienen muros de piedra y barro, techo de paja y enseres propios. Fosos, pila del agua, cargas de los encargos, atados, casas cerradas y manta terminada dejan de ser cajas.

**Decisiones:** el aspecto de las salas vive en la campaña (`InteriorArt`); `InteriorRoom`, en `core/`, conserva la sala, las colisiones y el lecho utilizable. Encargos y puntos de misión admiten un modelo en sus datos; sin él siguen dibujando una caja. El asiento se aparta de la puerta de salida.

**Fosos:** el terreno no se cava. La primera versión, a nivel, parecía un pedestal en la ladera; ahora el borde de tierra sigue la pendiente.

**Rendimiento:** la primera versión dibujaba cada enser aparte y la sombra del fuego los repetía: hasta 136 draw calls en total dentro de una sala. Unidos en una malla y sin esa sombra, cada sala aporta entre 2 y 10, bajo el tope de 15 de F3. Detalle en [docs/08](08_entorno_y_rendimiento.md).

**Veredicto del responsable (2026-12-23):** convencen. **Pendiente:** el texto de la ficha PCH-056.

## 2026-12-23 — F4 4.7: trueque, taller y almacén (Z4)

**Hecho:** seis puestos de palos y paja con cosecha, telas o loza; el taller, con sus dos casas, una pirca, dos telares y un tendedero; y el almacén, con cuatro filas de tres cuartos de piedra. Los costales que ponen las fases del mundo ya son costales.

**Decisiones:** cada puesto mira ladera arriba, para entrar a ras de suelo, así que su huella gira respecto a la maqueta. El almacén pasa de un bloque de 12 × 4 m a tres cuartos escalonados en la misma planta. El taller se describe como un barrio más, solo con datos. `PhaseProp` admite un modelo; sin él sigue dibujando una caja.

**Error cazado por la prueba:** en un puesto, el escalón de la tarima no dejaba entrar. `trade_check` entra andando en los seis. También se cubre la partida guardada donde ahora hay una tarima.

**Rendimiento:** 71 FPS en `noticia` y 62 en `guerra`. La primera versión copiaba el cuarto del almacén en cada fila y gastaba 13 MB; repetir una sola malla lo deja en 5. Tres pasadas dieron entre 45 y 58 FPS con otros programas usando la gráfica; la versión anterior también bajó, a 48 y 52. Detalle en [docs/08](08_entorno_y_rendimiento.md).

**Veredicto del responsable (2026-12-23):** convence. **Pendiente:** el texto de la ficha PCH-055.

## 2026-12-23 — F4 4.7: plaza, acequia y santuario (Z3)

**Hecho:** plaza de tierra con losas y borde de piedra; acequia con agua, borde y pasos; terraza de piedra con escalinata, pirca y recinto de barro ocre con techo de paja, sin oro (K2).

**Errores que ya estaban:** desde que se vistió el arrabal, la acequia se pintaba como camino de tierra, sin agua. La escalinata del santuario acababa en el aire y contra un muro cerrado. Los dos están corregidos.

**Decisiones:** el recinto pasa de 12 × 8 a 10 × 6 m y la pirca de 1,6 a 1,1 m, para dejar un rellano y que el barro se vea desde abajo. La terraza se recorta del navmesh: antes una ruta de vecino podía atravesarla. Los bordes de la acequia no tienen colisión, para no cortar el paso.

**Error cazado por la prueba:** un resalte de 14 cm en el último escalón impedía entrar. `sanctuary_check` sube andando.

**Veredicto del responsable (2026-12-23):** convence. **Pendiente:** el texto de la ficha PCH-054.

## 2026-12-23 — F4 4.7: el Cusco se carga sin tirón

**Corrección:** la entrada de Z2 decía que montar la ciudad costaba unos 310 ms. Esa cifra se midió sin ventana. Con ventana y llegando desde lejos, el juego se paraba **1,3 segundos**.

**Causa:** al unir mallas, `SurfaceTool.append_from` y `surface_get_arrays` las leen de la gráfica y la hacen esperar; eran cientos de lecturas. `MeshPile` las une con los datos que ya están en memoria.

**Reparto:** la ciudad se carga a más de 500 m y se viste por partes (`DressingQueue`, 4 ms por fotograma). Si el jugador está a menos de 400 m, se termina en el acto. `SectorStreamer` monta un sector por fotograma, y no todos los que estén listos.

**Resultado:** el peor fotograma al llegar baja de 1.330 a unos 30 ms, con el mismo aspecto. Compartir la malla de piedra entre todos los muros libera además 23 MB de memoria de vídeo.

**Error cazado por las fotos:** la cola medía la distancia con la altura incluida y vestía por partes también con el jugador dentro. `city_dressing_check` lo cubre.

## 2026-12-23 — F4 4.7: los demás barrios del Cusco (Z2)

**Decisión del responsable:** la muestra del sudeste convence.

**Qué se hizo:** las 17 casas restantes, en cuatro barrios con trazados distintos: tres recintos escalonados y una plazuela al sudoeste; un solo patio grande para cuatro familias al nordeste; tres casas en fila al este; y dos corrales redondeados en la ladera. Una segunda cocina, enlucida, alterna con la primera. En las laderas que caen al este los surcos siguen la curva de nivel.

**Los senderos brillaban con el sol bajo:** el suelo pisado se iluminaba como si fuera horizontal y además reflejaba. Ahora usa la inclinación real y no refleja. Cambia también los caminos del arrabal y de la región.

**De lejos, cada barrio es una sola pieza** (`visibility_parent`), y sus suelos pisados, una malla. Sin eso se llegaba a 341 draw calls de 350, y faltan la plaza y el santuario; queda en 261.

**Carga:** montar la ciudad pasó de 89 a 563 ms, porque cada mata de hierba recalculaba todos los muros. Con esas plantas guardadas baja a unos 310 ms. Sigue siendo un tirón al entrar en el sector: repartirlo en varios fotogramas queda **pendiente**.

**Prueba intermitente corregida:** `region_walkthrough_check` pedía la ruta antes de que se unieran las regiones y fallaba 2 de cada 8 veces con el equipo cargado. Ahora espera a los cinco enlaces.

**Descartado:** dar 40 cm de margen a los huertos en el navmesh. Cerraba el paso alrededor de tres casas.

**Veredicto:** aprobado el 2026-12-23.

## 2026-12-23 — F4 4.7: muestra del barrio del sudeste (Z1)

**Decisión del responsable:** aprobadas las tres recomendaciones del [plan](fases/F4-7-arte-del-cusco.md): agrupar las casas en patios (K1), santuario de piedra y barro sin oro (K2) y empezar por el sudeste (K3).

**Qué se hizo:** nueve casas en siete patios de pirca, con nueve cocinas, nueve huertos, senderos y una plazuela. Las casas, las puertas y las misiones no se mueven. La disputa de la pirca queda dentro de un patio que comparten las dos casas enfrentadas.

**El trazado es un dato** (`data/barrios/`) que leen el arte, la colisión y el navmesh: un muro no puede verse en un sitio y chocar en otro.

**Rendimiento:** la primera versión gastaba 6 ms de gráfica más que el prado. El detalle de pircas, huertos e ichu se corta ahora antes, y a distancia las casas son siluetas de 124 triángulos: queda en 2–4 ms.

**Partidas anteriores:** quien guardó donde ahora hay un muro o una cocina aparece al lado.

**Veredicto:** aprobado el 2026-12-23.

## 2026-12-22 — F4 4.7: plan de arte del resto del Cusco (propuesta)

**Qué se hizo:** se fotografió y midió lo que sigue en maqueta y se escribió el [plan por zonas](fases/F4-7-arte-del-cusco.md). No se construyó nada.

**Lo que cambió el plan:** las fotos a pie de calle muestran una ciudad vacía, con casas sueltas cada 30 m sobre la hierba. Vestir las cajas no lo arregla; la primera decisión es si se agrupan en patios.

**Veredicto:** aprobadas las tres recomendaciones.

## 2026-12-22 — F4 4.7: el elenco completo del Cusco

**Qué se hizo:** los 28 vecinos llevan modelo. Doce personas propias y ocho variantes de tela, piel y pelo para los 16 sin nombre. El generador suma rasgos de la cara, trenzas por delante, gorros, paños, chuspas y atados.

**Primero, el margen:** el piloto dejaba 3 órdenes de dibujo libres. Al medir por partes, los vecinos resultaron baratos y el terreno caro: dibujaba una llanura infinita fuera de la región que no se ve desde ningún sitio. Sin ella, y con los sectores lejanos agrupados, el juego va más rápido con 28 personas que antes con tres.

**Alternativas:** repartir un atlas entre varios vecinos ahorraba menos y obligaba a repetir ropa.

**Defectos corregidos por el camino:** faltaba la pantorrilla bajo la falda al agacharse, también en la madre y la hermana del piloto; la rodilla atravesaba la tela al andar.

**Una carrera que ya estaba:** los enlaces entre sectores se colocaban a veces antes de que el Cusco estuviera listo; el suyo caía a 92 m y la ruta del Cusco a la frontera se cortaba. Salió al cargar más rápido. Ahora un enlace solo se acepta a menos de 10 m de su punto; si no, se reintenta. Ocho ejecuciones seguidas correctas, cuando antes fallaban tres de cuatro.

**Prueba lenta:** `test_someone_is_always_home` releía a la familia del disco en cada minuto del día; con modelos tardaba cuatro minutos. Ahora la lee una vez y comprueba lo mismo.

**Veredicto:** aprobado por el responsable («me convence»).

## 2026-12-22 — F4 4.7: piloto de tres vecinos

**Decisión del responsable:** personas con cara, partiendo de los cuerpos de Quaternius retirados el 2026-11-18, corregidas. Se le ofrecieron también los maniquíes vestidos y buscar otra base.

**Por qué no se restauró lo antiguo:** la cara base es agradable; la endurecían las cejas y las texturas pintadas encima. La ropa copiaba la musculatura y cada persona eran cinco piezas. Se escribió un generador nuevo, `pch_vecinos.py`, en lugar de recuperar los tres anteriores (4.500 líneas).

**Qué se hizo:** ropa que cuelga sobre la postura de espera, cuerpos más estrechos, una malla y un material por persona. `NpcLook` (Core) enlaza modelo, atlas y talla desde los datos del vecino; sin él, el actor sigue usando la figura de colores. `NpcClips` comparte las animaciones y quita la guardia de combate de las esperas.

**Desvío:** se había previsto una figura sencilla para lejos. No hace falta: con una pieza por persona costaría lo mismo. De lejos se congela el gesto y se quita la sombra.

**Veredicto:** aprobado por el responsable («me convencen»). Sigue ganar margen de rendimiento y vestir a los otros 25.

## 2026-12-22 — F4 4.7: piloto de arte en el arrabal

**Por qué ahora:** el responsable intentó jugar la fase 1 en maqueta y le resultó horrible. Así no se puede juzgar si el juego engancha. El arte pasa delante; la partida cronometrada y las misiones nuevas esperan.

**Dirección:** realismo sencillo, elegida por el responsable. Lo que más molestaba eran las casas, los objetos, el paisaje y la luz.

**Qué se hizo:** diez casas de piedra y paja, pircas de piedra suelta, hierba y roca con textura, senderos de borde roto, ichu, queñuas, enseres, humo y nubes. Se aprovecharon el generador de modelos y las texturas que quedaron sin uso con la redefinición.

**Lo jugable no cambia:** `ArrabalArt` oculta las cajas y conserva su colisión, sus huellas y sus puertas. Las queñuas añaden nueve troncos con colisión, fuera de los pasos.

**La luz era parte del problema:** el sol tenía un rumbo fijo y la montaña tapaba el arrabal por la mañana y por la tarde. Ahora sale por el este, culmina al norte y se pone por el oeste. Afecta a toda la región, igual que el terreno, los caminos, el agua y el cielo.

**Límite:** quedan 5 draw calls de margen en `guerra`. Extender esto a todo el Cusco pide agrupar más.

**Veredicto:** aprobado por el responsable sobre las [imágenes](../campaigns/01_pachacutec/documentation/guia_visual.md) («me convence»). Siguen los personajes.

## 2026-12-22 — F4 4.2.12: el dibujo del Cusco y la partida cronometrada

**El problema:** desde el almacén se dibujaban 621 órdenes, con un límite de 350. La medición oficial decía 253 porque usa una sola cámara fija.

**Qué se hizo:** `BlockoutBatch` junta las cajas quietas del Cusco y de los fosos en una malla por zona. El peor punto baja a 296. Colisiones, nodos e imagen no cambian.

**Alternativas:** acortar la distancia de las sombras o dejar de dibujar casas lejanas habría cambiado lo que se ve. Las puertas quedan sin fusionar porque el resaltado al mirarlas necesita su malla.

**Es para el blockout:** cuando lleguen las casas definitivas habrá que decidir de nuevo cómo se agrupan. Quedan 54 órdenes de margen.

**La partida cronometrada no habría dejado datos:** el registro de sesión buscaba los cinco actos retirados y ninguna misión anotaba nada. Ahora anota misiones, decisiones, lugares y pausas, y `session_duration.py` da la duración de cada misión. También perdía las marcas a partir del minuto 100.

**Sin cerrar:** los FPS se midieron con el equipo ocupado y no valen como cierre.

## 2026-12-22 — F4 4.2.11: la memoria de la fase 1

**Qué se añade:** doce notas del diario, siete de lugares y cinco de la historia. Cada una lleva su sello (H, A, R o N) y la ficha que la sostiene. No hizo falta ninguna ficha nueva.

**De código a datos:** la única nota de lugar que había estaba escrita en el código. Ahora todas están en `data/memoria/` y se abren con un lugar o con una bandera.

**Corregido, la casa del ayllu:** el POI-21 esperaba que una misión lo descubriera y ninguna lo hacía, así que no se podía descubrir. Ahora basta con llegar.

**Corregido, dos nombres en pantalla:** los textos decían «Coricancha» y «mercado». PCH-027 reserva el primero para después de 1438 y pide no nombrar una institución de mercado. Se dice «santuario» y «puestos de trueque». En la documentación interna los lugares conservan su nombre.

**El sello, en palabras:** el responsable pidió cambiar la letra suelta. El diario dice «Documentado», «Arqueología», «Reconstrucción» o «Ficción»; en los datos siguen siendo H, A, R y N.

**Para que no se repita:** `test_phase_content` falla si falta un texto, si una ficha citada no existe o espera aprobación, o si vuelve uno de esos dos nombres.

**Límite conocido:** una partida antigua que ya hubiera pasado M02 no recibe la nota de la marcha del inca.

## 2026-12-22 — F4 4.2.10: los encargos del barrio

**Qué se hace:** seis encargos que se repiten una vez al día. Se coge algo en un sitio y se deja en otro.

**Sin conversación, a propósito:** los vecinos que los pedían ya cambian de charla con las misiones, el agua y el almacén. Un encargo pedido hablando habría competido con ellas. Lo cuenta una nota del diario y se ve en el mundo.

**Agua, lana y maíz comparten sitio con M01:** los puntos de la misión se quedan como están y los diarios se colocan al terminarla, un poco más anchos para que el jugador los enfoque antes.

**Para no bloquear a nadie:** la carga se puede devolver y dormir no la quita. El día que cuenta es el de la entrega.

**Medido:** suman 6 draw calls como máximo junto a la pila y 3 ante la casa. No se dibujan a más de 60 m.

## 2026-12-22 — F4 4.2.9 (segunda parte): la cuenta del almacén

**Decisión del responsable:** antes de la guerra no hay depósitos del Inca, sino un almacén del ayllu. Se cambia el nombre del POI-22 y los textos del encargo del maíz. La alternativa era recortar la secundaria. Los identificadores `s01_deposito` y `depositos` se conservan: cambiarlos no aporta nada al jugador.

**Qué se hace:** el principal quiere llevarse el maíz antes de irse. Se puede callar, avisar a Chanan o plantarse; no decir nada a tiempo es callar. Quedan ninguno, dos o cuatro costales.

**Quién manda sobre el agricultor:** el turno del agua también le cambia la conversación. Desde la noticia manda el almacén, se decida lo que se decida y cuando se decida del agua.

**Corregido por una captura:** el costal que se sube en M01 seguía junto al almacén «vacío».

**Medido:** el punto peor de S1 es ahora este, con 524 draw calls antes de poner los costales. Suman 2.

## 2026-12-22 — F4 4.2.9 (primera parte): la pirca entre dos casas

**Qué se hace:** dos vecinos riñen por dónde iba su muro y Yauri lo levanta. No hay menú: decide la primera piedra. El vecino se marcha en M03 en cualquier caso, así que el patio que se le dio queda vacío.

**Por datos:** una pirca puede tener un trazo rival que la descarta. Lo que dice cada uno sale de una condición de mundo nueva, `pirca`, con el sistema que ya usaban la madre y la hermana. POI-21 tiene puerta e interior.

**Por qué va sola:** la otra secundaria, la del depósito, necesitaba ficha antes de escribirse. La fuente apareció y contradice la premisa: en Betanzos los primeros depósitos públicos se hacen después de la guerra. Queda propuesta como PCH-050 y no se escribe nada hasta que el responsable decida. Afecta también a lo ya hecho: el encargo del maíz de M01 sube grano a «los depósitos» en la fase `paz`.

**Medido:** la secundaria suma 7 draw calls como máximo desde el propio patio. Ese punto ya estaba en 488, el peor visto en S1; va con lo demás a 4.2.12.

## 2026-12-22 — F4 4.2.8: la partida y la hermana

**Qué se hace:** M03 gana una etapa antes de «Me quedo». La madre pregunta qué hacer con la hermana; según la respuesta se va con los parientes o se queda.

**Nadie desaparece delante del jugador:** el cambio espera a que termine de hablar y salga de casa. Entonces se ve marchar a los parientes.

**La conversación de misión manda sobre la del día:** la madre y la hermana cambian de charla cada mañana. Sin esto, pasar la noche sin decidir habría borrado la pregunta y bloqueado la misión.

**Quién se va:** el principal y dos vecinos, siempre. Con lo decidido en M02 se suman cuatro. Se cierran tres casas o cinco.

**Fallo de 4.2.6 corregido:** al cargar una partida anterior a la pirca salía el aviso de haberla terminado.

**Lo que enseñó la medición:** S1 no mide 253 draw calls en todas partes. Mirando alrededor, el mercado llega a 419 y ya llegaba antes de 4.2. Los objetos de fase se dejan de dibujar a 80 m: sin eso, las casas cerradas sumaban unos 20 desde la plaza y el mercado. Lo demás viene de antes y se propone para 4.2.12.

## 2026-12-22 — F4 4.2.7: lo que trae el camino

**Qué se hace:** M02 en tres etapas: oír al mensajero, escuchar tres rumores y subir al mirador, y decidir a quién se cuenta. La noticia se abre al empezar M02 y ya no con La partida.

**La calle cambia con la decisión:** si se avisa al barrio, cuatro vecinos se van y tres se reúnen en el arrabal; si se calla, no falta nadie y los corrillos sospechan. Los horarios, las frases y las ausencias pueden preguntar ahora por `aviso`, igual que preguntaban por `fase`. Se descarta escribirlo en el código de la misión: 4.2.8 necesitará lo mismo para las casas cerradas.

**El campamento no está en la mañana corriente:** antes se podía ver desde el primer minuto. Las tiendas y el mirador se abren con la noticia.

**Los fuegos:** la loma tapa el campamento desde el arrabal; se comprobó con el terreno. Lo que se ve es humo iluminado por encima. Se descarta poner hogueras en la loma, porque quedarían junto al mirador sin nadie que las cuide.

**Los rumores los cuentan vecinos sin nombre:** la molendera y el agricultor ya llevan el turno del agua, y cambiarles la conversación podía cortar esa secundaria.

**Partidas anteriores:** quien iba por La partida o más allá tiene M02 por hecha, sin decisión y sin ausencias.

## 2026-12-22 — F4 4.2.6: la pirca caída y el oficio

**Qué se hace:** M01 pide ahora cuatro cosas. La nueva es levantar un tramo caído de la pirca del norte, detrás de la casa de Yauri: tres usos, tres hiladas. Se puede dejar a medias y guardar.

**Por qué ahí:** es un hueco en un muro que ya existía, se explica con una frase («detrás de tu casa») y queda fuera de las rutas de los vecinos. Se descarta un muro suelto en mitad del barrio: el navmesh no conoce las obras del jugador y los vecinos lo atravesarían.

**Sin pedido previo:** es su oficio, así que puede empezarla antes de hablar con Chanan.

**Partidas anteriores:** quien ya pasó de M01 encuentra el muro en pie. Quien la tenga a medias tendrá que levantarlo.

**Textos:** la molendera manda a la pila (E5). Chanan ya no anuncia la guerra en M01: el detalle aprobado la describe como un día corriente, y la noticia es de M02. Hasta 4.2.7, la partida del Inca llega con menos aviso que antes.

**Datos:** las pircas se declaran en `data/pircas/`; la de `s01_pirca` (4.2.9) usará el mismo sistema.

## 2026-12-22 — F4 4.2.5: vecinos que trabajan y conversan

**Qué se ve:** quien trabaja se inclina sobre la tarea, quien descansa se sienta, quien vigila mira a los lados y quien conversa lo hace cara a cara con otro. Son gestos de blockout: la cápsula de siempre con unos brazos.

**Parejas:** se forman por orden de alta entre quienes conversan en la misma ancla. Dependen solo de la hora y la fase, así que no se guardan. Se descarta fijarlas en los datos: habría que revisarlas cada vez que alguien falta en una fase. Catorce franjas de trabajo pasan a conversación y seis vecinos charlan de 17 a 20 h; ningún vecino cambia de sitio.

**Frases:** una cada vez, sobre quien habla, a menos de 9 m. Hay de 9 a 16 s de silencio entre ellas y 40 s por vecino. Ninguna se repite mientras queden otras de su grupo. Callan en diálogo, en combate y dentro de casa. Se muestran sobre el vecino y no en los subtítulos, que son de las misiones y no dicen quién habla.

**Rendimiento:** en tres puntos de la ciudad, 261, 344 y 322 draw calls, frente a 262, 347 y 326 de antes; los brazos se compensan compartiendo la malla del cuerpo. El mercado sigue a seis del límite de 350: el arte que entre ahí tendrá que ahorrar antes. FPS sin medir, porque la máquina estaba ocupada por otros programas.

## 2026-12-22 — F4 4.2.4: la casa de Yauri

**Decisión del responsable:** el protagonista se llama **Yauri** (E6). Es ficción: no se encontró fuente que lo registre como nombre de persona de la época (PCH-043).

**Quién está en casa:** la madre y la hermana son dos vecinas más, por datos, y salen a la calle a sus horas. Sus rutinas se solapan para que siempre haya alguien dentro. Se descarta colocarlas fijas en la sala: estarían en casa y en la calle a la vez. Al llegar a su puerta dejan de verse fuera; si el jugador está delante, llegan andando.

**Qué dicen:** dos conversaciones por cada una de las tres primeras fases y por persona, que se alternan cada día. Un diálogo no podía variar su entrada según el estado; se elige el grafo por datos (`NpcTalk`) en vez de añadir condiciones a cada nodo. Posguerra y obra aún no tienen conversación propia: ninguna misión llega hoy a esas fases, y la escribirá el bloque que las abra.

**Fichas:** el responsable aprueba PCH-043 y PCH-045 el 2026-12-22, como ficción y reconstrucción.

**Sin nombre propio para ellas:** «Tu madre» y «Tu hermana». Inventarles uno es canon y no se había pedido.

**Defecto corregido:** pulsar la acción en pleno salto ante cualquier puerta expulsaba al jugador al punto de partida, con el juego creyendo que seguía dentro. El rescate por caída tomaba la sala, 400 m bajo el terreno, por un hueco. Andando no ocurría, y por eso no se vio en la prueba de F3. Lo descubrió una captura, no una prueba; `family_home_check` lo cubre ahora.

## 2026-12-22 — F4 4.2.3: misiones por datos y guardado versión 2

**Decisión:** `m01` se separa en tres misiones con archivo propio: `m01` (La mañana del arrabal), `m03` (La partida) y `m04` (Carmenca, primera de la fase 2). `m02` queda reservada para 4.2.7. `data/missions/catalogo.tres` fija el orden. Cada etapa declara qué pide, qué dice cada vecino, qué fase abre, su aviso y su escena; los puntos de encargo también son datos. Se juega igual que antes.

**Avance:** cada misión tiene dos banderas, etapa y final. El final va aparte para que añadir etapas a una misión —la pirca de M01, en 4.2.6— no reabra las partidas que ya la terminaron. Una misión nueva que queda por detrás de la actual se da por hecha, sin entrada en el diario.

**Guardado versión 2:** `SaveManager` deja que cada campaña registre su conversión, porque Core no conoce misiones. La alternativa, reconocer las banderas viejas al cargar, se descarta: `m01_etapa = 2` significaría dos cosas en cuanto M01 tenga una segunda etapa.

**Evidencia:** cuatro partidas auténticas, generadas con el código del final de 4.1 y guardadas en `tests/fixtures/saves_v1/`, se retoman en su misión con diario, fase y conversación.

**Sin cambiar:** las banderas `m01_queda` y `m01_victoria` y las claves de texto `PCH_M01_…` conservan su nombre aunque ahora pertenezcan a `m03` y `m04`. Renombrarlas no aporta nada al jugador y obligaría a otra conversión.

## 2026-12-22 — F4 4.2.2: fases del mundo por datos

**Decisión:** las cinco fases (D8) son una lista cerrada en `WorldPhases` y cada sector declara en `data/sector_phases/` quién falta y qué objetos aparecen. Las rutinas usan las condiciones que `ScheduleEntry` ya tenía y nadie alimentaba (`fase = 1`). `PhaseController` lo aplica sin recargar el sector y lleva la fase a los descubrimientos.

**Qué se ve en la noticia:** dos vecinos vigilan el camino del oeste, dos dejan el mercado por un corrillo en la plaza y hay cuatro atados junto a casas del arrabal (PCH-045). En la guerra solo sigue la vigilancia: su contenido es de 4.3.

**Cuándo empieza:** hoy, con la partida. Pasará a la llegada del mensajero en 4.2.7.

**Autoguardado:** al avanzar de fase, y solo cuando no hay diálogo, descanso ni combate. No se guarda al cargar, para que abrir una ranura manual no pise la automática, ni al empezar otra partida.

**Corrección:** el detalle de 4.2 decía que bastaba con esto para descubrir POI-21. Ese lugar se descubre por misión; la fase solo lo abre. Se cumple en 4.2.9.

**Sin uso todavía:** ningún sector declara ausentes. El mecanismo está probado y lo estrena M03 (4.2.8).

## 2026-12-22 — F4 4.2.1: la población del Cusco sale de recursos

**Decisión:** los 24 vecinos pasan de `city_population.gd` a un archivo cada uno en `data/npcs/`, y las once anclas a `data/populations/s1_cusco.tres`, que lista a los vecinos en orden. Añadir uno ya no toca código. `PopulationDefinition` (Core) valida los datos.

**Por qué una lista y no leer la carpeta:** el puesto de cada vecino alrededor de su ancla depende del orden de alta. Leer la carpeta por orden alfabético habría movido a casi todos. Una prueba exige que ningún archivo quede sin listar.

**Trampa evitada:** la misión cambia el diálogo de un vecino escribiendo en su definición. Antes se creaba de nuevo en cada partida; un recurso cargado se comparte, y el cambio habría pasado a la partida siguiente. Cada partida trabaja sobre copias.

**Evidencia:** definiciones, anclas y puestos a ocho horas del día, idénticos antes y después (216 líneas comparadas).

## 2026-12-22 — F4: detalle del bloque 4.2, aprobado

**Qué se entrega:** el [detalle de la fase 1 completa](fases/F4-2-fase-1.md): tres misiones, dos secundarias nuevas, seis encargos, tres acontecimientos, doce tareas y seis decisiones para el responsable (E1–E6). **El responsable aceptó E1–E5 el mismo día**; el nombre del protagonista (E6) queda pendiente.

**Qué se encontró al prepararlo:**

- `DiscoveryService.world_stage` se queda en 0 durante el juego, así que POI-21 y POI-22, que se abren en la fase 1 del mundo, no se pueden descubrir. Se arregla en 4.2.2.
- La nota de 4.1.5 sobre los vecinos y el navmesh era falsa y se corrige abajo. Una sonda de los 110 trayectos entre las once anclas del Cusco da 110 llegadas y ningún cruce de casa.
- El depósito del Cusco (POI-22) no tiene ficha en el registro histórico; hace falta antes de escribir su secundaria.

**Alternativa considerada:** esperar al piloto de arte, como ordena la ficha de F4 §5. Se descarta (E1), porque el piloto depende de referencias que aún no están.

## 2026-12-21 — F4 4.1.8: la formación sigue el movimiento, no la mirada

**Decisión (D7):** por encima de 0,6 m/s el rumbo de la formación es la dirección en que se mueve el jugador. Caminando de espaldas, los puestos quedan delante de sus ojos y no en su camino.

**Desviación respecto a lo acordado.** La tarea decía «según la vista en reposo». No se hizo así: en reposo se **conserva el último rumbo**, y la vista solo decide cuando no hay rumbo previo (arranque, teletransporte). Seguir la vista en reposo reabriría el fallo corregido en la cuarta revisión de F3, en que los seis aliados orbitaban cada vez que el jugador miraba alrededor, y chocaría con el criterio «sin temblor» de la propia tarea. **El responsable confirmó conservar el rumbo el 2026-12-22.**

**Evidencia:** en el tramo de retroceso de `carmenca_flow_check` (cinco segundos de espaldas con la entrada real), la menor distancia jugador–aliado pasa de 0,76 m (contacto) a 1,10 m, y la formación queda quieta después.

**Consecuencias:** al arrancar de espaldas los aliados están todavía en el camino y tienen que apartarse; 1,10 m es holgura, no distancia de formación. Un cambio brusco de dirección reorienta la formación de golpe, igual que antes un giro brusco de ratón.

## 2026-12-21 — F4 4.1.7: puntero suelto mientras el diálogo ofrece opciones

**Decisión (D7):** las opciones de un diálogo son botones, pero el ratón seguía capturado y solo se podían elegir con 1–4. `DialoguePresenter` avisa al jugador cuando una línea trae opciones; `MouseCapture` muestra el puntero y lo vuelve a capturar cuando la línea siguiente no las trae o el diálogo se cierra, aunque los controles sigan bloqueados.

**Alternativas consideradas:** soltar el puntero durante todo el diálogo; se descarta porque en las líneas sin opciones no hay nada que pulsar y el puntero estorba sobre el encuadre.

**Consecuencias:** mientras se elige, un clic fuera de los botones no recaptura. Las teclas 1–4 siguen funcionando. No verificado con ratón real: las pruebas interceptan el modo de ratón, que en headless no existe.

## 2026-12-21 — F4 4.1.6: guardado manual desde la pausa

**Decisión (D7):** la pausa ofrece «Guardar partida» en tres ranuras (`manual_1`–`manual_3`) junto a la automática; la portada añade «Cargar partida» y «Continuar» carga la más reciente, sea manual o automática.

**Cómo queda repartido.** El menú de pausa es de Core y no conoce campañas: busca en el árbol un `ManualSaveHost` y le pregunta si se puede guardar ahora. `CampaignSession` hereda de él y decide: rechaza en batalla, con un diálogo abierto o con el aviso de descanso en pantalla, y lo explica con un texto. `SaveSlots` fija los identificadores y lee el resumen de cada ranura; `SaveSlotList` es la lista que comparten la pausa y la portada.

**Qué se guarda.** El formato no cambia de versión. Se añade al payload del jugador un campo opcional, `place`: el nombre del lugar del catálogo más cercano. Una partida anterior no lo tiene y se lista y se carga igual (probado con una partida escrita en el formato anterior). Dentro de una casa se guarda la puerta por la que se entró: el interior es un bolsillo bajo el terreno que no sobrevive al guardado.

**Alternativas consideradas:** (a) guardar también en combate: descartado en D7. (b) Bloquear el guardado dentro de una casa: peor para el jugador que guardar la puerta. (c) Deducir el lugar al cargar a partir de la posición: obligaría a la portada, que es de Core, a conocer el catálogo de la campaña. (d) Pisar una ranura ocupada sin preguntar: se pide una segunda pulsación.

**Consecuencias y límites:** el lugar es «cerca de» el punto de interés más próximo, que puede estar a más de cien metros; cuando los sectores tengan nombre visible convendrá usarlo. El autoguardado al cambiar de fase y al cruzar un sector seguro, y el aviso de partida incompatible, siguen pendientes (docs/11 §10.1). No hay forma de borrar una ranura desde el juego.

## 2026-12-21 — F4 4.1.5: navmesh con casas y campamento, y la frontera alcanzable

**Decisión:** el navmesh del Cusco recorta las 38 casas, el de S2 llega hasta z = 350 y recorta las doce tiendas del campamento de Carmenca. Era deuda del acta de F3; el intento de F3 se abandonó porque «desconectaba los enlaces entre sectores».

**Qué pasaba de verdad.** Al hacerlo aparecieron tres causas, dos de ellas anteriores a este cambio:

| Causa | Efecto | Arreglo |
|---|---|---|
| Una búsqueda de ruta explora 4096 polígonos como máximo. Con las casas recortadas el Cusco pasa de 195 a unos 4900 | La ruta Cusco → frontera se quedaba en la llacta: lo que en F3 se leyó como enlaces rotos | `get_navmesh_path` usa `NavigationServer3D.query_path` con el límite ajustado al tamaño real del navmesh |
| **Anterior:** el enlace S5–S6 empezaba en x = −1450, dentro de la franja que los dos sectores solapan, y se proyectaba sobre S6 | El enlace unía S6 consigo mismo: **la frontera nunca fue alcanzable por navmesh**. Las pruebas pasaban porque medían longitud, no llegada (la ruta se quedaba a 425 m) | El extremo pasa a x = −1400, dentro de S5 |
| La partición por cuencas de Recast deja costuras con huellas recortadas | Aviso del motor «edge errors» al sincronizar la región | Partición por capas en `TerrainNavmesh` |

Además, una huella recortada no se ensancha con el radio del agente y el prisma tenía altura fija: en ladera el terreno alto seguía siendo transitable dentro de la casa. Las huellas se ensanchan 1 m y el prisma cubre el desnivel.

**Evidencia:** Cusco → frontera, 3.184 m y llega (antes 2.758 m y a 425 m del destino); afueras → campamento, 185 m y llega (antes a 18,7 m); las 38 casas se rodean; horneado 2,9 s (antes 3,2 s); 9.173 polígonos en total. `route_network_check`, `region_walkthrough_check` y `cusco_blockout_check` exigen ahora llegada, rodeo y coincidencia de huellas.

**Alternativas consideradas:** (a) recortar solo con la colisión de las casas en tiempo de carga; se descarta porque el navmesh se hornea antes de que el sector exista. (b) Dejar el límite de 4096 y simplificar el navmesh del Cusco; no se exploró a fondo: queda como mejora si el coste de sincronización molesta. (c) Corregir solo el enlace en otra tarea; se descarta porque sin él no se puede exigir llegada en las pruebas.

**Consecuencias:** cambia un contrato de Core: `TerrainNavmesh` hornea por capas y el prisma de un obstáculo cubre el desnivel de su huella. La planta de las casas del Cusco se expone como función estática (`CuscoBlockout.house_footprints`) y las dos casas del taller pasan a una constante. Los NPC de la ciudad ya piden sus rutas al navmesh (`NpcDirector._path_for`), así que rodean las casas desde este cambio. *(Corregido el 2026-12-22: esta nota decía lo contrario.)*

## 2026-12-21 — F4 4.1.4: Bajo deja de pintar más píxeles que Medio

**Decisión:** la escala de renderizado 3D de Bajo baja de 0,75 a **0,60**. Medio sigue en 0,68.

**Por qué:** deuda del acta de F3. Bajo medía menos FPS que Medio porque renderizaba a más resolución, aunque apagara la oclusión ambiental.

**Evidencia** (UHD 770, 1080p, tres pasadas, carga 1,0–1,5): Cusco, Medio 68,1 FPS y Bajo 62,3 → **83,3**; batalla, Medio 74,1 y Bajo **87,2**. Tabla completa en [docs/08](08_entorno_y_rendimiento.md).

**Alternativas consideradas:** (a) 0,50: 105 FPS en el Cusco, pero renderiza a 960 × 540 y Bajo solo necesita 30 FPS. (b) Intercambiar las escalas (Bajo 0,68, Medio 0,75): dejaría Medio por debajo de 60 FPS, que es su umbral. (c) Subir Medio: mismo problema.

**Consecuencias:** `test_graphics_profiles_load` exige que la escala no baje al subir de perfil. La nitidez de Bajo a 0,60 no se ha valorado a ojo: es una decisión de aspecto y queda para el responsable.

## 2026-12-21 — F4 4.1.3: el catálogo del build se comprueba en CI

**Decisión:** el trabajo de exportación de la CI carga los 11 diálogos y los 31 POI del paquete exportado con `tests/build_catalog_probe.gd`, para Linux y para Windows. Era deuda del acta de F3: hasta ahora se comprobaba a mano en la pasada humana.

**Cambio respecto al plan:** la tarea preveía arrancar el build exportado con un guion. No se puede: la plantilla de exportación ignora `--script` y arranca el juego. Se usa el binario del editor con `--main-pack` sobre el artefacto, que lee los mismos `.tres.remap`. La sonda imprime `origen=build` solo si el directorio de POI contiene archivos `.remap`, y el paso de CI lo exige.

**Evidencia:** sobre la exportación local de Linux y de Windows, `BUILD_CATALOG_OK origen=build dialogos=11/11 poi=31/31`. Con una regresión simulada —`DiscoveryService.load_catalog` leyendo con `DirAccess` y el proyecto reexportado— la sonda da `poi=0/31` y sale con código 1.

**Alternativas consideradas:** (a) un argumento de usuario en el juego que haga la comprobación y salga; se descarta por meter un gancho de pruebas en el código que se publica. (b) Exportar `tests/` en el build; se descarta por lo mismo.

**Consecuencias:** la fila «Build exportado» del protocolo humano deja de depender de la carga del catálogo; hablar y descubrir en el build sigue siendo cosa de una persona. El paso de Windows no ejecuta el `.exe`: abre su paquete.

## 2026-12-21 — F4 4.1.2: el corral de la llacta sigue el terreno

**Decisión:** las tres paredes del corral de S3 dejan de ser cajas rectas y pasan a `TerrainWall`, el muro que se hizo para la pirca del arrabal. El lado este sigue abierto: es la entrada.

**Por qué:** era deuda del acta de F3. Cada caja se apoyaba en el punto más bajo de su huella, así que en la ladera un extremo quedaba enterrado (hasta 3,8 m) y solo asomaba un trozo de pared.

**Evidencia:** `llacta_blockout_check` mide la coronación de las tres paredes sobre el terreno real: 1,19–1,21 m en las dos largas y 1,07–1,33 m en la que baja la pendiente de lado; con el código anterior la comprobación falla. Auditoría de flotantes: 344 mallas, 0 flotantes. Capturas antes y después en `build/evidencia/corral_llacta_*.png` (sin versionar).

**Consecuencias:** mismas mallas (69) y mismas colisiones (20) en el sector. No cambia la planta de la llacta ni su contenido.

## 2026-12-21 — F4 4.1.1: raíz de guardado propia por prueba

**Decisión:** cada recorrido que guarda recibe su carpeta (`user://test-saves/<nombre>`) con `SaveSandbox.use`, y la carpeta se vacía al empezar. El ejecutor de unidad hace lo mismo.

**Por qué:** los 15 recorridos compartían `user://test-saves` y la ranura automática de la campaña; dos a la vez se pisaban. Al mirar el ejecutor apareció algo más: `run_tests.gd` no fijaba ninguna raíz, así que las pruebas de unidad escribían en `user://saves` y `test_title_screen` leía si el jugador tenía partida.

**Evidencia:** cinco recorridos lanzados a la vez (`mission_check`, `mission_stage2_check`, `side_activities_check`, `city_save_round_trip`, `defense_works_check`): los cinco pasan con el cambio y **los cinco fallan** con el código anterior.

**Alternativas consideradas:** (a) un sufijo con el identificador de proceso, que además permite lanzar dos veces el mismo recorrido; se descarta porque deja carpetas huérfanas si el proceso muere. (b) Una ranura distinta por prueba en la misma raíz; se descarta porque los recorridos usan la ranura automática real, que es lo que se quiere probar.

**Consecuencias:** los recorridos ya no tienen que ejecutarse en serie. La CI sigue en serie; paralelizarla es otra decisión.

## 2026-12-21 — Decisiones D1–D9 de F4

**Decisión del responsable:** acepta las nueve recomendaciones del bloque 4.0 tal como están («de acuerdo con todas»). El razonamiento y las alternativas de cada una están en [F4-0-arranque.md](fases/F4-0-arranque.md).

| # | Decidido |
|---|---|
| D1 | Protagonista pirquero, con madre viuda y hermana menor. **Nombre por elegir.** |
| D2 | «Xaquixaguana» en mapa y diario; ningún jefe chanca con nombre en pantalla; ficha propia para la segunda batalla antes de diseñarla |
| D3 | Guía visual de una página y piloto (una casa y un vecino) medido en el arrabal; el responsable aporta referencias |
| D4 | Terrain3D adoptado, condicionado a la medición del piloto con texturas; Cyclops se retira |
| D5 | 12 misiones principales (3/2/3/2/2), 15 secundarias y 12 encargos; se cronometra al cerrar la fase 1 |
| D6 | El coste es el agricultor; cae fuera de la vista y no depende de la habilidad del jugador |
| D7 | En 4.1: guardado manual, puntero en el diálogo y rumbo de la formación. En 4.3: moral chanca y muerte de aliados. Descartado: guardado en combate |
| D8 | Cinco estados del mundo como lista cerrada; activación por datos y por sector |
| D9 | Arte al cierre de cada fase narrativa; S1 primero como piloto |

**Consecuencias:** la [biblia](09_biblia_narrativa.md) §3.3 y el expediente §10 recogen oficio y familia; [docs/11](11_diseno_de_mundo.md) §8.4 pasa de 8 a 12 misiones principales. La retirada de Cyclops y la adopción de Terrain3D **no se ejecutan aquí**: son tareas del piloto de arte, y hasta entonces [AGENTS.md](../AGENTS.md) §4 y [docs/13](13_pipeline_de_escenarios.md) siguen diciendo «provisional». Empieza el bloque 4.1.

## 2026-12-21 — Ficha de F4 aprobada y propuestas del bloque 4.0

**Decisión del responsable:** aprueba la [ficha de alcance de F4](fases/F4-produccion-campana-01.md) y pide seguir con el bloque 4.0.

**Qué se entrega:** [F4-0-arranque.md](fases/F4-0-arranque.md), con una propuesta por cada decisión D1–D9, una hoja de respuesta y el detalle del bloque 4.1 en ocho tareas. Son propuestas: ninguna decisión se da por tomada.

**Lo que salió al reunir la evidencia:**

- **Cyclops no se usa.** Solo aparece en siete archivos de `tests/` del spike de F1; el blockout de los seis sectores se hizo por código. Se propone retirarlo (D4).
- **La fase del mundo no la lee nadie.** `WorldState` pasa de `paz` a `guerra` al empezar Carmenca, pero ningún sistema reacciona. Se propone una lista cerrada de cinco estados y activación por datos (D8).
- **La cifra de misiones se puede acotar con la slice:** a 30–45 min por misión, 8 principales dan 4–6 h y 12 dan 6–9 h. Se proponen 12 (D5).
- **La población vive en código** (`city_population.gd`), no en recursos; pasarla a datos es la primera tarea de 4.2.
- **D2 estaba medio decidida:** PCH-039, verificada el 2026-11-21, ya fija terreno y maniobra. Queda el nombre del lugar de la segunda batalla y su ficha.

**Alternativas consideradas:** preguntar las nueve decisiones una a una en la conversación; se descarta porque varias necesitan una tabla de evidencia y deben quedar escritas. Empezar ya las tres tareas de 4.1 que no dependen de ninguna decisión; se descarta porque el detalle del bloque no está aprobado ([AGENTS.md](../AGENTS.md) §5).

**Consecuencias:** el trabajo queda a la espera de la hoja de respuesta. Sin cambios de código.

## 2026-12-21 — Cierre de F3 y ficha de alcance de F4

**Decisión del responsable:** F3 se cierra con **continuar a F4**. El responsable jugó la pasada humana con la slice ya corregida (PR #73 en `main`) y la dio por buena **sin incidencias**. Lo comunicó en la sesión de trabajo y el agente lo transcribe en el [acta 1.0](fases/F3-acta-de-cierre.md) y en el [protocolo](../campaigns/01_pachacutec/documentation/prueba_vertical_slice.md) §4; no se dictaron observaciones por bloque, cronometraje ni hora de juego final, y así consta.

**Decisión de proceso:** F4 empieza por su [ficha de alcance](fases/F4-produccion-campana-01.md) y **no por código**. La ficha es una propuesta: diez bloques (4.0–4.9), el reparto de la deuda del acta §5 y nueve decisiones que son del responsable (protagonista, versión de las crónicas, guía visual, addons, cifra de contenido, el coste, deuda con decisión, fases del mundo y orden de producción).

**Alternativas consideradas:** (a) empezar por la deuda jugable de la slice, que es lo más acotado; se descarta como primer paso porque cinco de sus puntos piden una decisión de sensación de juego (D7). (b) Empezar por el arte del Cusco; se descarta porque no hay guía visual ni adopción definitiva de los addons (D3, D4). (c) Escribir de una vez el detalle de los diez bloques; se descarta porque S3–S6 no tienen ficha de lugar y el alcance de contenido tiene dos cifras en los documentos ([docs/11](11_diseno_de_mundo.md) §8.4 suma 8 misiones principales; §14.1 y [docs/05](05_plan_de_implementacion.md) piden 12–16).

**Consecuencias:** [docs/05](05_plan_de_implementacion.md), [AGENTS.md](../AGENTS.md) §2, el README y los documentos de estado marcan F3 cerrada y F4 en preparación. Mientras la ficha no esté aprobada, el único trabajo de F4 es el bloque 4.0 (preparar las propuestas de las decisiones). No cambia código, escenas ni pruebas en esta entrega.

## 2026-12-21 — Partida jugada de extremo a extremo y pirca del arrabal

**Decisión:** rehacer la pirca de borde del arrabal como un muro que sigue el terreno, con la abertura del oeste donde la cruza el camino principal. Se detectó jugando la slice completa con entrada simulada (teclas y acciones reales, sin llamar a los sistemas): al volver de Carmenca a casa, el jugador se quedaba contra el muro. Las dos pircas eran una caja recta cada una, apoyada en la altura de su centro: en una ladera con 13 m de desnivel, la del norte quedaba enterrada 8,5 m en un extremo y a **4,6 m** en el otro; la del oeste iba de enterrada a **2,9 m**. Además cerraba el camino principal (R1), que la cruza en z = 311,6: sobre la cinta quedaba un bordillo de 0,2–0,6 m que solo se pasaba saltando. La ficha de F3.1 describía una «pirca de borde con abertura al oeste» que el código no tenía.

Alternativas consideradas: (a) partir cada pirca en cajas de 4 m con `add_box`; corrige la altura, pero añade ~40 mallas y draw calls a un sector que mide 253 de 350; (b) quitar la pirca; el borde del barrio es parte de F3.1 y la ciudad se cierra «con desnivel y pircas»; (c) un muro de una sola malla y un solo cuerpo, por tramos de 2 m que toman la altura de su propio suelo, con aberturas por intervalo. Se elige (c): mismo número de draw calls que antes y sirve para cualquier muro largo en ladera.

| Cambio | Detalle |
|---|---|
| `TerrainWall` | Clase nueva de la campaña: muro entre dos puntos con tramos de 2 m, coronación a altura fija sobre el terreno, base hundida 0,3 m, aberturas y un colisionador inclinado por tramo. Una malla y un `StaticBody3D`. |
| Arrabal | `CuscoBlockout` construye las dos pircas con `TerrainWall`. La del oeste deja 8 m libres centrados en (−164, −88,4), donde cruza R1. `get_arrabal_gate()` expone el punto. |
| Pruebas | `test_terrain_wall` (8 casos sobre una ladera sintética del 15 %) y `city_check`, que ahora comprueba que la abertura cae sobre R1 y cruza la pirca andando, sin saltar. Con el muro original y con la abertura a 0 m, `city_check` falla (`gate_crossed=0`). |
| Barrido | Sonda de cajas largas en los seis sectores: fuera de plataformas y terrazas, solo el corral de la llacta (S3) repite el patrón (un extremo enterrado 3,8 m). Está fuera de la slice y se anota como deuda. |

**Consecuencias:** el camino del arrabal al mirador y a Carmenca se recorre andando en los dos sentidos. La partida de extremo a extremo —título, casa, pausa, los cinco vecinos, tres encargos, turno del agua, manta, quedarse, cuatro obras, mirador, tres oleadas, estandarte, dormir, volver al título y «Continuar»— termina en 13 min con **0 incidencias** y la salida limpia. Esa partida se jugó sin ventana: **no verifica** el ratón, el encuadre ni la sensación del combate, que siguen siendo de la pasada humana. Siguen pendientes la pasada de 30–45 min y la firma; F4 no se abre hasta entonces.

## 2026-12-07 — Hoja rápida para la pasada humana de F3

**Decisión:** el protocolo de la pasada humana (v1.5) abre con una hoja rápida de una página (§0) para tener al lado mientras se juega. Por cada bloque dice lo esencial y qué mirar; después vienen lo que ninguna prueba automática cubre del todo (ratón tras diálogo, pausa y «Continuar»; encuadre de los diálogos; sensación del combate en la oleada de 8; build exportado y `.exe` de Windows) y la deuda del acta §5 que no debe anotarse como fallo. §3.1 y el registro de §4 suman las regresiones de la revisión visual (salud tras ganar y HUD con poca salud) y una fila para el encuadre de los diálogos.

Alternativas consideradas: (a) un documento aparte; duplicaría el protocolo y podrían divergir; (b) recortar el protocolo; perdería el detalle que el acta exige. Se elige añadir una sección al principio del mismo documento.

**Consecuencias:** solo cambia la documentación. Los criterios de cierre de F3 no cambian: siguen pendientes la pasada de 30–45 min y la firma.

## 2026-12-06 — Revisión visual y de rendimiento de la slice

**Decisión:** curar al jugador al ganar la batalla y dibujar la viñeta de herido debajo del texto del HUD. La salud no se regenera y solo la derrota la devolvía, así que quien ganaba con poca vida recorría el resto de la región con la pantalla roja; además la viñeta estaba encima del HUD y volvía ilegible el estado de la oleada y el aliento.

Alternativas consideradas: (a) regenerar salud fuera de combate; cambia la sensación del combate y es decisión del responsable; (b) apagar la viñeta fuera de combate sin tocar la salud; deja al jugador herido sin indicarlo; (c) curar al ganar, como ya hace la derrota al reaparecer: mínima y coherente con el relato («Carmenca queda en manos del barrio»). Se elige (c).

| Cambio | Detalle |
|---|---|
| Victoria | `CarmencaBattle._victory` llama a `combat.revive()`. `carmenca_check` llega herido al estandarte y comprueba la salud completa tras ganar. |
| HUD | `HealthVignette` es el primer hijo de `hud.tscn`; una prueba fija su orden frente al estado, subtítulos, aliento, salud, pausa y final. |
| Capturas | `capture_player` toma la plaza desde un punto fijo (antes acababa contra una pared); `capture_region` apaga la niebla solo en la toma técnica. |
| Medición | Repetición de §4.2 en la UHD 770: batalla 70,9 / 66,7 FPS (Medio / Bajo), Cusco 67,8 / 63,0; 253–257 draw calls y ≤ 183,4 MB. Sin regresión frente al 2026-11-25. |

**Consecuencias:** la batalla termina sin viñeta y el HUD se lee con poca salud. Queda para la pasada humana el encuadre de los diálogos (NPC muy cerca de la cámara en las tomas del bot) y para F4 el auditor de `region_world` (353 draw calls en su vista por defecto, 3 sobre el umbral; no es un recorrido jugable).

## 2026-12-05 — Quinta revisión: guardia, puestos y regresión de la costura

**Decisión:** cerrar los huecos que dejó la cuarta revisión. Un chanca podía quedar en `IDLE` dentro de la guardia: con el jugador a 54 m y el chanca a 40 m al otro lado hay **94 m**, más que el radio de visión de 90, pero el jugador sigue dentro de la guardia. Ahora la guardia manda: si `think` devuelve `IDLE`, se fuerza `APPROACH`. Los puestos de 1,6–2,3 m caían dentro de la tienda del jefe (borde a **1,62 m** del estandarte); se mueven a `ChancaPosts`, que resuelve cada puesto contra las tiendas con separación de 0,9 m y margen de cuerpo + parada. La marcha al estandarte usa `STOP_DISTANCE = 0,1` (antes 1,15), para que el punto de parada sea el puesto y no 1,15 m antes.

Alternativas consideradas: (a) subir `ALERT_RADIUS` a 125 m; cubre el máximo de 120 m, pero deja la regla en un número mágico y no expresa que la guardia es la que decide; (b) rotar solo los puestos afectados; podía amontonar los 8 en el sector libre y no resolvía el punto de parada; (c) bajar el radio de los puestos; el diámetro del cuerpo y la separación de 0,9 m no caben en el círculo libre de la tienda del jefe.

| Cambio | Detalle |
|---|---|
| Guardia | Si `think` devuelve `IDLE` y el jugador está dentro de la guardia, se fuerza `APPROACH`. El comentario de `ALERT_RADIUS` y la ficha se corrigen: el máximo dentro de la guardia es 120 m, no 84. |
| Puestos | `ChancaPosts.positions` resuelve 2/4/6/8 puestos contra las tiendas, con `GAP = 0,9` y `CLEARANCE = 0,67`. La prueba comprueba puestos y separación; la oleada de 8 se mide en juego (`min_gap 0,92 m`). |
| Marcha | `ChancaPosts.STOP_DISTANCE = 0,1`: el chanca llega al puesto, en vez de parar 1,15 m antes. |
| Regresión | `tests/carmenca_seam_check.gd` reproduce la secuencia de la costura con `safe_margin = 0,001` y `0,02` y entra en CI: 951 fotogramas / 1,51 m → 0 / 0,04 m. |
| Deuda | El rumbo de la formación al caminar de espaldas y la moral que nunca baja (`FLEE` inalcanzable) quedan documentados en el acta §5 para F4. |

**Consecuencias:** `CARMENCA_FLOW_OK pasos=23` en **41,9 s**, hueco mínimo **0,82 m**, **0,09 s** bajo 0,9 m, 0,00 m de recorrido, 0 reversos y 0 estancias en tiendas. `CARMENCA_ALERT_OK pasos=13`: 50 m, 4 de 4; 54/40 m, el chanca seleccionado pasa de 94 a **86,9 m** y no queda en `IDLE`; 120 m con 4, máx. 2,3 m del centro y `min_gap 1,58 m`; 120 m con 8, **8 chancas**, máx. 2,4 m y `min_gap 0,92 m`. `CARMENCA_SEAM_OK pasos=5`: 0,001 → 951 / 1,51; 0,02 → 0 / 0,04. Suite completa en verde (**186 métodos**), 0 fallos. Queda **no verificado** la pasada humana y la firma; el `min_gap` de 0,92 m de la oleada de 8 es ajustado y conviene mirarlo en juego.

## 2026-12-05 — Cuarta revisión: costura de Terrain3D, formación y guardia

**Decisión:** corregir el aliado que se quedaba atascado en el terreno y cerrar los flecos de la revisión anterior. La sonda de 48 salidas agrupadas reprodujo **1 caso malo**: el `Aliado_5` pasaba **951 fotogramas** con velocidad cero y **1,51 m** fuera de su puesto, con la velocidad deseada intacta (`-2,673, 0, -0,380`) y tres contactos contra `RegionTerrain`. Con `safe_margin = 0,001` la cápsula no se movía; con 0,01 o más recuperaba el avance. Se fija **`safe_margin = 0,02`** en aliados y chancas: la recuperación saca la cápsula de la costura sin el salto vertical de 5 cm que aparece con 0,05. Además, la formación conserva el rumbo cuando el jugador está quieto, la guardia tiene histéresis 60/55 m, cada chanca vuelve a un puesto separado del estandarte y la comprobación de alerta de los 120 m pasa a poder fallar de verdad.

Alternativas consideradas: (a) subir `safe_margin` a 0,05; desatasca pero da un salto visible de 5 cm, y 0,02 ya resuelve; (b) cambiar `floor_max_angle` a 60/70 o `floor_stop_on_slope = false`; la velocidad seguía en cero; (c) mover al aliado con una corrección posicional o un empujón vertical; funcionaba a medias y añadía saltos; (d) dejar la formación atada a la mirada; se descartó porque los seis orbitaban con cada giro de cámara.

| Cambio | Detalle |
|---|---|
| Terreno | `AlliedWarrior` y `ChancaWarrior` fijan `safe_margin = 0,02`. La sonda dirigida al caso malo pasa de **951 fotogramas / 1,51 m** a **0 fotogramas / 0,04 m**; el barrido de 48 salidas solo tenía ese caso malo. |
| Formación | `AlliedFormation.stable_forward` conserva el rumbo en reposo y lo actualiza al moverse; `AlliedWarrior` lo reinicia en un teletransporte de más de 1 m. |
| Guardia | `GUARD_HYSTERESIS = 5`: sale a 60 m y no vuelve a perseguir hasta 55 m. `post_position` reparte a cada chanca en un anillo de 1,6–2,3 m alrededor del estandarte. |
| Alerta | `ALERT_RADIUS = 90` cubre el anillo de aparición (60 + 24 = 84 m), **no toda la guardia**; la quinta revisión corrige el caso de `IDLE` dentro de la guardia (hasta 120 m). A 120 m `think` devuelve `IDLE` y la rama de guardia lo pasa a `APPROACH`; la comprobación de `IDLE` deja de ser tautológica. |
| Pruebas | `test_allied_cluster` gana el rumbo estable; `test_carmenca_spawn` gana histéresis y puestos separados; `carmenca_alert_check` mide la separación mínima en el estandarte. `chanca_warrior.gd` y `carmenca_alert_check.gd` pasan `gdformat`. |
| Recuento | **185 métodos en 68 archivos**, 33 recorridos. |

**Consecuencias:** `CARMENCA_FLOW_OK pasos=23` en **41,7 s**, hueco mínimo **0,82 m**, **0,08 s** bajo 0,9 m, **0,00 m** de recorrido, **0 reversos** y **0 estancias en tiendas**. `CARMENCA_ALERT_OK pasos=8`: a 50 m, 4 de 4 avanzan; a 120 m, 0 en `IDLE`, 4 vuelven al estandarte (máx. **3,1 m** del centro), **min_gap 2,45 m** y **120,1 m** del jugador. Suite completa en verde, 0 fallos. Queda **no verificado** la pasada humana de 30–45 min y la firma; el bot con ventana ya pasa ratón y controles tras diálogos, pausa y «Continuar» (`76/0`).

## 2026-12-05 — Tercera revisión: salida agrupada y guardia chanca

**Decisión:** cerrar el temblor que seguía apareciendo cuando los aliados parten agrupados tras un combate. La segunda revisión solo había bajado el radio de separación; la causa completa era que `separate_velocity` cancelaba la componente de avance de **los dos** aliados cuando se acercaban. Ninguno cedía y el que tenía que cruzar entre ellos alternaba de sentido. Se deja de cancelar al seguir (en combate se mantiene), la zona muerta de llegada baja de 0,4 a 0,05 m y el combate gana un suelo posicional de contacto. La oleada chanca deja de calcular un radio que crece con la distancia al jugador: pasa a ser una **guardia de 60 m** alrededor del campamento y vuelve al estandarte cuando el jugador sale de ella.

Alternativas consideradas: (a) solo reducir la zona muerta; el barrido de 60 s mostró que no arreglaba, movía el caso persistente a otra configuración; (b) cambiar solo el desempate tangencial; tampoco bastaba; (c) pausar o reiniciar la oleada cuando el jugador se aleja; se descartó por cambiar el flujo de la batalla y permitir escapar reiniciando; (d) tope al radio de alerta sin ancla; dejaba a los chancas quietos en el anillo.

| Cambio | Detalle |
|---|---|
| Seguimiento | `AlliedFormation.separate_velocity` no cancela el avance cuando `following` es verdadero. `ARRIVE_RADIUS = 0,05`, por debajo de `(SLOT_DEPTH − FOLLOW_AVOID) / 2 = 0,075 m`. Medido en 147 salidas agrupadas en terreno abierto: 0 casos de temblor, hueco mínimo 1,17 m. |
| Combate | `COMBAT_PUSH = 1,6`, `AlliedWarrior._resolve_contact` (8 cm de margen posicional) y `_resolve_tent_overlap` en combate: el solape residual y la entrada en la huella de una tienda se corrigen después de `move_and_slide`. El flujo pasa de 0,60–0,67 m a **0,83–0,85 m** de hueco mínimo y no registra estancias dentro de tiendas en combate (≤2 fotogramas de tránsito). |
| Tiendas | Al seguir, la separación se omite solo dentro de la huella, no en el margen de radio + 0,88 m. El margen del espacio personal baja de 0,25 a 0,10 m para cortar la órbita que entraba y salía a 2,7 m del jugador junto a un cono. Salida agrupada junto a la tienda 7: 0,00 m de recorrido, hueco 1,46 m; en combate, `_resolve_tent_overlap` los mantiene fuera. |
| Chancas | `GUARD_RADIUS = 60` y ancla en el campamento (`set_anchor`); fuera de la guardia el chanca marcha al estandarte sin atacar. `ALERT_RADIUS = 140` cubre dos puntos opuestos de la guardia. Se retiran `alert_radius_for` y `ASSAULT_MARGIN`; desaparece la contradicción del comentario. |
| Pruebas | `test_allied_cluster` (salida agrupada, aliado atrasado y avance no cancelado) vive aparte para no pasar el límite de 20 métodos y 400 líneas de `test_allied_follow`. `carmenca_alert_check` corre fases de 50 y 120 m; `carmenca_flow_check` mide el combate por fotograma de física. |
| Recuento | El acta decía 175 en una línea y 178 en otra. La suite real tras esta revisión es **181 métodos en 68 archivos**, con 33 recorridos. |

**Consecuencias:** `CARMENCA_FLOW_OK pasos=23`: tres oleadas en **39–46 s**, hueco mínimo **0,83–0,85 m**, **0,01–0,04 s** bajo 0,9 m, recorrido **0,00 m**, **0 reversos** y **0–2 fotogramas de tránsito, sin estancia dentro de tiendas**. `CARMENCA_ALERT_OK pasos=8`: a 50 m, 4 chancas, 0 en `IDLE`, 4 avanzan; a 120 m, 0 en `IDLE`, 4 vuelven al campamento (máx. **2,5 m** del centro) y se mantienen a **120,3 m** del jugador. Suite completa en verde, 0 fallos. Antes del arreglo se midieron 4,23 m / 253 reversos y 5,16 m / 287 reversos en los casos persistentes, un aliado a 1,95 m de su puesto, combate a 0,60–0,67 m, aliados dentro de tiendas en combate y la oleada persiguiendo a 120 m. Queda **no verificado** la pasada humana, la sonda exacta del aliado con velocidad cero (se reprodujo la clase de aliado atrasado) y la sensación del combate con el suelo de contacto.

## 2026-12-04 — Segundo repaso de aliados: temblor al seguir y alerta chanca

**Nota (2026-12-05):** esta revisión no cerró el temblor con los aliados agrupados; ver la entrada del 2026-12-05.

**Decisión:** corregir el temblor que quedaba con el jugador quieto entre oleadas sin desactivar la separación. La causa era el radio de combate (1,3 m) actuando sobre la formación de espera, que deja 1,2 m entre filas: el aliado que debía cruzar una fila quedaba atrapado entre sus compañeros y cambiaba de sentido en cada fotograma. Se separa por modo: **1,3/1,1 en combate** y **1,05/0,95 al seguir**. Además, la separación se omite cerca de una tienda —la evitación manda—, los aliados ignoran la colisión del cono para poder salir si ya están dentro, nacen en sus seis puestos en vez de con `clear_near` por aliado y flanquean al chanca por hueco. Los chancas de oleada calculan su radio de alerta con la distancia real de aparición más 12 m. Se corrige el recuento de la revisión anterior: eran **seis** fallos, no cinco.

| Cambio | Detalle |
|---|---|
| Seguimiento | `AlliedFormation.separate_velocity` recibe `following`: usa `FOLLOW_AVOID = 1,05` y `FOLLOW_GAP = 0,95` al seguir, y mantiene `ALLY_AVOID = 1,3` y `ALLY_GAP = 1,1` en combate. Con el radio de combate, dos huecos de la misma columna (1,2 m) se empujaban entre sí. |
| Separación | Cerca de una tienda, la separación de seguimiento se omite: la evitación de la huella tiene la última palabra y no empuja al aliado contra el borde. En combate, si dos aliados avanzan en la misma línea, se frena el avance mientras están demasiado cerca para que el empuje radial no se pierda al limitar la velocidad. |
| Combate | Cada aliado flanquea al chanca según su hueco (`_slot % 3`): sin esto, dos aliados con la misma línea de avance se acercaban en paralelo y el hueco mínimo bajaba a 0,36 m. |
| Aparición | `CarmencaBattle._spawn_allies` usa `AlliedFormation.follow_spots`, no `CarmencaSpawn.clear_near` por aliado. Los seis nacen separados y fuera de las tiendas, como ya hacía la formación al seguir. |
| Tiendas | `CarmencaOverlook` marca los cuerpos de colisión con el grupo `camp_tent`; `AlliedWarrior` les añade una excepción de colisión. La evitación sigue siendo la que los mantiene fuera, pero si un empuje los mete dentro ya pueden salir: antes `move_and_slide` los dejaba clavados en el cono. |
| Chancas | `ChancaWarrior.alert_radius_for(spawn, player)` devuelve `max(60, distancia_en_aparición + 12)`. La oleada que nace alrededor del campamento avanza aunque el jugador esté a 50 m; si se aleja más allá del margen, deja de perseguirlo. |
| Pruebas | `test_allied_follow` simula el orden real con separación de seguimiento y mide recorrido, reversos y neto en ocho orientaciones a CAMP+8; `test_carmenca_spawn` recorre la geometría de aparición con el jugador a 0, 30, 50, 80 y 120 m; `carmenca_flow_check` mide por fotograma de física y añade la quietud en CAMP+8; `carmenca_alert_check` comprueba en el mundo que la oleada avanza con el jugador a 50 m. |
| Recuento | La revisión del 2026-11-25 hablaba de cinco fallos y la tabla de F3 §23 enumeraba seis frentes. Se unifica en **seis**: formación, seguimiento, combate, chancas, aparición y protocolo. La fila de rendimiento es una medición, no un fallo. |

**Consecuencias:** `CARMENCA_FLOW_OK pasos=22`: tres oleadas en **40,2 s**, hueco mínimo de combate **1,11 m**, **0,00 s** por debajo de 0,9 m, recorrido máximo **0,00 m** y **0 reversos** en las ventanas de quietud de CAMP+8 y tienda 7. `CARMENCA_ALERT_OK pasos=9`: 4 chancas, **0 en IDLE**, 4 avanzan con el jugador a 50 m. Suite completa en verde. `test_following_allies_do_not_jitter_at_camp_plus_eight` y `test_wave_enemies_alert_covers_any_player_distance` fallan con el código anterior y pasan con este. Queda **no verificado** la pasada humana y la sensación de la formación con el radio nuevo.

## 2026-11-25 — Revisión de aliados y chancas en la batalla

**Decisión:** corregir los seis fallos que quedaban en la batalla de Carmenca después del PR #63: la formación contra las tiendas, el seguimiento para salir de una tienda, el apilamiento en combate, los chancas que esperaban a 24 m, un protocolo que pedía ver aliados ya retirados y un respaldo de aparición sin comprobar. La formación se extrae a `AlliedFormation`, sin navmesh, y los chancas pasan a asaltar el campamento.

| Cambio | Detalle |
|---|---|
| Formación | `AlliedFormation.follow_spots` resuelve los seis puestos en orden: parte del hueco base, y si una tienda lo ocupa gira alrededor del jugador, conserva el radio y exige 1,45 m entre puestos. Se descarta resolver cada hueco con `CarmencaSpawn.clear_near`: en la geometría real dos huecos de la fila central acababan en el mismo punto (0,00 m) y dos parejas a 0,65 m. |
| Seguimiento | El aliado que queda dentro de una tienda sale hacia su puesto; el empuje radial del espacio personal se suprime si la salida cae en una tienda, y primero rodea. |
| Combate | `AlliedFormation.separate_velocity` cancela el acercamiento, empuja en radial y añade un rodeo tangencial; se aplica antes y después de la evitación de tiendas. |
| Chancas | `ChancaWarrior.ALERT_RADIUS = 60` cubre el peor caso: 24 m del anillo más 30 m del radio de activación, con margen. Es una decisión de diseño: la oleada asalta el campamento y no espera una emboscada. |
| Aparición | El respaldo de `CarmencaSpawn._search` se aleja más que la huella más lejana de las tiendas y refleja la dirección si queda dentro de `MIN_DISTANCE` del jugador. |
| Pruebas | `carmenca_flow_check` coloca al jugador a 4 m de la tienda 7 con la tienda a la espalda, mide el hueco mínimo durante las tres oleadas, exige que ningún chanca siga en `IDLE` y, tras 10 s, muestrea 3 s de quietud, separación y ausencia de tiendas. `test_allied_follow` cubre la salida de una tienda y el borde sin oscilación; `test_carmenca_spawn` fuerza el respaldo con una tienda sintética. |
| Protocolo | La fila «Aliados separados» pasa a la etapa del estandarte, antes de tocarlo; al ganar, los aliados se retiran. Protocolo v1.4. |

**Consecuencias:** `CARMENCA_FLOW_OK pasos=18`: tres oleadas 2/4/6 en **33,5–35,5 s**, hueco mínimo **0,98–1,05 m**, aliados quietos, separados y fuera de las tiendas a los 10 s. La suite sube a **175 métodos**. La batalla se acorta frente a los 46,3 s por el avance inmediato de los chancas. `measure_battle` queda en Medio 71,7 FPS (71,2–72,5) y Bajo 67,8 (65,9–68,1), con 259–261 draw calls y peor fotograma de 25,0 ms: bajo presupuesto. Queda **no verificado** la pasada humana y la comparación con el bot del revisor. La separación de los chancas entre sí sigue sin aplicarse (`EncounterDirector.separation()` no se llama); no estaba en esta revisión y se deja como deuda.

## 2026-11-25 — Verificación en main del PR #63

**Decisión:** cerrar la verificación pendiente de la batalla en el `main` mergeado antes de la pasada humana. Se repitieron el flujo completo, la medición de rendimiento y la captura de la oleada 3.

| Comprobación | Resultado |
|---|---|
| Flujo | `CARMENCA_FLOW_OK pasos=14`: tres oleadas (2/4/6) en 46,3 s con el jugador quieto; aliados separados en 7,5 s |
| `measure_battle` Medio | 70,8 · 71,9 · 70,5 FPS (mediana 70,8); p1 54,8–66,0; 261 draw calls; 698.066 primitivas; 183,4 MB; peor fotograma 22,6 ms |
| `measure_battle` Bajo | 65,3 · 68,6 · 68,6 FPS (mediana 68,6); p1 43,0–53,0; 265 draw calls; 698.574 primitivas; 181,2 MB; peor fotograma 26,6 ms |
| Captura | `build/evidencia/batalla_carmenca_oleada3.png`, con los chancas entre las tiendas y el HUD de la oleada 3 |

**Consecuencias:** la batalla vuelve a estar bajo presupuesto y la oleada 3 se documenta con captura. La mediana de p1 Bajo es 77,3 % de su media; una primera pasada quedó en 65,8 % con carga 1,82 y se anota como atípica. Sigue pendiente la pasada humana de 3.10, la comparación de 60 s con el bot del revisor y la firma del acta. La captura no se versiona (`build/` está ignorado).

## 2026-11-25 — Revisión de la batalla: aparición y movimiento alrededor de las tiendas

**Decisión:** corregir la regresión de la batalla de Carmenca con evitación local de las tiendas y un anillo de aparición libre, sin adoptar el navmesh para los combatientes. La alternativa de extender S2 y hornear las tiendas con `NavigationAgent3D` se descarta para F3: el campamento queda fuera del navmesh actual, cambia la IA de 14 cuerpos y exige volver a validar todas las rutas. Queda como deuda para cuando haya NPCs en el campamento.

| Cambio | Detalle |
|---|---|
| Causa | El hueco 1 de la oleada 1 nacía a 2,05 m del centro de la tienda 4 (radio 2,2 m) y los chancas iban en línea recta contra el cono. `move_and_slide` no puede deslizar si el vector deseado es radial a la tienda. La oleada 3 tenía dos de seis huecos dentro de tiendas. |
| Layout | `CampLayout` es la única fuente de las doce tiendas; la usan `CarmencaOverlook`, `CarmencaSpawn` y la batalla. Antes el reparto vivía solo en el mirador. |
| Aparición | `CarmencaSpawn` busca el primer punto libre con radios y ángulos crecientes, conserva el reflejo por `MIN_DISTANCE` y despeja también el nacimiento de los aliados. |
| Movimiento | `CampAvoidance.steer` añade una componente tangencial al rumbo cuando una tienda se cruza y desempata por hueco el caso radial. `ChancaWarrior` y `AlliedWarrior` lo aplican antes de `move_and_slide`. |
| Aliados | Seis huecos de formación (tres columnas por dos filas) y órbita del espacio personal. Antes los seis compartían un punto y, en el borde de 2,4 m, alternaban entre ceder y volver al punto. |
| Pruebas | `carmenca_check` comprueba el mundo antes de `add_child`; `carmenca_flow_check` deja al jugador quieto y con salud alta, juega las tres oleadas (2, 4 y 6) y exige cerrarlas en ≤ 90 s. Se añade a CI. |

**Consecuencias:** las tres oleadas se cierran en **46,3 s** con el jugador quieto y los aliados quedan separados en 7,5 s; antes la comparación del revisor no cerraba la tercera en 7 min. El navmesh de S2 sigue sin cubrir el campamento (z=300 frente a z=307), pero no hay NPCs allí: se declara como deuda, no como limitación silenciosa. No se añade geometría; no se repiten las tres pasadas de `measure_battle`, así que el presupuesto de rendimiento queda **no verificado** para esta entrega. La comparación de 60 s con el bot del revisor y la pasada humana quedan pendientes.

## 2026-11-24 — Revisión jugada: ratón, escudo y cobertura de las pruebas

**Decisión:** corregir los fallos reproducidos en la segunda revisión de la slice antes de la pasada humana, incluidos los que solo afectaban a la cobertura de las pruebas. Se agrupan en una entrega con tres commits por área (entrada, pruebas y mundo); cada corrección lleva prueba dirigida y las que no se pueden medir en headless se declaran.

| Cambio | Detalle |
|---|---|
| Ratón al liberar controles | `PlayerFPS` reintenta la captura al desbloquear, no solo al reanudar. Cubre el diálogo pausado o con la ventana cambiada y el diario, que tampoco recapturaba porque `hide_journal` lo pedía antes de liberar los controles. Alternativa descartada: capturar siempre al reanudar; con el diálogo abierto el puntero debe seguir libre para la UI. |
| Escudo de botón derecho | `PlayerCombat` guarda `_block_click` y lo reconcilia en `_process`: si la suelta se perdió en pausa o al cambiar de ventana, el bloqueo baja al volver, igual que el clic izquierdo. Se limpia al desarmar y al morir. |
| Aliados | Esperan detrás del jugador y, si los tiene encima, ceden en diagonal. Antes se paraban a 4 m de frente y bloqueaban la entrada del campamento; una persona los rodeaba, pero el recorrido automático se quedaba atascado. |
| Tiendas del campamento | Cada tienda lleva un `StaticBody3D` con la forma convexa del cono. El navmesh se hornea solo del terreno, así que los NPC pueden seguir cruzando el campamento; el jugador ya no. Alternativa descartada: caja invisible alrededor, que bloqueaba más que la tienda visible. |
| Anillo de aparición | El cálculo del hueco se extrae a `spawn_offset`, sin estado, y se prueba con el jugador dentro del campamento. `carmenca_check` coloca al jugador sobre un hueco de la oleada 2: se comprobó que el paso falla si se desactiva el reflejo. Antes la comprobación era vacua: a 20 m del campamento el radio de 13 m nunca acercaba un chanca a menos de 6 m. |
| Guardas de nulo | `carmenca_check` y `defense_works_check` comprueban el mundo y el foso antes de usarlos y salen con `quit(1)` informando del paso. Sin esto, un `null` mataba la corrutina y el proceso no llegaba a cerrar: CI esperaba hasta el límite del job. |
| Estado compartido | `run_tests.gd` limpia `WorldState` antes de cada archivo. El catálogo de POI marca los dos descubrimientos de inicio en el autoload y las pruebas siguientes los heredaban. |
| Altura al caminar | `NpcMover` acepta el muestreador de suelo del director y lo aplica en cada tramo; la Y de la ruta del navmesh queda como respaldo. La prueba avanza por dos pendientes y comprueba el cuerpo en cada paso. |

**Consecuencias:** los chancas y aliados que nacen dentro de una tienda son expulsados por la depenetración de `move_and_slide` (probado aparte), pero el navmesh sigue sin ver las tiendas: es una limitación declarada, no una regresión. Las doce tiendas añaden doce cuerpos estáticos en S2; falta medir el sector. Queda **no verificado** el modo de ratón real y la pasada humana del resto de correcciones.

## 2026-11-24 — Revisión jugada: umbrales y estado de entrada

**Decisión:** corregir, antes de la pasada humana, los fallos que aparecen al jugar la slice y no en el caso feliz de las pruebas. Se agrupan en cinco ramas por área, cada una con su prueba dirigida.

| Cambio | Detalle |
|---|---|
| Carmenca | El estandarte y el radio de activación pasan al centro de las tiendas (787, 307): la batalla arrancaba a 120 m, unos 45 m antes de poder descubrir el mirador, y el estandarte no estaba en el campamento. El radio baja a 30 m. La derrota reaparece a 20 m al este, mirando al campamento y con los aliados; ningún chanca nace a menos de 6 m. Alternativas descartadas: exigir el mirador descubierto (bloquea a quien llegue por el norte) y mantener 8 m (deja al jugador dentro del anillo). |
| Entrada y pausa | El puntero se libera al volver al título y el título lo impone. El diálogo ignora `E` y `1–4` con el árbol en pausa. El diario retiene el puntero: un clic fuera no lo recaptura. El foco de interacción usa un estado explícito porque una referencia liberada se compara como nula y el aviso no se retiraba. La suelta de ataque y escudo se atiende siempre y la carga se cancela al bloquear o pausar. |
| NPC | `NpcDirector` acepta un muestreador de altura: el destino se calcula sobre el suelo del punto desplazado por el anillo. El ancla pasa a ser un punto del suelo; el fixture gris usaba suelo + 0,9 m y quedaba 0,9 m alto. `city_population_check` baja el margen de 0,4–1,4 m a 0,9 ± 0,10 m. |
| Guardado | Si el principal no parsea o el esquema no vale, `load_slot` reintenta con `.bak`. El atuendo comprueba la pieza nula antes de leer el hueso. |
| Pruebas | `CheckSteps` etiqueta cada paso de `carmenca_check`, `mission_stage2_check` y `defense_works_check`. El catálogo exige 11 diálogos y 31 POI por `register_directory` y `load_catalog`. La etapa 2 fija `m01_queda` recorriendo el grafo real. |
| Documentación | El protocolo dice quién reparte los encargos y deja de atribuir al test del catálogo la cobertura del build exportado. |

**Consecuencias:** las partidas guardadas con la altura antigua de NPC se corrigen al restaurar (solo la Y). El build exportado sigue sin prueba automática de catálogo: se comprueba en la pasada humana. `carmenca_check` sigue siendo la garantía del umbral, de la porra y del aviso. Queda **no verificado** la pasada humana y el modo de ratón en headless.

## 2026-11-22 — Preparación de la pasada humana

**Decisión:** antes de la pasada de 3.10 se actualizan el protocolo y el acta para que el responsable pruebe también lo que falló en la revisión, no solo el recorrido feliz.

| Cambio | Detalle |
|---|---|
| Protocolo | `prueba_vertical_slice.md` v1.1: `Esc` abre el menú de pausa; se añaden las regresiones de etapa 2, manta pendiente, victoria y carga, NPC, HUD, escudo, derrota, aturdimiento y build exportado. |
| Acta | `F3-acta-de-cierre.md` 0.10: 131 métodos `test_` en 60 archivos, 31 recorridos en CI, correcciones del PR #54 y la deuda del guardado manual desde la pausa. |
| Medición | Las correcciones no añaden geometría ni draw calls; se mantiene la medición de §2 y no se repitieron las tres pasadas. |
| Pendiente | La pasada humana, la decisión y la firma. No se marca F3 como cerrada. |

## 2026-11-21 — Revisión de la partida: correcciones

**Decisión:** antes de la pasada humana se corrige lo que bloqueaba o ensuciaba la partida, aunque la suite estuviera en verde. La revisión encontró fallos que las pruebas no cubrían porque probaban el editor, no el build, y porque no recorrían la etapa 2 cargada ni la derrota.

| Cambio | Detalle |
|---|---|
| Catálogos en el build | `DialoguePresenter` y `DiscoveryService` usan `ResourceLoader.list_directory`. `DirAccess.get_files_at` devuelve `*.tres.remap` en la exportación y el filtro `.tres` dejaba 0 diálogos y 0 POI. Se prefiere el listado del cargador a recortar el sufijo `.remap` a mano: resuelve también los recursos importados y no depende del formato del pack. |
| Etapa 1 | El reparto del agua ya no cambia al agricultor a la conversación de eco si aún no dio el pedido del maíz; el cambio se aplica cuando lo da. Así no se puede quedar sin `m01_maiz_pedido`. |
| Etapa 2 | La curáca recupera `m01_curaca_partida` cuando la población termina de construirse. `_switch_curaca` se ejecutaba antes de que existieran las definiciones y no se repetía. |
| Carmenca | `m01_victoria` cierra la batalla y el diario; al cargar no se repite la oleada ni se reabre la etapa. |
| NPC | El destino y la posición lógica pasan a ser el centro del cuerpo (0,9 m sobre el suelo), no los pies. El cuerpo deja de quedar medio enterrado y la cápsula de conversación cubre la cabeza. Un NPC dormido recibe ruta al reaparecer. |
| Manta y descubrimientos | Al cargar con la lana entregada se vuelve a ofrecer la manta; el servicio de descubrimientos se resincroniza con `WorldState` después de la carga. |
| HUD y combate | Se limpia el aviso de interacción al perder foco; la munición solo se ve con la honda en la mano; el arma no reaparece al cerrar el diario si estaba desarmada; la batalla empieza con la porra y avisa de las teclas; el clic del escudo suelta el bloqueo; el aturdimiento no adelanta la espera; al caer se vuelve al campamento. |
| Pausa y salto | Esc abre un menú con continuar, volver al título y salir. La acción `jump` existía sin código; ahora despega en el suelo. |
| Guardado | La ranura anterior se aparta como `.bak` antes de renombrar el temporal y `load_slot` la recupera. Los recorridos de integración guardan en `user://test-saves` para no borrar la partida del jugador; antes compartían `user://saves` y la borraban. |
| Pruebas | Se añaden `mission_stage2_check`, `test_resource_catalog`, `test_combat_input`, `test_hud_interaction`, `test_pause_menu`, `test_jump` y la recuperación del respaldo en `test_save_round_trip`. La CI ejecuta la etapa 2. |

**Consecuencias:** las partidas antiguas se corrigen al reaparecer el NPC (el actor sube al centro del cuerpo); no se migra el JSON. Queda **no verificado** la pasada humana de 3.10, Windows y el arranque del binario exportado completo.

## 2026-11-21 — F3.10: cierre preparado

**Decisión:** la fase no se cierra con código escrito sino con una pasada humana y una firma. Se prepara todo lo que no depende del responsable: protocolo cronometrado, medición por sector y perfil, acta y deuda declarada.

| Cambio | Detalle |
|---|---|
| Protocolo | Ocho bloques de 0 a 45 min, del arrabal al estandarte, con registro de bloques e incidencias: `documentation/prueba_vertical_slice.md`. |
| Medición | S1 y la batalla, Medio y Bajo, tres pasadas: 66,4 y 66,7 FPS de mediana en Medio; 61,0 y 61,1 en Bajo; 248–253 draw calls; 190 MB; peor fotograma de 24,0 ms. Todo bajo presupuesto. |
| Escena nueva | `measure_battle.tscn` fuerza la oleada de ocho chancas con seis aliados y muestrea 300 fotogramas. No entra en CI: necesita ventana real para contar draw calls. |
| Fallo corregido | Los chancas se liberaban solos a los 1,4 s de morir y la batalla seguía con la referencia en `_enemies`; al recorrerla, GDScript lanzaba «Trying to assign invalid previously freed instance» cada fotograma. Ahora se quitan de la lista al salir del árbol. `carmenca_check` espera a que uno caiga y se libere. |
| Deuda | Sección nueva en la ficha de F3 con lo que queda para F4: arte, personajes, texturas, audio, equilibrio, animación y perfiles. |
| Acta | `docs/fases/F3-acta-de-cierre.md`, versión 0.9: medición, evidencia, deuda y decisión pendiente de firma. |
| Observación | Bajo mide menos FPS que Medio (61 frente a 66) porque su escala 3D es 0,75 frente a 0,68. Se revisa en F4; ambos cumplen su umbral. |
| Fichas | Se firman PCH-039 (defensa del Cusco), PCH-040 (Chanan Cury Coca), PCH-041 (lecho andino) y PCH-042 (antorcha) como verificadas por el responsable. Quedan PCH-037 y PCH-038, de la llacta y fuera de la slice. |

## 2026-11-21 — F3.9.b: la batalla de Carmenca

**Decisión:** la batalla se resuelve con oleadas authored y un máximo de 8 chancas y 6 aliados, sin ejército simulado. Las obras construidas y la manta cambian el combate.

| Cambio | Detalle |
|---|---|
| Disparo | Etapa 3 y proximidad al campamento (120 m). La captura del estandarte cierra la misión con `m01_victoria`. |
| Oleadas | 4, 6 y 8; cada obra resta un enemigo, hasta dos. Pausa de 4 s entre oleadas. |
| Aliados | Seis vecinos que atacan al chanca más cercano y vuelven junto al jugador. No mueren en la slice. |
| Derrota | Se limpia la oleada, se revive al jugador (nuevo `CharacterState.revive`) y se reinicia la misma oleada. |
| Chanca | Colisiona con el jugador y se detiene a 1,15 m; el director limita a dos atacantes simultáneos. |
| Persistencia | La batalla no se serializa: cargar durante el combate devuelve a la etapa 3. |
| Pruebas | `carmenca_check`: oleadas, obras, aliados, derrota, estandarte, victoria y diario. |

## 2026-11-21 — F3.9.a: el combate del jugador

**Decisión:** el combate de Core ya existía; lo que faltaba era que el mundo lo llevara puesto. Se envuelve en un nodo de jugador y se añade el enemigo chanca, sin ejército simulado.

| Cambio | Detalle |
|---|---|
| Jugador | `PlayerCombat` (Core): estado, combatiente, selección de arma, entrada, rayo de golpe, HUD y daño recibido. Desarmado por defecto; la batalla lo arma. |
| Armas | Honda con 12 piedras, porra y escudo con parry de 0,15 s. |
| Enemigo | `ChancaWarrior`: cápsula con `EnemyCombatant`, se acerca, ataca y cae. |
| Alcance | El mínimo de la honda no se aplica al cuerpo a cuerpo: el rayo toca la superficie del rival y rechazar por cercanía anulaba todos los golpes de porra. |
| Pruebas | `combat_check`: desarme, golpe, daño recibido, escudo y munición. |
| Pendiente | Oleadas, aliados, estandarte y cierre de la misión (3.9.b). |

## 2026-11-21 — F3.8: las obras de defensa

**Decisión:** los fosos se construyen en el mundo y viven en `WorldState.changes`, no en banderas: son modificaciones físicas y la batalla las leerá.

| Cambio | Detalle |
|---|---|
| Puntos | Cuatro, en el anillo oeste y sur del arrabal, sobre los accesos. |
| Requisito | Solo después de decidir quedarse (`m01_queda`); antes el foso se ve pero no responde. |
| Foso abierto | Tierra removida con borde de piedra. Un hueco real no cabe en el blockout sin geometría destructiva. |
| Foso cubierto | Tapa oscura, cinco ramas cruzadas y nueve púas de palma; deja de ser interactuable. |
| Persistencia | `WorldState.changes`; al cargar se reconstruye la geometría desde los cambios guardados. |
| Altura | La tapa se apoya en la esquina más alta y el borde baja hasta la más baja: en ladera no queda al aire. |
| Pruebas | `defense_works_check`: cuatro obras, negativo, construcción, guardado/carga y recuento. |

## 2026-11-21 — F3.6.b: el mirador de Carmenca

**Decisión:** el descubrimiento sin marcador es un lugar real del territorio, no un radio invisible: una apacheta en el camino del oeste, con el campamento chanca a la vista. Se descubre por proximidad y se registra en el diario.

| Cambio | Detalle |
|---|---|
| Lugar | `CarmencaOverlook` en S2: montón de piedras (apacheta) y doce tiendas de campaña a unos 40 m, sobre la ladera. |
| Descubrimiento | POI-31 con radio de 14 m y disparo por proximidad; sin etiqueta ni marcador. |
| Diario | `DiscoveryNotes` escribe una memoria con clasificación N y avisa en el HUD una sola vez; al cargar se reconstruye desde los descubrimientos guardados. |
| Geometría | Se descartó una plataforma: en ladera flotaba y se leía como una mesa. La apacheta apilada es la solución andina y no inventa un edificio. |
| Auditoría | «Apacheta» entra en los elementos apilados a propósito del auditor de flotantes; las tiendas se entierran 0,5 m para que la base no quede al aire en la pendiente. |
| Pruebas | `mirador_check`: sin descubrir antes de llegar, descubierto al llegar, 12 tiendas, memoria, aviso y carga sin duplicar. |

## 2026-11-21 — F3.6.a: el turno del agua y la manta

**Decisión:** las secundarias se construyen como cadenas de banderas con sus grafos y un punto en el mundo, sin sistema de misiones aparte. La consecuencia se lee en el diario y en lo que dicen los vecinos.

| Cambio | Detalle |
|---|---|
| Reparto del agua | Al entregar el agua, la molendera plantea el conflicto con la chacra. Tres desenlaces con bandera, contador de reputación y memoria propia en el diario. |
| Reputación | Se guarda como contador en `WorldState` (`rep_molendera`, `rep_chacra`) porque la hoja de personaje aún no existe; el guardado ya la conserva. |
| Manta | La tejedora la pide al recibir la lana; el telar del taller la teje y la manta se ve colgada. En 3.9 reduce el daño recibido. |
| Orden al cargar | Los diálogos se restauran cuando la población ya está construida: antes, `set_dialogue` no encontraba a quién cambiar. |
| Pendiente | El mirador sobre Carmenca, con su campamento y el descubrimiento sin marcador (3.6.b). |
| Pruebas | `side_activities_check`: dos cadenas, negativo del telar, diario y guardado/carga. |

## 2026-11-21 — La mano de interacción, fuera del centro

**Decisión:** se conserva el gesto de mano al interactuar y se corrige su encuadre. No es código de la campaña retirada: `FirstPersonHands` es la mano del jugador y la usa **todo** interactuable (puertas, lecho, agua, encargos) con `hand_action`.

| Cambio | Detalle |
|---|---|
| Motivo | Con la antorcha de noche, el antebrazo del prototipo (escala 0,52 y centrado) tapaba media pantalla al abrir una puerta. |
| Ajuste | Escala 0,42; reposo y destinos movidos a la derecha y abajo; el gesto entra desde la esquina inferior derecha y el antebrazo sale de cuadro. |
| Alcance | Solo `FirstPersonHands`. La mano del arma no cambia: se alinea en 3.9, cuando el combate la ponga en pantalla. |
| Pruebas | `test_first_person_hands`, `interiors_check`, `city_check` y capturas de día y de noche en puerta y agua. |

## 2026-11-21 — F3.3: la antorcha de mano

**Decisión:** el jugador lleva una antorcha que se enciende sola al caer el sol. Cierra el pendiente anotado el 2026-11-20: de noche no había ninguna fuente de luz y la etapa 2 de la misión ya pide no dormir.

| Cambio | Detalle |
|---|---|
| Antorcha | `PlayerLantern` (Core) bajo la cámara: palo, cabeza de fibra y llama; puño del maniquí sin antebrazo, porque el antebrazo de 1,8 m se comía media pantalla. |
| Luz | `OmniLight3D` de 10 m, 1,55 de energía, cálida y **sin sombras**. Parpadeo del 7 %. |
| Encendido | `DayNightCycle.daylight_at(minute)` es ahora la única fórmula de luz diurna: la usan el sol y la antorcha. Nivel 0 con sol y subida gradual por debajo de 0,22 de luz. |
| Pruebas | `lantern_check`: apagada a mediodía, encendida a las 22:00, sin saltos al atardecer y apagada otra vez al volver el día. |
| Histórico | PCH-042, clasificación R: la tea de mano no tiene cita propia; se apoya en el fuego doméstico de PCH-027 y PCH-007. |

## 2026-11-21 — F3.5.b: la misión principal

**Decisión:** la misión de la ciudad se construye con recursos de etapa y banderas de `WorldState`, sin motor genérico, como pide la ficha.

| Cambio | Detalle |
|---|---|
| Etapas | `MissionDefinition`/`MissionStage` en `data/missions/`: tres etapas y sus banderas. `MissionController` avanza cuando están todas. |
| Etapa 1 | Agua, lana y maíz: se aceptan en diálogo y se cumplen en un punto del mundo (`FlagInteractable`), no por código. |
| Etapa 2 | Columna authored de siete cápsulas que abandona la ciudad hacia el oeste; la curáca cambia de conversación; quedarse fija `m01_queda`. |
| Etapa 3 | Fase `guerra` y bandera `m01_victoria`, que la batalla de 3.9 usará para cerrar la misión. |
| Persistencia | La etapa se guarda en `WorldState`; el diario se reconstruye al cargar. |
| Diario | Título «Diario», textos largos con salto de línea y encargos cumplidos marcados «· hecho». El CSV de la campaña necesitaba comillas en los textos con comas: sin ellas se cortaban. |
| Pruebas | `mission_check`: tres etapas, puntos del mundo, partida, fase, guardado y carga. |

## 2026-11-21 — F3.5.a: conversación y diario en el mundo

**Decisión:** el mundo de la slice gana HUD, conversaciones y diario; la misión principal (3.5.b) se apoya en ellos.

| Cambio | Detalle |
|---|---|
| HUD | `core/ui/hud.tscn` se instancia bajo un `CanvasLayer` en `RegionWorld`: retícula, interacción, aliento, diálogo y diario. Hasta ahora el mundo no tenía interfaz. |
| Diálogo | `DialoguePresenter` conecta el `DialogueRunner` con el HUD y con `WorldState`: siembra las banderas al empezar, escribe las que fijan los efectos y bloquea los controles. Los grafos viven en `data/dialogues/`. |
| NPC | `NpcInteractable` en los NPC con `dialogue_id`, en la capa `interactable`; el jugador ve «Hablar · Chanan Cury Coca» al enfocar. Sin etiquetas flotantes de nombre. |
| Diario | Se abre y cierra con **J**; Esc también cierra. El jugador queda inmóvil y el puntero se libera. |
| Encuadre | `NpcSimActor.focus_point()`: el actor vive en el centro del cuerpo, no en los pies; sin él la cámara apuntaba 0,75 m por encima de la cabeza. |
| Pendiente | Contenido de la misión: encargos, partida de Viracocha y etapas (3.5.b). |

## 2026-11-20 — F3.1: el santuario del sol, al sur de la plaza

**Decisión:** mover el santuario del sol del Cusco del norte al sur de la plaza, que es donde está en la ciudad real.

| Cambio | Detalle |
|---|---|
| Posición | Centro local `(0, 86)`: 86 m al sur de la plaza, comprimido y declarado. La columna `x = 0` no tiene casas, así que no se quitó ninguna: siguen 38. |
| Terraza | La ladera sur obligaba a un basamento de 6,5 m con la plataforma de 30 m de fondo, que tapaba el recinto. Se rehace como terraza de 38 × 12 m con escalinata de 30° medida contra el terreno y un recinto que sobresale del muro. |
| Piedra | La plataforma pasa de dorada a piedra: en 1438 el santuario es modesto y el «recinto de oro» es la obra posterior (PCH-027). El recinto interior conserva el color sagrado. |
| Nombre | Rótulo «Santuario del Sol»; «Coricancha» se reserva para la obra posterior. POI-18 y el ancla `coricancha` de los NPC se mueven con el edificio. |
| Código | `CuscoSanctuary` en su propio script: `CuscoBlockout` llegaba al límite de 400 líneas. |
| Pruebas | `CUSCO_OK` (38 casas, 7 POI), `CITY_OK`, `POPULATION_OK`, `SAVE_ROUND_TRIP_OK`, `WALKTHROUGH_OK`, auditoría sin flotantes. |

## 2026-11-20 — F3.7: descanso y guardado

**Decisión:** dormir en la casa del jugador avanza el día y guarda la partida en la ranura automática; el título ofrece «Continuar».

| Cambio | Detalle |
|---|---|
| Descanso | `RestCycle` despierta a las **8:00**, la misma hora con la que empieza la partida: a las 7:00 el ciclo todavía deja la ciudad en penumbra y el jugador creía que seguía de noche. |
| Lecho | `SleepSpotInteractable` en el interior de la casa del jugador; el resto de lechos se ven pero no se usan. Pide el descanso al nodo del grupo `campaign_session`, sin que Core conozca la campaña. |
| Guardado | `CampaignSession` compone posición, orientación, estado de campaña y la instantánea de los NPC con nombre, y lo escribe con `SaveManager` en la ranura `auto`. |
| Interior | Antes de guardar se sale de la sala de bolsillo: vive 400 m bajo el terreno y no sobrevive al cierre. La posición guardada es la de la puerta, así seguir jugando y cargar coinciden. |
| Carga | «Continuar» en el título deja una carga pendiente que la escena de campaña consume al arrancar; «Comenzar» la cancela y reinicia mundo, reloj y banderas. |
| Servicios | `WorldStateService`, `CampaignStateService`, `SessionLogService` y `SaveManagerService` ganan `instance()`, y las escenas dejan de depender de los identificadores de autoload, que no se resuelven cuando un `--script` las compila como dependencia. |
| Pruebas | `test_rest_cycle` y `city_save_round_trip`, que duerme, cierra la instancia del mundo, la vuelve a levantar y comprueba hora, 8 NPC, misión, inventario y obras. |
| Lecho andino | La cama con patas y colchón era anacrónica. Se sustituye por el poyo bajo de piedra con estera y manta de **PCH-041** (A: patanas de Ankasmarka de 0,30–0,80 m usadas como lecho; bancos-lecho en residencias incas de Cerro Azul. R: estera y manta). La puerta de la casa del jugador lleva «Tu casa» para distinguirla de la de la curáca. |
| Etiquetas | El modo de revisión ocultaba todas las `Label3D` de los sectores: las puertas nunca mostraban «Entrar». Ahora solo oculta las de POI (grupo `review_label`); las de interacción se ven siempre. Además, la leyenda se separa 0,28 m del panel, donde quedaba embebida y tampoco se veía. |
| Ejes | Se declara la orientación del mundo en el expediente geográfico: −X oeste, +X este, −Z norte, +Z sur. El comentario del arrabal decía «suroeste» pero sus coordenadas son al oeste. |
| Pendiente | Misión (3.5) e inventario (3.6) escribirán en `CampaignState`; hoy el canal está probado con datos de esa forma. Las obras usarán `WorldState.set_change` (3.8). |

## 2026-11-20 — F3.4: población de la ciudad

**Decisión:** 24 NPC en S1 con rutinas de mañana, tarde y noche, sobre el director y el horario que ya existían de F1.

| Cambio | Detalle |
|---|---|
| Población | `CityPopulation`: 8 NPC nombrados (entre ellos Chanan Cury Coca) y 16 de ambiente, con casa, ancla de mañana y de tarde. |
| Sistema | Reutiliza `NpcDirector` y `NpcDefinition` de Core; los datos viven en una tabla de campaña que pasará a `.tres` cuando exista el pipeline de contenido. |
| Anclas | Once anclas (plaza, mercado, Coricancha, taller, depósitos, ayllus, arrabal, camino oeste y puerta sur), con holgura respecto de las casas. |
| Navmesh | Intento de tallar las 38 casas en el navmesh de S1 con obstáculos proyectados: desconectaba los enlaces entre sectores y el recorrido regional caía de 2.758 m a 1.192 m. Se retiró; la prueba de población comprueba que nadie acaba dentro de una casa. |
| Enlaces | La espera de enlaces de sector sube de 1 a 10 segundos: con el horneado más lento no se creaban. Se conserva aunque el tallado se haya retirado. |
| Pruebas | `city_population_check`: 24 registrados, 8 nombrados, cambio de ancla entre mañana y noche y 20 min simulados con 0 NPC dentro de casas. Añadido a CI. |
| Hora de inicio | La partida empezaba a las 6:00 y con el ciclo nuevo eso es amanecer a oscuras: parecía de noche. `WorldClock` arranca a las **8:00** y `_ready()` aplica `start_minute` (antes la variable quedaba en la constante 360). `day_night_check` comprueba que a las 8:00 el sol está alto. |
| Pendiente | Rutinas con actividades visibles (trabajo, conversación), nombres inventados por confirmar y paso de la tabla a recursos de contenido. |

## 2026-11-20 — F3.3: ciclo día/noche

**Decisión:** el reloj del mundo mueve la luz. A mediodía se conservan exactamente los valores del blockout aprobado, para que la revisión diurna no cambie.

| Cambio | Detalle |
|---|---|
| Sistema | `DayNightCycle` en `core/world`: elevación y azimut del sol, energía y color, ambiente, niebla y relleno, todo derivado de `WorldClock`. |
| Franjas | Amanecer cálido con horizonte encendido, mediodía neutro, atardecer cálido y noche azul oscura con 0,35 de ambiente. |
| Corrección | La energía del sol entra con rampa suave desde el horizonte; con la curva anterior saltaba 0,26 en quince minutos y la prueba lo detectó. |
| Pruebas | `day_night_check`: 96 muestras cada 15 minutos sin saltos mayores de 0,30, noche sin sol y ambiente menor que al mediodía. Añadido a CI. |
| Evidencia | `build/evidencia/day_dawn.png`, `day_noon.png`, `day_dusk.png` y `day_night.png`. |
| Pendiente | Prueba humana de las cuatro franjas. De noche no hay luz de mano: si se juega de noche, hace falta una fuente de luz en 3.4 o 3.7. |

## 2026-11-20 — F3.2: tres interiores transitables

**Decisión:** los interiores se resuelven con una **sala de bolsillo**: se instancia a la misma XZ de la puerta y 400 m por debajo del terreno, así el streaming no cambia de celda y el mundo sigue vivo detrás.

| Cambio | Detalle |
|---|---|
| Sala | `InteriorRoom` en `core/world`: 8 × 6 × 3 m, muros, techo, suelo, luz propia y tres vestidos: casa del jugador (cama, fogón, cántaros), casa de la curáca (telar, mantas, banco) y taller (dos telares, lana). |
| Puerto | `InteriorDoor` extiende `Interactable`: marco, panel, colisionador y etiqueta «Entrar»/«Salir» con `tr()`. Claves nuevas `PCH_ENTER` y `PCH_EXIT`. |
| Control | `InteriorController`: guarda posición y rumbo de vuelta, instancia la sala, teletransporta al jugador y lo devuelve exacto. Sin pantallas de carga. |
| Puertas | Arrabal: casa del jugador (-88, -118) y casa de Chanan Cury Coca (-136, -118). Ciudad: taller textil (60, -53). |
| Pruebas | `interiors_check`: 3 puertas, vestidos `home`/`authority`/`workshop`, sala a más de 100 m por debajo y vuelta a menos de 2 m. Añadido a CI. |
| Pendiente | Prueba humana de los tres interiores y vestido más rico cuando haya arte. |

## 2026-11-20 — F3.1: ciudad habitable

**Decisión:** la partida empieza en el Cusco, en el arrabal de Chocos-chacona, tal como fija el rediseño de la campaña.

| Cambio | Detalle |
|---|---|
| Arrabal | Plaza de 13 m, 10 casas, callejón de 4 m al camino de entrada y pirca de borde con abertura al oeste, en el cuadrante suroeste de S1, que estaba vacío por diseño. |
| Aparición | `region_world` deja el camino de la llacta y aparece en la plaza del arrabal (1088, 294), mirando a la plaza del Cusco. |
| Pruebas | `city_check` nuevo: 10 casas de arrabal, aparición a 0 m del centro, 154 m a la plaza y jugador en el suelo. `region_player_check` pasa a medir la salida del arrabal hacia la ciudad (35 m y 45 m ganados a la plaza). `cusco_blockout_check` sube a 38 casas. |
| Medición | 314 mallas y 0 flotantes en la auditoría; 234 draw calls, 184,9 MB y 69,3 FPS de media (p1 68,6) en `measure_cusco`, perfil Medio a 1080p. |
| Consecuencia | La llacta deja de ser el punto de partida: es la comunidad a la que se viaja en la fase 3. |
| Pendiente | Prueba humana del arrabal (recorrido a pie) y los interiores de 3.2. |

## 2026-11-20 — Ficha de la vertical slice (F3)

**Decisión:** la F3 se acota a las fases 1 y 2 de la campaña —la ciudad que se queda y Carmenca— y se escribe como diez tareas con criterio propio.

| Cambio | Detalle |
|---|---|
| Alcance | S1 Cusco jugable (arrabal, plaza y Coricancha), tres interiores, 24 NPC con 8 nombrados, día/noche, misión de tres etapas, dos secundarias, un descubrimiento, defensa persistente y Carmenca con tres oleadas. |
| Fuera | La embajada a la llacta (fase 3), Xaquixaguana (fase 4) y el epílogo político pasan a F4. |
| Decisiones del responsable | Batalla completa en la slice; armas honda y porra; ciudad limitada a arrabal, plaza y Coricancha; interiores: casa del jugador, casa de la curáca y taller. |
| Orden | Ciudad → interiores → día/noche → descanso y guardado → población → misión → secundarias → defensa → batalla → cierre. |
| Recorte | Si no cabe: secundarias, luego NPC a 16, luego un solo interior, luego una oleada. Nunca se recorta el guardado ni la misión. |
| Presupuesto | ≤ 350 draw calls, ≤ 250 MB, 60 FPS Medio / 30 Bajo, hitch < 50 ms, carga < 150 ms; ≤ 15 draw calls por interior. |
| Consecuencia | `docs/05` pasa F3 a «en curso» con enlace a la ficha y `AGENTS.md` apunta a ella. `docs/06` fija las pruebas previstas de la slice. |
| Riesgo | La IA de oleadas y el crecimiento de S1 son los dos costes altos; la ficha los declara con mitigación. |
| Siguiente | Tarea 3.1, ciudad habitable: arrabal, aparición y acceso a Carmenca. |

## 2026-11-20 — Rediseño de la campaña 01: la ciudad que se queda

**Decisión:** la campaña se centra en el Cusco. El protagonista vive en el arrabal de Chocos-chacona, ayllus de Chaco y Chacona, es varón de 19–20 años y se queda con los pocos que no abandonan la ciudad. La estructura pasa a cuatro fases —la ciudad que se queda, Carmenca, los emisarios y Xaquixaguana— más un epílogo político.

| Cambio | Detalle |
|---|---|
| Motivo | El protagonista anterior acudía al llamado desde una llacta y la campaña ponía el hogar fuera del hecho histórico. Las fuentes permiten algo más fuerte: la ciudad se queda sola y un vecino del arrabal que resistió es testigo directo del mando, sin suplantar a ningún histórico. |
| Fuentes | Betanzos (cap. VIII) y Cieza (cap. XLV) sitúan el campamento chanca en **Carmenca**, sobre la ciudad, con fosos de piedra y púas de palma; Sarmiento (caps. XXVI–XXVIII) aporta las cuatro direcciones, el arrabal de Chocos-chacona, a Chanan Cury Coca y la edad de Cusi Yupanqui («a lad of 20 or 22 years»). Se leyó la edición de 1880 de Betanzos y Cieza en archive.org, porque Gutenberg estaba en mantenimiento. |
| Fichas | Se añaden PCH-039 (geografía y desarrollo de la defensa) y PCH-040 (Chanan Cury Coca). Ambas quedan pendientes de firma del responsable. |
| Edad | 19–20 años. No hay dato sobre la edad de los comuneros; se apoya en la del propio Cusi Yupanqui en la crónica. |
| Sector S1 | Pasa a ser hogar y hub, no lugar visitado. Crece en importancia y en contenido: arrabal, entradas y defensa. |
| Sector S2 | Aloja Carmenca, Cusi-pampa y los fosos. |
| Sector S3 | Deja de ser el hogar: es la comunidad vecina a la que se pide ayuda y que después se suma al vencedor. |
| Sector S6 | Deja de ser «frontera» genérica y pasa a ser la segunda batalla al oeste. |
| Alternativas | (a) Mantener el hogar en la llacta: rechazada por alejar al jugador del hecho central. (b) Dejar la segunda batalla como noticia: rechazada porque dejaba sin función media región y sin cierre político. |
| No verificado | Firma del responsable en PCH-039 y PCH-040. El lugar exacto de la segunda batalla (Xaquixaguana en Betanzos; Ichu-pampa en Sarmiento) se elige al construir la fase y se declara. |
| Siguiente | Ficha de la vertical slice (F3) con las funciones nuevas de los sectores. |

## 2026-11-20 — Borrado de la campaña lineal

**Decisión:** se borra del repositorio la campaña lineal completa: escenas, scripts, recursos, pruebas, guiones y rastro en textos. Solo queda el **contexto histórico** y el territorio de F2. Nada se archiva en el árbol; el historial de git es el archivo.

| Cambio | Detalle |
|---|---|
| Escenas y recursos | Cinco escenas de acto, seis escenas de apoyo, cinco paletas y el recurso de *slice*. |
| Scripts | 26 de campaña (directores, generadores de acto, vegetación, muros, materiales, lotes, honda, emboscada, audio, personajes, progreso, interacciones) y el motor de actos de `core/systems/slice`. |
| Núcleo | `QuestTracker` sale del HUD y `IntroCards` desaparece: eran guía por marcador y tarjetas del acto I. |
| Pruebas | 44 archivos, entre pruebas unitarias, recorridos y capturas; la suite pasa de 168 a 113 casos y el inventario de CI se actualiza. |
| Textos | La tabla de localización se reduce de 403 a 5 claves: nombres, diálogos, banderas y avisos de la trama. `test_localization_tables` comprueba que no vuelven. |
| Nombres | «Llacta de Rumi» pasa a «Llacta del valle» y «Casa de Rumi» a «Casa de la familia», porque el protagonista que les daba nombre ya no existe. Es un nombre provisional. |
| Herramientas | Se retiran las de tráiler, que grababan los actos. `scene_audit` apunta a `region_world`. |
| Documentos | Biblia, guion, guion de escenas, checklist, guía visual, prototipo de maniquí, personajes Quaternius, reestructuración narrativa, plan de tráiler y ficha de F4-L. `docs/09`, `docs/12` y `docs/06` se reducen a contexto histórico y a las pruebas vigentes. |
| Consecuencia | El juego arranca en `region_world` y no queda ninguna referencia a actos, paletas, guiones ni elenco anterior en `res://`. La campaña se repiensa desde el contexto histórico. |
| Validación | Importación limpia; 113 pruebas, 0 fallos; seis sectores con sus comprobaciones; `REGION_OK`, `ROUTES_OK`; auditoría 280 mallas, 0 flotantes; exportación Linux y arranque headless; captura del blockout de S3 igual que antes; 0 enlaces rotos. |
| Riesgo | Los nombres provisionales («Llacta del valle», «El despertar del Sol») se confirman o se cambian cuando la campaña rediseñada fije su toponimia. |

## 2026-11-20 — Retirada de la campaña lineal

**Decisión:** la campaña lineal y su trama inventada se retiran del repositorio. El punto de partida para repensar la campaña 01 es el **contexto histórico**: fichas PCH, expediente histórico, expediente geográfico y fuentes. La retirada efectiva del contenido va en un PR posterior; este registra la decisión y corta el arranque lineal.

| Cambio | Detalle |
|---|---|
| Motivo | La versión lineal se había conservado como «banco de pruebas» por una decisión registrada en F0 (docs/14 §7: «congelar, no borrar»). El responsable aclara que su instrucción era empezar de cero con el contexto histórico: la trama, el elenco y las quince misiones no debían sobrevivir a la redefinición. |
| Arranque | `campaign.tres` deja de apuntar a `llacta.tscn` (acto I lineal) y apunta a `region_world.tscn`. El botón Comenzar ya no abre la campaña vieja; el blockout se declara banco de pruebas, no partida. |
| Fuentes de verdad | `AGENTS.md`, `docs/05`, `docs/12`, `docs/14`, `docs/15`, `README` y la documentación de campaña dejan de decir «congelada» o «banco de pruebas» y pasan a «retirada». Las fichas de F0 y F4-L quedan como historial con aviso de la decisión posterior. |
| Alternativas | (a) Mantener la campaña lineal congelada: rechazada, es lo que provocó que se citara como canon y se propusieran sus misiones como si siguieran vigentes. (b) Borrar solo el código y conservar la trama como referencia: rechazada, porque la trama inventada condiciona el rediseño. |
| Consecuencias | La retirada de escenas, scripts, pruebas y documentos de trama va en un segundo PR: 5 escenas de acto, directores y `ciudad.gd`/`llacta.gd`/`paso.gd`, ~25 pruebas lineales y los guiones. Se conservan las fichas históricas, los expedientes geográficos, el territorio de F2 y los sistemas de `core/` que sirven al mundo abierto. Todo lo retirado queda recuperable en el historial de git. |
| Orden de F3 | Cambia: (1) retirar lo lineal, (2) revisar el contexto histórico, (3) repensar la campaña, (4) escribir la ficha de la vertical slice. |
| No verificado | Qué parte del elenco inventado se descarta por completo y cuál, si alguna, se rediseña: se decide al repensar la campaña con el contexto histórico delante. |

## 2026-11-20 — Cierre de la F2: aprobada con cambios

**Decisión:** se cierra la F2 con el veredicto **aprobada con cambios** del responsable, tras recorrer a pie la ruta A del [protocolo de blockout](../campaigns/01_pachacutec/documentation/mundo/prueba_blockout.md).

| Cambio | Detalle |
|---|---|
| Veredicto | F2 cerrada el 2026-11-20. Los bloqueantes de la revisión humana (marcador de S2 atravesable, Coricancha hundido y sin colisión, corral y muros flotantes, río sin agua, R7 como camino falso, acequia del Cusco bajo una casa) están corregidos y cubiertos por prueba. |
| Motivación | No quedan bloqueantes conocidos y la fase ya cumplía sus criterios con evidencia automatizada; mantener F2 abierta solo retrasaba F3 sin aportar criterio nuevo. |
| Alternativas | (a) Cerrar como aprobada sin reservas: rechazada, ocultaría que la ruta oeste no se recorrió a pie. (b) Mantener F2 abierta hasta la prueba humana del oeste: rechazada, porque S4–S6 no tienen bloqueantes conocidos y su contenido pertenece a una fase posterior. |
| Consecuencias | `docs/05`, la ficha de F2, `README`, `AGENTS`, `docs/12`, `docs/13` y `docs/15` pasan a F2 cerrada y F3 en preparación. F3 queda activa con la ficha de alcance como primer entregable; no se construye contenido de la slice hasta aprobarla. |
| No verificado | Ruta oeste (S4–S6) solo con recorrido automatizado; contenido de S4–S6; parpadeo de aristas al caminar (head bob + FXAA con render al 68 %); muestreo de 4 m del terreno (F3 prevé 1 m local); adopción definitiva de Terrain3D/Cyclops. |
| Siguiente | Ficha de la vertical slice con territorio, contenido, sistemas nuevos (día/noche, descanso, interiores), presupuesto y orden de trabajo. El tema de la misión principal queda como propuesta a revisar por el responsable, no como decisión tomada. |

## 2026-11-20 — F2.9: mundo caminable y protocolo de prueba humana

| Cambio | Detalle |
|---|---|
| Jugador a pie | `region_world` instancia `player_fps.tscn` en R1, con colisión dinámica de Terrain3D, streaming y descubrimiento siguiendo al jugador, rescate a 120 m de caída y sin manos ni arma. `region_player_check` recorre 9,2 m, comprueba la colisión y sigue hasta el borde de la plaza (12,0 m del centro). |
| Correcciones de la primera pasada | El punto de aparición estaba detrás de la casa de 15° y la marcha recta chocaba con ella; se movió a R1 (352,9, 28,3), entre las casas de 15° y 65°, con rumbo 62°. La cinta de ruta estaba a 0,8 m y tapaba la vista; bajó a 0,15 m. La plaza era un cilindro macizo de 0,8 m sin colisión y la cámara quedaba dentro; pasó a una losa de 0,12 m. |
| Protocolo humano | Se añade `campaigns/01_pachacutec/documentation/mundo/prueba_blockout.md` con rutas A (20–30 min) y B (30–40 min), checkpoints por sector, qué mirar, registro de incidencias y veredicto. Se enlaza desde la ficha de F2, la guía de mundo, docs/06 y docs/13. |
| Coherencia de estado | README, docs/15, docs/05, docs/13 y la ficha de F1 dejan de decir que F1 está en curso o que los addons no se han adoptado: F1 cerrada, F2 en curso y adopción provisional de Terrain3D 1.1.0 y Cyclops 1.5.2. Se fusionan los dos párrafos duplicados de blockout de F2.4 en docs/13. |
| Entorno de revisión | La escena regional tenía cielo casi negro, Terrain3D con damero por falta de assets y sol sin sombras. Se añaden cielo físico, ambiente neutro, sol con sombras, relleno frío sin sombra, bruma suave y dos texturas planas de blockout (pradera/roca) para el autoshader. Las casas bajan el cimiento hasta la esquina más baja de su huella y la plaza es una malla circular que sigue el terreno: un disco plano a la altura del centro flotaba sobre la ladera y el jugador pasaba por debajo. `region_player_check` comprueba que el jugador no queda bajo la plaza. Sigue siendo blockout, no arte final. |
| Camino apoyado en el terreno | Las cintas heredaban la altura del centro en ambos bordes y usaban `get_height`, el dato de la heightmap, no la superficie interpolada; en laderas transversales el borde cuesta abajo flotaba hasta 4 m. Cada borde se muestrea ahora con `get_surface_height`, el paso baja de 3,0 a 1,5 m y `route_network_check` revisa los 9.914 vértices: hueco máximo 0,15 m. `path_frontera` queda en 2.026 m y el recorrido regional sigue en 2.758 m. |
| Coricancha y orientación | El Coricancha se apoyaba en la altura del centro y la ladera lo enterraba por un lado; pasa a la cota más alta de su huella (+0,2 m) y la caja se extiende hasta el terreno, con lo que se lee como plataforma. La plataforma gana colisión y una rampa de acceso desde la plaza. Los conos de sector se ocultan en primera persona: el de S2 tapaba el camino y se podía atravesar. `region_player_check` comprueba que el marcador de S2 esté oculto con el jugador a pie. El protocolo de prueba humana sube a 0.2: plaza de la llacta como centro, cuesta abajo = Cusco, cuesta arriba = quebrada/paso/frontera, `H` para el POI cercano y `T` para la vista cenital. Incluye mapa de bolsillo y sección «si te pierdes». |
| Acequia del Cusco | La acequia urbana pasaba por `z ≈ 45` y atravesaba la casa de `(45, 45)`. Se mueve al corredor entre la plaza y la fila de casas (`z ≈ 30–36`). `CuscoBlockout` y `LlactaBlockout` exponen posiciones de casas y puntos de acequia; sus pruebas exigen ≥ 5 m de holgura y fallan si una canalización cruza una vivienda. |
| R7 como acequia | `CampaignRoute` gana `surface` (`path`/`water`). R7 se declara agua y se pinta azul, de 1,5 m, sin sombra; R1 y R3 siguen siendo los dos caminos marrones que llegan a Cusco. `route_network_check` comprueba que R1/R3 terminan en la plaza y que R7 termina antes, en el río. |
| Río regional y acequias | El cauce del río estaba excavado en el heightmap pero sin agua; solo se veían las acequias de 1,4 m como líneas azules. `CampaignRegion._build_water()` añade un río plano de 9 m con ribera de 15 m, y las acequias de S3/S1 pasan a 2,4 m. `region_terrain_check` comprueba ancho, longitud y cota entre orillas; la auditoría incluye `Rio`/`Ribera` y sigue en 280 mallas, 0 flotantes. |
| Auditoría de flotantes | Se añade `tools/blockout_float_audit.gd`: carga los seis sectores, compara 280 mallas con `get_surface_height` y clasifica por `blockout_kind`. Se corrigen los discos planos de nieve, bofedal, poza y plaza del Cusco con `add_terrain_disk`; las cintas locales de S3/S1/S5 con muestreo por borde; las terrazas de S4 y los cimientos de casas de S1/S3 con la altura mínima de su huella; y los postes de telar con su propia altura. La auditoría no exime techos por nombre: comprueba apoyo real con solape XZ y tolerancia de 0,35 m. Eso detectó el techo del refugio de S5, que estaba 0,5 m sobre las pircas; las pircas suben a 1,8 m y el techo se apoya en su remate. `add_box` extiende además las cajas hacia abajo hasta el terreno, salvo techos, toldos, vigas y casas con cimiento; el corral de llamas y los muros largos dejan de flotar sin añadir mallas. Resultado: `TOTAL meshes=280 floating=0`. El script corre en CI y falla si vuelve un flotante o un elemento sin apoyo. |
| Validación | Importación limpia; suite completa con 168 pruebas y 0 fallos; `region_player_check` OK; `region_walkthrough_check` OK (2.758 m, 23 min, seis sectores, ocho POI); exportación Linux de 130 MB y arranque headless sin errores ni advertencias de `res://`; enlaces relativos de los documentos tocados, 0 rotos; `gdlint`/`gdformat` de los dos archivos nuevos, limpios. |
| Evidencia | `build/evidencia/region_player.png` (aparición en R1) y `region_player_plaza.png` (camino y plaza tras 15 s). Son capturas de trabajo; las aprobadas se copiarán a `documentation/img/f2_blockout/`. |
| Pendiente | Prueba humana de 20–30 min y veredicto del responsable; arte, NPC, interiores y combate de mundo; revisión definitiva de la adopción de Terrain3D/Cyclops con el sector real. |

## 2026-11-19 — Cierre documental de la F0

**Decisión:** se cierra la F0 con las recomendaciones aprobadas por el responsable.

| Decisión | Valor |
|---|---|
| Duración | 6–8 h de historia principal; 8–12 h con contenido secundario |
| Región | 2–4 km² de área densa; hasta ~8 km² con wilderness |
| Portada | Cuatro campañas visibles; solo la 01 jugable hasta su fase |
| Campaña III | Ayacucho–Huanta–Cangallo como hipótesis principal, sujeta a expediente |
| Campaña IV | Mantaro; Huamachuco como epílogo narrado o secuencia final |
| Addons | Spikes de Terrain3D y Cyclops, no adopción definitiva |

**Cambios documentales:**

- `docs/09` se reescribe como biblia de mundo abierto: cuatro campañas, fases, reglas de guion y criterios de rigor.
- `docs/11` cierra el GDD: decisiones, accesibilidad, contenido por fase, guardado, pantallas, audio y vertical slice.
- `docs/12` desarrolla las cuatro campañas a nivel regional: lugares, historia principal, contenido no principal y riesgos.
- El dossier de la región Pachacútec se completa con rutas, 30 POI, 25 experiencias de exploración y clasificación GD/GR/GN.
- `docs/01`, `docs/05`, `docs/15`, `README` y `AGENTS` reflejan la F0 cerrada y F1 como siguiente fase.

**Consecuencias:** la F0 queda cerrada; la F1 no se abre hasta que el responsable lo indique. No se toca código, escenas ni assets en este cierre.

## 2026-11-19 — Giro a mundo abierto regional

**Decisión:** *Memorias del Perú* deja de ser una sucesión de escenas históricas lineales y pasa a ser una antología de cuatro RPG históricos de **mundo abierto regional**. Cada campaña tendrá una región continua con 2–4 km² de área densa (hasta ~8 km² con wilderness), vida cotidiana, NPC con rutinas, misiones principales y secundarias, descubrimientos y persistencia. La campaña 01 conserva la historia, el elenco y el registro histórico, pero los cinco actos se viven como fases del mismo territorio.

**Motivación:** la dirección lineal no satisfacía el objetivo de producto. El jugador recorría escenarios, no habitaba un lugar; los NPC existían solo mientras la escena estaba cargada; las decisiones se leían en la escena siguiente; no había guardado, navegación, reloj ni descubrimientos. La historia y el rigor histórico sí funcionaban y se conservan.

**Alternativas consideradas:**

1. **Ampliar los mapas actuales** y mantener los cinco actos como cinco zonas. Se descartó: produce cinco lugares desconectados y no resuelve la vida cotidiana, la persistencia ni la exploración.
2. **Mundo abierto de escala nacional** (decenas de km²). Se descartó: inviable para un equipo pequeño y para la GPU integrada; favorece mapas vacíos.
3. **Mundo abierto regional con densidad** (elegida): 2–4 km², una comunidad principal, varios núcleos, rutinas, contenido no principal y fases históricas. Permite un producto viable y medible.

**Consecuencias:**

- Se congelan **F4-L y F5-L** (las fases lineales); no se cierran ni se continúan. Su contenido queda como historial y banco de pruebas.
- Se abre **F0 — Redefinición a mundo abierto (documentación)**. Después vienen F1 (spikes), F2 (geografía y blockout), F3 (vertical slice), F4 (producción de la campaña 01), F5 (cierre) y F6 (campañas II–IV).
- La arquitectura cambia: entran `WorldClock`, `WorldState`, `SaveManager`, `ContentRegistry`, `SectorStreamer`, `NpcDirector`, `QuestDirector`, `WorldEventDirector`, navegación y datos por recursos.
- El inventario de campaña pasa a 16 huecos + 3 equipados + almacenamiento; el de 8 huecos queda como historial lineal.
- La duración objetivo pasa de 40–50 min a 6–8 h de historia principal.
- Se propone Terrain3D 1.1.0 y Cyclops 1.5.2 como candidatos, no adoptados; su adopción depende de F1.
- La geografía se clasifica con GD/GR/GN. La región de la campaña 01 es una hipótesis: Cusco preimperial, llacta ficticia, quebrada, paso y frontera chanca, con distancias comprimidas declaradas.
- Las campañas II–IV quedan como concepto y región propuesta; no se construyen hasta que la 01 esté cerrada.

**Documentos:** [docs/01](../docs/01_vision_y_alcance.md), [docs/02](../docs/02_arquitectura.md), [docs/05](../docs/05_plan_de_implementacion.md), [docs/06](../docs/06_estrategia_de_pruebas.md), [docs/07](../docs/07_convenciones_historicas.md), [docs/08](../docs/08_entorno_y_rendimiento.md), [docs/09](../docs/09_biblia_narrativa.md), [docs/10](../docs/10_plantilla_guion_de_escena.md), [docs/11](../docs/11_diseno_de_mundo.md), [docs/12](../docs/12_campanas.md), [docs/13](../docs/13_pipeline_de_escenarios.md), [docs/14](../docs/14_auditoria_y_migracion.md), [docs/15](../docs/15_resumen_de_la_redefinicion.md), [ficha de F0](../docs/fases/F0-redefinicion-mundo-abierto.md) y [dossier de región](../campaigns/01_pachacutec/documentation/mundo/README.md).

### F1.1–F1.6 — Núcleo de mundo y Terrain3D (2026-11-19)

| Cambio | Detalle |
|---|---|
| Reloj, estado y guardado | Se añaden `WorldClockService` (`core/world/world_clock.gd`), `WorldStateService` (`core/world/world_state.gd`) y `SaveManagerService` (`core/save/save_manager.gd`), registrados como autoloads `WorldClock`, `WorldState` y `SaveManager`. El reloj hace un día de juego en 48 min reales por defecto; el estado guarda fase, banderas, descubrimientos, NPC y cambios físicos; el guardado es JSON versionado por campaña/ranura, con escritura temporal y round-trip de mundo/reloj/jugador. |
| Definición y horario de NPC | Se añaden `ScheduleEntry` y `NpcDefinition` (`core/npc/`): franjas con cruce de medianoche, ancla, actividad, condiciones y niveles de simulación. `NpcDefinition.get_entry/get_anchor/get_activity` resuelven la rutina con el minuto y el estado del mundo. |
| Streaming de sectores | Se añaden `SectorDefinition` y `SectorStreamer` (`core/world/`): celdas de región, radio de carga y descarga con histéresis, carga asíncrona con `ResourceLoader.load_threaded_request`, descarga, sector siempre cargado y señales. La verificación usa tres escenas reales y descarga por radio. |
| Navegación | Se añade `NavigationService` (`core/world/`): mapa del `World3D`, ruta, alcance, longitud y punto más cercano. `navigation_check` valida dos regiones separadas por un hueco de 5 m unidas por `NavigationLink3D`; `test_navigation_service` cubre la consulta fuera del árbol. |
| Terrain3D | Se instala Terrain3D 1.1.0 (MIT) en `addons/terrain_3d` y se mide una escena de 512 × 512 m con 4 regiones, 50 árboles y 20 NPC de relleno: 113,5/114,0/114,5 FPS de media, 68 draw calls y 97 MB de VRAM en la UHD 770 (perfil Medio). La colisión se valida con un rayo. Adopción provisional para el blockout de F2; faltan texturas, vegetación densa, edificios, navmesh y exportación. |
| Cyclops | Se instala Cyclops Level Builder 1.5.2 (MIT) en `addons/cyclops_level_builder` y se valida un `ConvexBlockData` cúbico convertido por `CyclopsBlock` en malla con una superficie y forma de colisión. El plugin no se habilita por defecto para no registrar su autoload y se excluye de la exportación (`addons/cyclops_level_builder/*`). El addon deja un aviso de objetos sin liberar al salir en 4.7.2; se vigila en F2. |
| Sector gris | `grey_sector` integra 256 m de Terrain3D, una pirca de Cyclops convertida, una plaza con navmesh, 20 NPC con horario, cambio de ancla por hora y guardado/carga de fase, bandera y reloj. Tres pasadas: 94,1/89,2/89,6 FPS, 116–118 draw calls y 98,7 MB con carga del equipo 4,5–5,1. `grey_sector_check` en CI. |
| Navmesh sobre el terreno | Terrain3D no expone su malla ni su colisión como nodos: la colisión es un `Terrain3DCollision` con RID propio, así que `NavigationRegion3D.bake_navigation_mesh()` no ve el terreno. Se implementa `TerrainNavmesh` (muestreo de altura, rejilla con la orientación de Recast y horneado síncrono) y `NavmeshProfile`; los obstáculos se declaran como huellas XZ y se recortan. `NpcMover` sigue las rutas y el sector gris avanza la simulación de forma determinista. Resultado: 128 polígonos de −0,02 a 2,73 m, ruta al campo con relieve, pirca rodeada y 20 NPC que llegan caminando. Con carga 3,3–3,7: 94,2/94,8/95,0 FPS de media, p1 82,5–94,3, 91–94 draw calls y 98,7 MB. Las pasadas con carga 32–38 se descartaron por contención del equipo. |
| LOD de NPC | `NpcDirector` descarga los tier B fuera de 90 m, mantiene activos los narrativos y reparte el presupuesto de 60 activos y 25 animados por cercanía, con histéresis. `NpcSimActor` sustituye a la clase heredada `NpcActor` de la campaña lineal. El snapshot guarda minuto, posición y ancla de los tier A/B. En `npc_lod.tscn` (60 NPC, 25 animados) la mediana bajó de 76,8 a 64,6 FPS (15,9 %) con carga 47–50; 209–223 draw calls y 101,6 MB. Faltan personajes reales y MultiMesh para la multitud. |
| Streaming medido | `streaming_soak_check` encadena 60 ciclos de carga/descarga de una escena real: 21,4 ms de media, 32,2 ms el peor ciclo, 15,6 ms de hitch máximo y 1 KB de crecimiento de memoria estática. Sustituye en CI al recorrido de 10 minutos; el sector real con arte queda para F2. |
| Blockout F1.7 | `GreyBlockout` levanta seis casas y dos pircas Cyclops, 120 cápsulas de multitud y 180 matas de ichu en dos MultiMesh; las huellas de las casas recortan el navmesh. Comparación en el mismo proceso con carga 52–57: 63,9 FPS sin blockout y 62,1 con blockout (2,8 %), 255–287 draw calls, 101,7 MB y frame máximo de 30,3 ms. Presupuesto de sector fijado. F1 queda técnicamente cerrada, pendiente de la aprobación del responsable y de la adopción definitiva tras F2. |
| Cierre de F1 y apertura de F2 | El responsable aprueba cerrar F1 con los siete spikes medidos. Terrain3D y Cyclops quedan en adopción provisional hasta el sector real; el presupuesto de sector se fija en ≤ 350 draw calls, ≤ 250 MB, 60 FPS Medio y frame < 50 ms. Se abre F2 con el heightmap regional de 3,5 × 2,5 km como primera tarea. |
| Heightmap regional F2.1 | `CampaignRegion` genera el relieve de 3,5 × 2,5 km con una región de 1024 a 4 m: valle este-oeste, río serpenteante, quebrada, paso y cumbres. Alturas de sector: S1 3.392 m, S2 3.473 m, S3 3.619 m, S4 3.947 m, S5 4.090 m y S6 4.169 m; cumbres hasta ~4.800 m. Generación en memoria de ~1,5 s, 16 regiones internas. Clasificación GN/GR: es una propuesta de blockout, no una reconstrucción. Captura en `build/evidencia/region_overview.png`; `region_terrain_check` en CI. Falta DEM o aprobación del perfil y el terreno local de 1 m por sector. |
| Sectores y streaming F2.2 | `region_world` mantiene el terreno regional cargado y transmite seis escenas de sector con `SectorStreamer` (celdas de 512 m, carga 2 y descarga 3). Cada sector tiene su centro mundial, su clasificación y un marcador de blockout; S1–S6 se cargan y descargan sin cambiar de escena. `region_streaming_check`: S3 al inicio, S1 al este, S6 al oeste, descarga de S1/S3 y 0 fallos. Captura en `build/evidencia/region_streaming.png`. Falta el contenido real de cada sector (F2.4–F2.6), rutas y POI. |
| Rutas y navmesh F2.3 | Ocho `CampaignRoute` de blockout (R1–R8) dibujadas como cintas sobre el terreno con 3 m de muestreo y 0,8 m de separación. Seis navmeshes horneados sobre los límites de cada sector (paso de 6 m) y cinco enlaces creados tras la sincronización del mapa, con extremos proyectados al navmesh. `route_network_check`: 8 rutas, 6 regiones, llacta–Cusco 1.039 m y llacta–frontera 2.190 m. Horneado ~3,4 s en la referencia; es coste de blockout. Captura en `build/evidencia/routes.png`. Faltan caminos definitivos, vados, puentes y el recorrido de F2.8. |
| Blockout de S3 F2.4 | `LlactaBlockout` levanta la plaza de 18 m, 17 casas (12 exteriores, 4 interiores y la casa de Rumi), casa del curaca, telar, corral, manantial, acequia, huerto, horno y fogón. 69 mallas, 20 cuerpos estáticos y 9 etiquetas de POI; las casas quedan fuera del anillo de 21 m para no bloquear las salidas de R1, R2, R3 y R7. `llacta_blockout_check`: `LLACTA_OK houses=17 pois=9`. Medición con carga 18–30: 78,0/81,3/85,3 FPS, p1 59,7–76,5, 120 draw calls y 152 MB. Captura en `build/evidencia/llacta_blockout.png`. Faltan interiores, materiales finales y NPC. |
| Blockout de S1 F2.5 | `CuscoBlockout` levanta la plaza de 28 m, 28 casas de ayllu con callejones, Coricancha con plataforma, muros y recinto, mercado de seis puestos, taller textil, cuatro depósitos, acequia urbana y seis POI. `BlockoutKit` se extrae para compartir cajas, cilindros, cintas y etiquetas con S3. `cusco_blockout_check`: `CUSCO_OK houses=28 pois=6`, 111 mallas y 43 colisiones. Medición con carga 1,0–1,4: 76,4/79,2/82,3 FPS, p1 60,0–65,8, 247 draw calls y 128–137 MB. Captura en `build/evidencia/cusco_blockout.png`. Faltan interiores, muralla, multitud y mercado funcional. |
| Blockout del oeste F2.6 | `QuebradaBlockout`, `PasoBlockout` y `FronteraBlockout` completan S4–S6: terrazas, queñua, salto, cueva y cantera; zigzag, refugio, mirador y altar; bofedal, tambo, marcas, campamento, puesto y campo de batalla. POI: S4 5, S5 3, S6 5. `frontier_sectors_check`: `FRONTERA_OK s4=5 s5=3 s6=5` y rutas S4–llacta y S5–S6. Medición con carga 1,3–1,5: S4 80,0 FPS/146 draws, S5 95,5/103, S6 103,0/83; 127 MB. Capturas en `quebrada_blockout.png`, `paso_blockout.png` y `frontera_blockout.png`. Faltan clima, interiores, facciones y combate. |
| POI y descubrimiento F2.7 | Se crean `PoiDefinition` y `DiscoveryService`. 30 POI en `.tres` con ID, nombre, descripción, sector, clasificación, posición, radio, disparador y rango de fase. Casa de Rumi y plaza se conocen al empezar; el resto se descubre por proximidad, diálogo (casa del curaca, casa de ayllu) o evento (campo de batalla). El servicio alimenta diario y mapa solo con lo descubierto y persiste en `WorldState`. `poi_discovery_check`: `POI_OK total=30 discovered=6 start=2`, con fases y guardado. Falta UI de diario/mapa y conectar diálogos y misiones. |
| Recorrido regional F2.8 | `region_walkthrough_check` recorre el navmesh Cusco → frontera en pasos de 20 m, con streamer y descubrimiento activos: 2.758 m, 23,0 min a 2 m/s, los seis sectores vistos, S1 descargado al llegar a S6, 8 POI descubiertos, 0 fallos y ninguna pantalla de carga. Los puntos de enlace se aceptan como transitables. Al final, guardado/carga conserva los descubrimientos. La prueba humana de 20–30 min y la aprobación del blockout siguen pendientes para cerrar F2. |
| Modo de revisión del blockout | `region_world` pasa de una cámara a 130 m y nueve etiquetas simultáneas a una cámara cercana (38, 26, 48), etiquetas ocultas por defecto y una barra con las teclas: `H` muestra solo la etiqueta más cercana y `T` alterna vista cenital. Se añade `region_review_check` y capturas `region_review.png` / `region_review_labels.png`. El cambio es de revisión, no de juego; sigue sin jugador ni colisión. |
| Mundo caminable | La prueba humana de F2.8 no se podía hacer porque el mundo regional no tenía jugador. `region_world` instancia ahora `player_fps.tscn` en el camino de entrada a la llacta, con `first_person` activo por defecto: colisión dinámica de Terrain3D bajo los pies, streaming y descubrimiento siguiendo al jugador, rescate a 120 m de caída y sin manos ni arma. Las capturas y mediciones de blockout siguen usando la cámara de revisión con `first_person = false`. `region_player_check` anda 9 m sobre el terreno (hueco de 0,02 m), comprueba el seguimiento del streaming y el rescate. Queda pendiente la presentación del jugador, la interacción y el equipo. |
| Pruebas | `test_world_clock`, `test_world_state`, `test_save_round_trip`, `test_npc_schedule` y `test_sector_streamer` y `test_navigation_service` cubren avance, pausa, franjas, serialización, nombres inválidos, sobrescritura, ciclo mundo/reloj/jugador, horario diario, medianoche, condiciones, celdas, radios y longitud de ruta. `sector_streaming_check` carga y descarga escenas reales; `navigation_check` cruza dos regiones con un enlace. Se documentan en `docs/06` §3.4.1. |
| Alcance | No se integra todavía la posición real del jugador, la escena de mundo, el `NpcDirector` ni el LOD de simulación; eso es F3. Terrain3D y Cyclops quedan en adopción provisional para F2. La F0 queda cerrada y la F1 en curso. |

## 2026-11-19

| Cambio | Detalle |
|---|---|
| Actions en Node 24 | Se actualizan `actions/checkout` a v7, `actions/cache` a v6, `actions/setup-python` a v7 y `actions/upload-artifact` a v7. Las cuatro usan Node 24 y desaparece el aviso de deprecación de Node 20. Sin cambios de lógica, permisos ni retención de artefactos. YAML validado; CI en verde. |
| Limpieza documental y del ratchet | Se sustituyen las reglas activas que exigían ADR por decisiones en la bitácora (`docs/00`, `02`, `03` y `04`), se marcan las citas ADR como históricas y se corrigen los enlaces muertos de los `LICENSE.md` de texturas y modelos. El ratchet de tamaño baja a los tamaños reales (ciudad 2366, llacta 2284, paso 1371, npc_actor 582), retira `dressed_mannequin.gd` y falla si una entrada heredada ya no existe. `export_presets.cfg` deja de excluir una ruta UBC inexistente. La bitácora pierde la columna de commit vacía y gana el formato de decisión; `docs/06` §5 pasa a registro histórico y enlaza a la bitácora. `README.md` distingue plataformas verificadas. Enlaces relativos de todo el repositorio: 0 rotos. |
| Validación visual reutilizable | `docs/06` §4.1 fija el procedimiento: tomas fijas con cámara del jugador, HUD/manos ocultos, antes/después en `documentation/img/<tarea>/`, revisión de escala y paleta contra la guía visual, anacronismos, rendimiento con `scene_audit`/`measure_performance` y evidencia en la ficha y el PR. Se enlaza desde `docs/08`, la guía visual, la ficha de F4 y `AGENTS.md`. Sin cambios de código; las capturas de `capture_llacta_tour` siguen en `/tmp` y se copian a mano (deuda declarada). |
| Lint y formato de archivos nuevos | Se fijan `gdtoolkit 4.5.0` (`requirements-dev.txt`), `gdlintrc` (100 columnas, 400 líneas, 8 argumentos) y `.editorconfig`. La CI gana el job `lint`, que aplica `gdlint` y `gdformat --check` solo a los `.gd` añadidos en el PR o push; los archivos heredados sin formatear no se tocan. `docs/03` documenta el ratchet y los comandos, y `README.md` el requisito de Python. Probado con un archivo correcto (pasa) y uno incorrecto (falla por orden y formato). |
| Guardas de CI para pruebas y salida | Se añade `tools/check_test_inventory.py`: toda prueba `tests/test_*.gd` debe figurar en §3 de `docs/06`, toda prueba citada debe existir, ninguna `test_*.gd` puede quedar en una subcarpeta fuera del alcance de `run_tests.gd`, y los cinco recorridos de integración deben ejecutarse en CI. Se añade `tools/check_output.py`: la importación y cada ejecución fallan si aparece un `ERROR` o `WARNING` con `res://` o un `SCRIPT ERROR`. La CI gana el job `guard`, cachea Godot en el job de pruebas y revisa la salida de todos los pasos. `docs/06` retira `test_quaternius_characters`, documenta `test_mannequin_cast` y `test_session_acts`, corrige §3.5 y la descripción de la CI. Inventario OK (73 archivos y 5 recorridos); salida limpia en importación y pruebas. |
| Ficha de F4 y plan sin duplicación | Se añade `docs/fases/F4-arte-audio-equilibrio.md` con alcance, tabla de tareas (4.1–4.14), criterios por tarea, dependencias, riesgos, orden de recorte, checklist de cierre y deudas que pasan a F5. `docs/05` conserva solo el estado y los criterios de fase. La partida humana cronometrada, el contraste de dificultad y la prueba de humo pasan a F5. Se cierran por alcance 4.8 (equilibrio numérico) y 4.13 (composición del acto I); lo pendiente se traslada a 4.9, 4.12 y F5. `README.md` y la documentación de campaña enlazan a la ficha y dejan de repetir el estado. Enlaces verificados; sin cambios de código. |
| Reglas de trabajo por fase y PR | `AGENTS.md` pasa a 13 secciones: fase actual visible, stack fijado, plan previo para cambios importantes, tarea con criterio de aceptación, una rama y un PR, prohibición de adelantar fases, capas, verificación por alcance, informe con «no verificado» y autoridad de decisión. Se añade la plantilla de PR. Se corrigen las referencias a las secciones de `AGENTS.md` en `docs/00`, `docs/05`, `docs/bitacora.md` y los `LICENSE.md` de audio y texturas. Sin cambios de código; enlaces verificados. |
| Duda del acto I con E | El `DudaPoint` estaba disponible desde la mañana; si el jugador lo abría antes de tiempo, el punto se consumía y el paso «Escucha la discusión» quedaba sin interacción: E no hacía nada. `ActOneDirector` lo habilita solo en el paso `Doubt` (`_set_doubt_available`). Prueba nueva `llacta_doubt_check.gd`: sin foco temprano, el rayo y la E reales abren la duda, la E avanza la respuesta y el flujo pasa al mensajero; añadida a CI y a `docs/06`. 141 pruebas, mensajero, recorrido y arco OK. |
| Tráiler de redes | Se capturan 960 fotogramas por formato con cámara libre, HUD y manos ocultos, y se montan cuatro piezas: 35 s y 15 s en 9:16 y 16:9, con rótulos en español, subtítulos en inglés quemados, etalonaje, música «Over The Andes» (Pixabay, IA) y efectos del juego. La casa de Rumi da el antes/después (paño de ausencia → lumbre) sin revelar el final. Herramientas `tools/trailer_capture.gd`, `trailer_post.py`, `trailer_audio.sh` y `trailer_build.sh`; ficha en `docs/trailer_redes.md`; piezas en `build/trailer/` (ignorado por Git). Verificado con `ffprobe` y fotogramas clave; −13,9 LUFS. |

## 2026-11-18

| Cambio | Detalle |
|---|---|
| Mensajero a tiro tras la duda | El `DudaPoint` se retira al terminar su diálogo (`CampPoint.set_available(false)` apaga la capa de interacción) y el mensajero se acerca al punto de la duda, dentro del rayo de 3 m. La opción «Escuchar» se prueba con el botón y el avance con E reales; `llacta_messenger_check` recorre el rayo desde el punto de la duda. 141 pruebas, walk y mensajero OK. |
| Composición del territorio y vivienda | La llacta gana la red de caminos visibles de la referencia: diez rutas de 3 m con cinta de tierra y bordes de piedra en `MultiMesh`; borde de pirca bajo con cuatro entradas; manantial con pileta, acequia, juncos y la tarea del agua; mirador con parapeto y banco en el paso norte; roquedales; fondo de valle con campos y caserío. `HouseKit` unifica ancho, fondo, altura, escala, tinte y colisión de las cinco variantes en llacta y Cusco (antes todas usaban una base de 6 × 5 m). `LlactaPaths`, `LlactaPlazaEdges`, `LlactaSites` y `ValleyBackdrop` viven fuera de `llacta.gd`. 141 pruebas; `test_llacta_layout`; recorrido real `llacta_walk_check` OK; `ARCO_OK`; arena. Medición limpia: draw calls 294/270/331/306/315 y Cusco 63,8 FPS con p1 60,0 y carga 0,45–0,51. Capturas de [plaza](../campaigns/01_pachacutec/documentation/img/acto_i/llacta_plaza.png), [manantial](../campaigns/01_pachacutec/documentation/img/acto_i/llacta_manantial.png), [camino norte](../campaigns/01_pachacutec/documentation/img/acto_i/llacta_camino_norte.png) y [mirador](../campaigns/01_pachacutec/documentation/img/acto_i/llacta_mirador.png). |
| Acto I con objetivos visibles | Se porta el flujo de pasos de la referencia a `core/systems/slice/` (`SliceStep`, `SliceFlow`, `SliceSequence`) y se dirige el acto I con `ActOneDirector`: mañana → honda → cuatro encargos (bastan tres) → duda → mensajero → asamblea. `QuestTracker` muestra objetivo, contador, lista de encargos solo en su paso y banda de aviso; `QuestMarker` señala a la madre, el blanco, la duda, el mensajero y la plaza; el diario completa `encargos`. `SlingDrill` sustituye el «pulsa E» por un blanco de paja, apuntado con la vista y clic, piedra visible, gesto de arma y tres aciertos. El mensajero ya no aparece automáticamente al tercer encargo: llega tras la duda. Apoyar a Puma baja la reputación ante el Cusco y el arco lo refleja al perder un aliado si no se compensa. Capturas de [mañana](../campaigns/01_pachacutec/documentation/img/acto_i/acto_i_01_manana.png), [honda](../campaigns/01_pachacutec/documentation/img/acto_i/acto_i_02_honda.png) y [encargos](../campaigns/01_pachacutec/documentation/img/acto_i/acto_i_03_encargos.png). 140 pruebas, `ARCO_OK` y arena; draw calls 265/270/334/272/283; FPS no concluyentes por carga 17–27. |
| Chaquitaclla del Agricultor | Se añade `pch_prop_chaquitaclla.glb` (430 triángulos, 1,48 m, estribo de 22 cm, madera y punta endurecida, sin metal), generado por `pch_models.py` y plantado en la primera terraza junto al Agricultor. Ficha PCH-037 (H/R, pendiente de firma). La llacta pasa de 248 a 249 draw calls. Se corrige la cámara de `capture_quaternius`, que tras los arquetipos volvía a la del jugador. 134 pruebas, captura nueva |
| HijoPuma sin base infantil | Se revisa el pack UBC Standard: solo incluye los cuerpos Superhero (hombre y mujer); Regular/Teen son de la versión Source de pago, no usada. No hay base infantil gratuita compatible con el rig Q y no se mezcla otro set. Se cierra la decisión con el Joven Q a 1,20 m y una prueba de altura. 135 pruebas |
| Mano articulada y manto con muelles | Los diez GLB Q pasan a 71 huesos: 65 de UBC más 6 de manto (`Cape_L/C/R_1/2`) con pesos en el paño. `NpcActor` y `CharacterModelVisual` montan `SpringBoneSimulator3D` con cápsulas en pelvis y cintura; la multitud no simula muelles. La mano en primera persona articula las falanges y cierra el puño al golpear. Capturas y medición nuevas: llacta 249 draw calls/222,3 MB y 101,7 FPS; Cusco 288/230,8 MB y 70,6 FPS. 136 pruebas |
| Mandíbula de habla | Se añade el hueso `Jaw` (72 huesos: 65 UBC + 6 de manto + 1 mandíbula) y se reparte el labio inferior, el mentón y la barba entre `Head` y `Jaw`. `CharacterFace` abre y cierra la boca mientras suena `talk`; la multitud no anima la cara. Es animación de habla, no fonemas ni parpadeo. 137 pruebas |
| Mano de maniquí en primera persona | Se sustituye la mano detallada de UBC por una mano de maniquí: antebrazo extraído del UAL1 (`tools/blender_mannequin_forearm.py`, 218 vértices, dos superficies) y palma, cuatro dedos separados y pulgar primitivos. Pose abierta para interactuar y puño cerrado para la honda y la porra; la pose se hornea al fusionar las piezas en dos mallas (piel y juntas), de ~30 draw calls a 2 por mano. Capturas en partida con honda y porra. 144 pruebas, arena y arco completos. Queda pendiente de revisión por el responsable. |
| Retirada del legado UBC | Se eliminan los diez GLB `pch_npc_*`, sus textiles y caras, la base/pelo UBC, `CharacterCatalog`, `CharacterFace`, `CapeSprings`, `QuaterniusMaterials`, `DressedMannequin`, el shader de tela y las herramientas de personajes UBC; `CharacterModelVisual` y `NpcActor` quedan solo con el maniquí. Sin cambio de draw calls ni memoria. 139 pruebas, arena y arco; la mano sigue en revisión. |
| Elenco de maniquíes integrado | La llacta, el Cusco, el paso y las chancas usan los diez looks sobre `OutfitMannequin`; `CharacterOutfit` fusiona las piezas por hueso con colores de vértice (tres mallas de ropa y dos del cuerpo) y `MannequinLooks.crowd_from` reduce la multitud. Los clips lógicos de UAL1/UAL2 conservan idle, walk, run, talk, work, weave, tired, attack, hit y death; el chanca lleva porra. Medición: llacta 257/145,2 MB, paso 270/121,1, Cusco 334/158,5, posguerra 259/145,3 y obra 275/140,2, bajo 350. 150 pruebas, arena y arco. El legado UBC ya no se carga y queda pendiente de retirada; la mano sigue en revisión. |
| Diez looks de maniquí | Se completan los diez papeles del elenco sobre el UAL1: Curaca, Sisa, Chanca, Anca, Puma, Madre, Hermano, Joven, Anciana y Mensajero, con alturas de la tabla de la llacta. Se corrige el Curaca (sin orejeras ni oro) y el Chanca (unku oscuro con acento teal); se añaden lliclla delantera con tupu, melena posterior o paño y el bulto/correa del mensajero. Capturas `maniquies_principales.png` y `maniquies_apoyo.png`. 144 pruebas; los looks aún no se usan en NPC. |
| Prototipo de maniquíes UAL1 | Se porta el sistema de la referencia: `CharacterLook`/`LookPart`/`CharacterOutfit` sobre el UAL1 de Quaternius, tres looks (Curaca, Sisa, Chanca), mano/antebrazo extraídos con `tools/blender_mannequin_forearm.py` y panel de objetivo arriba a la izquierda con fondo oscuro. Capturas en `documentation/img/prototipo/`. 144 pruebas; el elenco UBC sigue activo hasta aprobar el prototipo. |
| Pase visual: casas, llama y tarjetas | Las casas de la llacta pasan por `SurfaceMaterials` al cargar el modelo (piedra, paja y madera); la llama del fuego comunal es un shader billboard; la tarjeta del acto IV baja a 0,80 de opacidad; la del acto III se divide en párrafos; la porra de PNJ se oculta a menos de 1,4 m; la honda usa correa fina y bolsa; la mano de interacción baja a 0,68. 140 pruebas; llacta 220, paso 258, Cusco 297, posguerra 218 y obra 243 draw calls. |
| Revisión general: HUD y puño del arma | La pista superior baja a 72–114 px para no quedar bajo la banda de 64 px; la tarjeta de fin espera 0,35 s antes de mostrar el texto y lo desvanece con el fondo; la honda y la porra llevan un puño de bloqueo con manga. Se extrae `HudText.reading_seconds` para que `hud.gd` no crezca (612 líneas). 139 pruebas; draw calls llacta 248, Cusco 297. |
| Parpadeo y cejas | Los diez GLB Q pasan a 76 huesos (65 UBC + 6 de manto + 1 mandíbula + 4 de expresión). `Blink_L/R` baja el párpado superior y `Brow_L/R` alza la ceja; `CharacterFace` parpadea cada 2,8–6,2 s y alza las cejas al hablar, también en la multitud. Se corrige el uso de `set_bone_pose_position`, que es absoluto en el esqueleto y no un desplazamiento. Capturas nuevas `curaca_blink` y `curaca_brows`. 138 pruebas |

## 2026-11-17

| Cambio | Detalle |
|---|---|
| Rendimiento del Cusco | El desglose de `scene_audit.gd --breakdown` mostró que la multitud del Cusco pesaba 173 draw calls y el pase de sombra 266. La multitud oculta el tupu por material y conserva las cejas; solo cuerpo y ropa proyectan sombra, y ojos, cejas, tupu y pelo quedan fuera del pase. Llacta 248 draw calls/222,2 MB, paso 244/162,8 MB, Cusco 288/230,8 MB, posguerra 226/222,8 MB y obra 257/217,4 MB: los cinco actos bajo el presupuesto de 350. Tres pasadas por acto con carga 4,3–6,9: Cusco 62,6 FPS de mediana y p1 60,0 (peor p1 54,8). 133 pruebas, arena y arco completos |

## 2026-11-16

| Cambio | Detalle |
|---|---|
| Quaternius único | Se retira el elenco MakeHuman/Rocketbox, el híbrido Rocketbox y el injerto de cabeza MakeHuman. Todos los papeles usan los diez GLB Q: Tejedora = Anca, Agricultor = Joven, HijoPuma = Joven a 1,20 m, heridos y comitiva comparten Madre/Hermano/Joven. Se elimina `--visual-set`; el juego carga Q por defecto. LOD de multitud (cejas/tupu). Llacta 321 draw calls/222,2 MB; Cusco 413/230,8 MB, sobre el presupuesto de 350; 131 pruebas, arena y arco completos |
| Textiles andinos | Se integra el atlas textil de `pch_people.py` en los diez personajes Quaternius: franjas verticales, lliclla/manto con cenefas, faja con rombos, tupu de cobre con disco y alfiler, chuspa con correa y cuello alto con abertura estrecha. Se ensancha la nariz, se llenan los labios y se pinta el pliegue epicántico. Los GLB embeben el atlas textil (1,4–2,1 MB); cuerpo/cara siguen compartidos. Llacta 310 draw calls y 225 MB; Cusco 349 y 245 MB, a uno del presupuesto. 131 pruebas |
| Familia de la llacta | Se migran la madre (`Habitante1`), el hermano (`Habitante2`), Puma (`Principal2`) y Anca (`Anca`) a Quaternius con caras de 1024 y ropa propia: anacu/lliclla/tupu, unku/manto/chuspa y autoridad comunal sin t’oqapu. Puma y Anca comparten los rasgos andinos de los arquetipos. HijoPuma sigue legacy por falta de base infantil en UBC. Llacta 300 draw calls y 209 MB; Cusco 343 y 233 MB. 131 pruebas |
| Fusión de estática | `StaticMeshBatch` fusiona por material/tinte casas, props, mercado, mobiliario, puerta, remates de muro, terrazas, santuario y vegetación del Cusco y la llacta. El Cusco baja de 494 a 343 draw calls (328 legacy) y la llacta de 341 a 297; el presupuesto de 350 se cumple. La memoria sube ~8 MB por la copia de vértices; los originales quedan ocultos. 131 pruebas; capturas de santuario y mercado sin regresiones |
| Arquetipos andinos | Se añaden `pch_npc_anciana_q` (mujer mayor, canas, trenzas, anacu y lliclla) y `pch_npc_joven_q` (hombre joven, unku, faja y chuspa) con texturas de cara propias, cejas y edad. Ocupan dos de los diez puestos de la multitud del Cusco; el resto sigue con el elenco anterior. Se refuerzan los rasgos andinos —pómulos anchos, nariz recta, labios llenos, piel media/oscura— sin caricatura. Cusco 69,1 FPS, 494 draw calls y 219 MB; +14 draw calls frente al elenco anterior. 131 pruebas |
| Caras Quaternius | Se generan texturas de cara de 1024 por personaje desde la albedo 2048 de UBC con `tools/build_face_textures.py`: tono horneado, labios, ojeras, líneas de edad, grano y cejas más suaves (`pch.brow_*`). El Curaca suma mejillas hundidas y papada; Sisa, cejas finas y labios llenos. `QuaterniusMaterials` separa piel, pelo, cejas y ojos de `SurfaceMaterials`. 131 pruebas; llacta 111,0 y Cusco 71,7 FPS con carga 9,5; +2 MB de vídeo |
| UAL2 y texturas compartidas | Se extrae `UAL2_Prototype.glb` (11 clips, CC0) de UAL2 Standard con `pch_ual2_library.py`: `idle_b`, `work` y `hit` sustituyen sus equivalentes de UAL1. Los GLB de personaje dejan de embeber texturas y `SurfaceMaterials` comparte una sola vez las texturas de `base/`; bajan de ~10 MB a 4,5 MB en total y el Cusco baja ~9 MB de vídeo. 130 pruebas; llacta 114,8 y Cusco 73,1 FPS; +5/+8 draw calls |
| Prototipo Quaternius | Se añaden cuatro personajes sobre Universal Base Characters (CC0, estándar gratuito): Mensajero, Sisa, Curaca y Chanca. `pch_quaternius.py` conserva la cabeza UBC, añade ropa, trenzas, cintas, chuspa, tupu y sandalias, y exporta GLB sin animaciones; `QuaterniusClips` copia UAL1 (`idle`, `walk`, `run`, `talk`, `attack`, `hit`, `death`). `CharacterCatalog` activa el set con `-- --visual-set=quaternius`; el anterior sigue por defecto. 130 pruebas, arena y arco con el set nuevo; capturas en `documentation/img/personajes/`. Límites: cuerpos aún atléticos, caras con la misma topología base, sin expresiones faciales, mano propia sin articulación por dedo y multitud del Cusco sin migrar; el Cusco se mueve entre 65 y 72 FPS |
| Vídeo actual | Se regraba la pasada guionizada con el estado actual: 1:58, 1280×720, 30 fps y 16 MB en `build/partida_completa_actual.mp4`. El grabador incluye 4 s de combate en el paso y 3 s por oleada en el Cusco, recarga piedras, llama al ataque de la escena e inclina la cámara; la tarjeta de fin sube a 0,93 para leerse sobre la obra. Clips `build/combate_paso_actual.mp4` y `build/combate_cusco_actual.mp4`, hoja de contacto y fotograma final. `build/` ignorado por Git |
| Guardarraíles de entrega | Se añaden `export_presets.cfg` (Linux/Windows), CI de GitHub Actions (importar, pruebas, exportar y arrancar el build) y `tools/check_gdscript_limits.py`: los archivos nuevos no pasan de 400 líneas y los siete heredados quedan congelados. La exportación local de Linux (128 MB) arranca en headless |
| Guía visual y paletas 4.9 | Se escribe `guia_visual.md` con idea, escala, formas, luz, «qué evitar» y una paleta por acto; `PaletteTuning` aplica cielo, sol, ambiente, niebla y exposición desde `resources/palettes/`. `capture_palettes.tscn` genera las cinco capturas de referencia. El acto IV deja de llevar colores en código: la paleta manda |
| Sensación de combate 4.11 | `CombatLoadout` separa anticipación, ventana activa y recuperación; el impacto añade hitstop, golpe de cámara y destello; el escudo tiene parry de 0,15 s y bloqueo del 70 %; los chancas avisan el golpe y comparten fichas (máximo dos a la vez). La arena con bot resuelve tres enemigos con ≤ 2 atacantes. El bot descubrió que el cadáver seguía bloqueando el rayo; el cuerpo derribado ya desactiva colisión. 126 pruebas; `ARCO_OK` |
| Registro de tuning | Se añade `docs/combat-tuning-log.md` con los valores iniciales, las invariantes y lo que falta por verificar con una persona |

## 2026-11-15

| Cambio | Detalle |
|---|---|
| Medición final de Bajo | Tres pasadas del perfil Bajo con el arte nuevo y carga 1,6–3,8: llacta 102,4, paso 102,0, Cusco 74,2, posguerra 124,5 y obra 105,3 FPS de mediana. El mínimo es 73,8, muy por encima del objetivo de 30. Se actualizan `docs/05`, `docs/06` y `docs/08` |
| Vídeo final | Se regraba la pasada guionizada con el arte final (cordilleras con nieve, escala 0,68 y HUD actual): 1280×720, 30 fps, 1:45 y 14 MB en `build/partida_completa.mp4` (ignorado por Git). La hoja de contacto y el fotograma final acompañan al vídeo |
| Medición final 4.10 | Tres pasadas válidas con la escena final (cordilleras, shader aligerado y escala 0,68) y carga 1,8–2,7: llacta 89,4, paso 93,4, Cusco 63,6, posguerra 97,5 y obra 90,5 FPS de mediana. Los cinco actos superan los 60; el Cusco queda en 63,2 en la peor pasada. Con esto se cierra el rendimiento en Medio |
| Rendimiento con cordilleras | Tanda completa de tres pasadas con las montañas nuevas: llacta 87,3, paso 79,8, Cusco 59,4, posguerra 94,3 y obra 85,6 FPS de mediana. El Cusco queda por debajo de 60. Se aligera el shader (variación por vértice, nieve condicional) y la escala de Medio baja de 0,70 a 0,68; la medición final queda pendiente por carga externa |
| Alcance de arte 4.9 | Se corrige el alcance pendiente: el elenco ya tiene reposo, habla, trabajo, caminar, correr, mirada y manto simulado, y la biblia excluye retratos y voces. El arte que falta queda en texturas finas de roca, props de detalle y mezcla de audio escuchada |
| Niveles de audio 4.9 | Se añade `tools/audio_levels.py`, que decodifica cada audio a estéreo y mide duración, pico, RMS y clips. Los 19 archivos están sin clip (picos entre -3,2 y -13,9 dBFS) y sin efectos casi mudos; la escucha por acto sigue pendiente. El primer análisis daba un falso clip en `honda_impacto.wav` por bajar a mono y sumar canales |
| Roca y nieve 4.9 | Las cordilleras ganan estratos por ruido y nieve sobre una línea irregular en las cumbres medias y lejanas; la luz separa sombra fría y sol cálido. La nieve solo aparece en las bandas altas, con umbral y fuerza por material. 118 pruebas; `ARCO_OK` |
| Medición pendiente 4.10 | La herramienta de rendimiento ahora limpia `CampaignState` entre actos: las banderas de un acto cambiaban la puesta en escena del siguiente y los draw calls. La re-medición tras las cordilleras con volumen no se pudo completar: el equipo estuvo entre carga 30 y 40 por procesos externos y las pasadas contaminadas daban 53–59 FPS en el Cusco. Se obtuvieron dos pasadas válidas con el shader anterior (Cusco 61,1 y 59,6); falta la tercera. Después se aligeró el shader de cordilleras, sin re-medir |
| Cordilleras con volumen 4.9 | Las cordilleras de la llacta y las colinas del Cusco dejan de ser cortinas planas: `DistantRange` genera bandas polares con ladera de entrada, cresta y ladera de salida, altura por ruido de crestas y normales; `range_shade.gdshader` hornea la luz del sol y mezcla la bruma por distancia y altura. La llacta usa tres bandas superpuestas y el Cusco comparte el generador con su paleta. Capturas de los cinco actos revisadas; faltan texturas de roca y el pase de audio. 118 pruebas; `ARCO_OK` |
| Re-medición 4.10 | Tras el pase visual se repiten las tres pasadas de Medio con carga 2,6–2,8: llacta 87,2, paso 88,5, Cusco 62,4, posguerra 99,6 y obra 84,0 FPS de mediana. La obra marcó 420 draw calls en la primera pasada y un p1 de 26,6 en otra; la mediana no cambia, pero el acto V queda bajo observación |
| Pase visual 4.9 | Nubes: bordes suaves, menos opacidad y horizonte alto para que no se corten contra las crestas. Cordilleras de la llacta: tres capas más separadas, cresta sin serrucho y degradado de base a cima; el Cusco gana un anillo lejano más alto y oscuro que ya no deja una línea clara sobre las colinas. Terreno de llacta y paso a 96 de resolución, macro más marcado y más piedras. La junta del refugio del paso deja de leerse como una caja negra. Capturas de los cinco actos revisadas; faltan animaciones, retratos y mezcla de audio. 118 pruebas; `ARCO_OK` |
| Rendimiento 4.10 | Tres pasadas de Medio a 1080p con la herramienta de medición, que ahora calienta 60 fotogramas, muestrea 300, publica FPS medio y p1 y anota la carga del sistema. El Cusco era el único acto por debajo de 60 (55,6 FPS): el SSAO costaba 17 FPS y bajar solo la escala no bastaba. Se decide mantener el SSAO y bajar la escala 3D de Medio de 0,83 a 0,70; el Cusco queda en 62,2 FPS de mediana (rango 58,0–62,6) y el resto entre 86 y 91. Se actualizan `docs/04` y `docs/08` |
| Duración 4.8 | Los cinco mundos marcan su acto en el registro de sesión (`act llacta/paso/cusco/posguerra/obra`), de modo que una partida jugada con `--session` deja la duración por acto sin cronómetro externo. Se añade `tools/session_duration.py`, que resume inicio, fin, duración y total (y `--json`), y la prueba `test_session_acts`. El protocolo queda en `docs/06` §4; la partida humana sigue pendiente. 118 pruebas; `ARCO_OK` |
| Combate y HUD 4.7 | Honda, porra y escudo con cambio 1/2/3; la honda consume piedras y la porra alcanza 1,6 m; el escudo bloquea el 70 % y consume aliento. La salud se lee en una viñeta, la respiración sintetizada acompaña al aliento, la munición aparece junto a la mano y se retira la barra fija de estado. Se añaden `CombatLoadout`, `FirstPersonWeapon`, `BreathingAudio`, `respiracion.wav`, el shader de viñeta y las acciones `attack/block/weapon_*`. 117 pruebas; `ARCO_OK` |
| Cierre de escenas 4.6 | Se cierran las 7 escenas parciales del guion de escenas: la duda se acerca al fuego, la marcha nombra al inca que huyó, el campamento deja de duplicar «Descansar», el coste cae al empezar la última oleada, el curaca vecino interviene y Anca testifica en la asamblea, `maiz_repartido` paga en el cierre y la obra usa los verbos y habilidades del acto I. Se eliminan `distraccion_cuerda` y `marcha_silencio`, se añaden rótulos de nombre, campos sin cuidar y el cruce del paso activa la emboscada si se rodea el disparador. 115 pruebas; `ARCO_OK` |
| Guion de escena 4.5 | Se añade la plantilla `docs/10_plantilla_guion_de_escena.md` y el `guion_escenas.md` de la campaña 01: 22 fichas con lugar, momento, personajes presentes, bloqueo, cámara, textos, decisiones, banderas, consecuencias, aceptación y deudas. Se actualizan la biblia y el guion de campaña a v1.1, se enlazan desde `docs/09` y se documenta la matriz de banderas y finales. 113 pruebas; `ARCO_OK` |
| Alineación con la biblia 4.4 | La casa de Rumi vuelve al este (House04) y la familia se calcula desde su puerta; la cuenta del sur y la del este varían con el coste y el explorador perdonado; Puma tiene línea propia si se reconcilia tras perder a su hijo; Anca reduce el aliento máximo al cargarlo y consume agua y coca al dejarlo; IV.4 y V.2 tienen mensajero visible; la familia se reúne en el umbral del cierre; la asamblea de I y IV se puebla; el acto IV tiene luz fría y heridos; la obra del acto V marca el oficio; la trampa es obligatoria; `paso_cruzado`, `viracocha_muerto`, `casa_reconstruida` y `carga_anca` pagan donde el guion dice. 112 pruebas; `ARCO_OK` |
| Cierre narrativo 4.3 | El acto II cobra cargar a Anca (aliento y salud) o dejarlo (reputación y ánimo). El acto III solo asigna el costo del hijo de Puma si los jóvenes se unieron, hace caer al defensor en la plaza y conserva el nombre en el epílogo. La casa de Rumi se traslada al oeste, la familia vive junto a ella, la posguerra la cubre con un paño y la obra la repara con umbral y lumbre; el acto V añade la quinta obra y el cierre enfoca la casa. La asamblea de IV paga el maíz guardado y el apoyo al curaca, y varía el silencio. La introducción y el aviso del mensajero quedan cableados. 103 pruebas; `ARCO_OK`; vídeo guionizado I–V en `build/partida_completa.mp4` |
| Puesta en escena 4.2 | Cusi recibe el mensaje en la puerta y se traslada al santuario al terminar la conversación; la llegada tiene objetivo e interlocutor visibles. Las cuatro preparaciones tienen puesto de trabajo visible y el oficio elegido queda anotado en el diario. La trampa incorpora al curaca vecino y enfoca su diálogo. Las cuentas se hacen en las puertas de las casas reales, con un paño de ausencia, y el resaltado se limita al objetivo. Los puntos de preparación, recluta, trampa, víspera y Cusi se retiran durante la defensa. 100 pruebas; `ARCO_OK` |
| Cierre jugable P0 | El campamento reparte sus seis opciones en dos páginas de cuatro y ya no pierde «Compartir coca» ni «Otro día será». El resaltado se limita al objetivo y no ilumina la escena entera al enfocar un punto de conversación. El diario recibe foco, se navega con flechas y libera el puntero. Las tarjetas de fin se cierran con E, Intro o R, bloquean al jugador y el objetivo de la defensa pasa a «Sostén la plaza». Se corrigen los contadores de encargos y obras. 99 pruebas; `ARCO_OK` |
| Cierre del guion y de los sistemas de campaña | Se corrige la tarjeta de fin para mostrar el cuerpo narrativo (muerte de Viracocha, nombre de Pachacútec y variantes). Se añaden intro, duda, mensajero, recursos persistentes, oficio aplicado, Sisa, reputación, Palabra, diario en los cinco actos y puntos de control. El acto II gana marcha, llegada y preparación; el III, trampa, tres oleadas y costo con nombre; el IV, cuentas y asamblea con Palabra; el V, telar y tres finales. PCH-032 a PCH-036 verificadas. 97 pruebas; `ARCO_OK`; medición de rendimiento por acto. Pendiente: arte/audio, equilibrio y duración real |
| Arco completo I–V en gris | Se encadenan llacta (acto I), paso (acto II), Cusco (acto III), llacta de posguerra (acto IV) y llacta en obra (acto V): asambleas, costo de la batalla, muerte de Viracocha y nombre nuevo. La portada abre la campaña y cada acto entrega el testigo al siguiente. Vídeo de 58 s en `build/campana.mp4` (1080p30). 91 pruebas, 0 advertencias; `ARCO_OK`. Pendiente: pase de arte del paso y de la posguerra, guion escrito y puntos de control |
| Acto I jugable en gris | La portada abre la llacta: terreno con relieve, ocho viviendas, tres terrazas con surcos, dos corrales, fuego comunal, vegetación y siete personajes con «Hablar» (madre, hermano, Sisa, curaca, Puma, tejedora y agricultor). Cuatro encargos: los tres primeros dan agua, maíz y manta, fijan el oficio y cambian el objetivo. Se conecta el MCP de Blender al proyecto. 88 pruebas en verde |
| Inicio de la campaña El despertar del Sol | Se aprueba la biblia de la campaña en cinco actos y el expediente histórico que la sostiene. La campaña se construye desde cero sobre el motor y el núcleo RPG existentes: acto I (llacta, encargos con recursos, familia, duda, mensajero y asamblea), acto II (paso, emboscada, Cusco, reclutamiento y preparación), acto III (defensa y costo), acto IV (posguerra y asamblea) y acto V (reconstrucción y nombre nuevo). Se ordenan las fuentes: la biblia narrativa general manda en lo narrativo y el plan fija las fases. 86 pruebas del motor en verde |
