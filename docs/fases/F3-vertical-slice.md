# F3 · Vertical slice de mundo abierto — tareas

**Estado:** **cerrada** (2026-12-21; ficha histórica) · **Apertura:** 2026-11-20. Acta firmada: [F3-acta-de-cierre.md](F3-acta-de-cierre.md). La fase activa es F4: [ficha de F4](F4-produccion-campana-01.md).
**Precondiciones:** F2 cerrada; campaña 01 rediseñada ([docs/09](../09_biblia_narrativa.md) §3); fichas PCH-039 y PCH-040 en el registro.
**Objetivo:** demostrar que el mundo se puede **habitar y jugar**: la ciudad que se queda y el día de Carmenca.
**Alcance:** fases 1 y 2 de la campaña. Fuera: la embajada a la llacta, Xaquixaguana y el epílogo político.
**Criterio de fase:** el de [docs/05](../05_plan_de_implementacion.md) §Fase 3.

## 1. Tareas

| # | Tarea | Estado | Criterio de paso | Evidencia |
|---|---|---|---|---|
| 3.1 | Ciudad habitable | **Cerrada** (pasada humana del 2026-12-21) | Aparición en el arrabal; arrabal, plaza y Coricancha recorribles sin huecos; 60 FPS Medio | `city_check`, `cusco_blockout_check`; 38 casas, 10 en el arrabal, 234 draw calls y 69,3 FPS |
| 3.2 | Tres interiores | **Cerrada** (pasada humana del 2026-12-21) | Casa del jugador, casa de la curáca y taller transitables; ≤ 15 draw calls por interior | `interiors_check`; 3 puertas, 3 vestidos y vuelta exacta |
| 3.3 | Ciclo día/noche | **Cerrada** (pasada humana del 2026-12-21) | `WorldClock` mueve sol, ambiente y niebla; amanecer, tarde y noche legibles | `day_night_check`; sin saltos en 96 muestras |
| 3.4 | Población | **Cerrada** (pasada humana del 2026-12-21) | 24 NPC, 8 nombrados, rutinas de mañana, tarde y noche; sin atascos en 20 min | `city_population_check`; 24 y 8, 0 dentro de casas |
| 3.5 | Misión principal | **Cerrada** (pasada humana del 2026-12-21) | Tres etapas con estado persistente y diario | `mission_check`, `city_save_round_trip` |
| 3.6 | Secundarias y descubrimiento | **Cerrada** (pasada humana del 2026-12-21) | Dos actividades con consecuencia y un lugar descubierto sin marcador | `side_activities_check` |
| 3.7 | Descanso y guardado | **Cerrada** (pasada humana del 2026-12-21) | Dormir avanza el día; guardar/cargar conserva hora, NPC, misión e inventario | `city_save_round_trip`; día 4 a las 8:00, 8 NPC y posición a 0,1 m |
| 3.8 | Preparación de la defensa | **Cerrada** (pasada humana del 2026-12-21) | Fosos y púas construibles, persistentes y leídos por la batalla | `defense_works_check` |
| 3.9 | Carmenca | **Cerrada** (pasada humana del 2026-12-21) | Tres oleadas, aliados y estandarte como objetivo; sin bloqueos | `carmenca_check` |
| 3.10 | Cierre de la slice | **Cerrada** (acta 1.0 firmada el 2026-12-21) | 30–45 min jugados, presupuesto medido y acta del responsable | [Protocolo](../../campaigns/01_pachacutec/documentation/prueba_vertical_slice.md), [acta](F3-acta-de-cierre.md), `measure_battle` |

## 2. F3.1 — Ciudad habitable

**Escenas:** `campaigns/01_pachacutec/scenes/world/sectors/s1_cusco.tscn` y `region_world.tscn`.
**Contenido mínimo:**

- Arrabal de Chocos-chacona en el borde oeste de S1: 8–12 casas, plaza menor, callejones, acceso a Carmenca.
- Plaza del Cusco y Coricancha exterior como hitos visibles; el resto de la ciudad se cierra con desnivel y pircas, no con una pared falsa.
- Punto de aparición movido al arrabal (`RegionWorld.SPAWN_POINT`), con vista de la plaza y de Carmenca.

**Criterio:** el jugador aparece en el arrabal y recorre arrabal → plaza → Coricancha sin huecos, sin flotantes y sin caídas; la auditoría sigue en 0 flotantes.

**Implementado (2026-11-20):**

- Arrabal de Chocos-chacona al suroeste de S1: plaza de 13 m de radio, 10 casas, callejón de 4 m hacia el camino de entrada y pirca de borde con abertura al oeste.
- Punto de aparición movido a la plaza del arrabal (1088, 294) y rumbo a la plaza del Cusco.
- Pirca (2026-12-21): las dos pircas de borde siguen el terreno con `TerrainWall` (1,2 m sobre el suelo en todo su recorrido) y la del oeste deja 8 m libres donde cruza el camino principal. Antes eran dos cajas rectas: ver §29.
- Evidencia: `city_check` (10 casas de arrabal, aparición a 0 m del centro, 154 m a la plaza, jugador en el suelo), `cusco_blockout_check` (38 casas, 7 POI), auditoría con **314 mallas y 0 flotantes**, y `measure_cusco` con **234 draw calls, 184,9 MB y 69,3 FPS** de media.
- Santuario (2026-11-20): el recinto estaba al norte de la plaza; en el Cusco real está al sur. Se mueve a 86 m al sur (comprimido), con terraza de piedra de 38 × 12 m, escalinata medida contra la ladera y recinto que sobresale del muro. `CuscoSanctuary` lo construye aparte; POI-18 y el ancla de los NPC se mueven con él. Rótulo: «Santuario del Sol» (PCH-027).

## 3. F3.2 — Tres interiores

- Casa del jugador, casa de Chanan Cury Coca y taller textil.
- Puerta interactiva; interior instanciado al entrar y liberado al salir; luz propia que no depende del sol.
- Presupuesto: ≤ 15 draw calls por interior y ≤ 80 MB de memoria.

**Criterio:** entrar y salir de los tres sin huecos ni teletransportes; el guardado conserva la posición y el estado del interior.

**Implementado (2026-11-20):**

- `InteriorRoom` (core): sala cerrada de 8 × 6 × 3 m con suelo, muros, techo, luz propia y vestido por casa (`home`, `authority`, `workshop`).
- `InteriorDoor` (core, `Interactable`): puerta con marco, panel, colisionador y etiqueta «Entrar»/«Salir» por `tr()`.
- `InteriorController` (core): instancia la sala a la misma XZ de la puerta y 400 m por debajo del terreno; el streaming no cambia de celda y el mundo sigue vivo.
- Puertas colocadas en el arrabal (casa del jugador y casa de Chanan Cury Coca) y en el taller textil.
- Evidencia: `interiors_check` (3 puertas, vestidos `home`, `authority` y `workshop`, vuelta a menos de 2 m) y captura `build/evidencia/interior_home.png`.
- Guardado (3.7): la única forma de guardar es dormir, y antes de guardar se sale de la sala. La sala no tiene estado propio que conservar —su contenido lo fija la puerta—, así que la partida nunca queda apuntando a un interior que ya no existe.
- Lecho (2026-11-20): la cama con patas y colchón era anacrónica. Se sustituye por el lecho andino de **PCH-041**: poyo bajo de piedra de 0,32 m, estera de totora y manta doblada. La puerta de la casa del jugador lleva la leyenda «Tu casa» para no confundirla con la de la curáca, que tiene el mismo mueble sin interacción.
- Etiquetas (2026-11-20): el modo de revisión del blockout ocultaba **todas** las `Label3D` de los sectores, incluidas las de las puertas, así que «Entrar» nunca se veía. Ahora solo gobierna las de POI (`review_label`); las de interacción quedan siempre visibles y `interiors_check` lo comprueba. La leyenda se separa además del panel, donde quedaba embebida.
- Mano de interacción (2026-11-21): el antebrazo del maniquí venía del prototipo a escala 0,52 y centrado; con la antorcha encendida de noche tapaba media pantalla. Ahora la mano entra desde la esquina inferior derecha, a escala 0,42, y el antebrazo sale de cuadro. Evidencia: `mano_puerta.png`, `mano_agua.png` y `mano_despues_dia.png`.

## 4. F3.3 — Ciclo día/noche

`WorldClock` (ya existe) pasa a gobernar el sol, el ambiente, la niebla y la exposición. Franjas legibles: amanecer, mañana, mediodía, tarde, noche. Los interiores usan luz propia.

**Criterio:** a las 07:00, 13:00, 19:00 y 23:00 la luz es distinguible y no hay saltos al cambiar de hora; el perfil Medio mantiene 60 FPS.

**Implementado (2026-11-20):**

- `DayNightCycle` en `core/world`: lee `WorldClock` y mueve el sol (elevación y azimut), su color y energía, y el ambiente, la niebla y la luz de relleno.
- A mediodía conserva los valores del blockout aprobado; amanecer, atardecer y noche son reconstrucción de ambiente (R).
- La energía del sol entra con una rampa suave desde el horizonte: sin ella saltaba de 0 a 0,26 en quince minutos.
- Evidencia: `day_night_check` (96 muestras cada 15 min, sin saltos; noche a 0 de energía y ambiente 0,35) y capturas `day_dawn`, `day_noon`, `day_dusk` y `day_night`.

**Pendiente resuelto (2026-11-21) — antorcha de mano:**

- `PlayerLantern` en `core/player`: antorcha en la mano izquierda que se enciende sola al caer el sol y se apaga de día. Comparte con `DayNightCycle` la fórmula de luz diurna (`daylight_at`), así que no hay dos relojes que se contradigan.
- Luz `OmniLight3D` de 10 m, cálida y **sin sombras**, con un parpadeo leve. El nivel es 0 con sol y sube de forma gradual en el atardecer.
- Cierra el pendiente anotado en la bitácora el 2026-11-20: hasta ahora no se podía jugar de noche.
- Evidencia: `lantern_check` (apagada a mediodía, encendida a las 22:00, encendido gradual de 17:00 a 19:00) y captura `build/evidencia/noche_antorcha.png`.

## 5. F3.4 — Población

- 24 NPC activos en S1, 8 de ellos nombrados con rol y casa. Entre ellos, Chanan Cury Coca.
- Rutinas de mañana, tarde y noche con `NpcDirector`, `ScheduleEntry` y `NpcMover` sobre el navmesh de S1.
- LOD: 24 activos, 12 animados; los lejanos se simulan sin malla.

**Criterio:** 20 min de recorrido sin atascos ni NPC atravesando muros; el estado de los NPC sobrevive al guardado.

**Implementado (2026-11-20):**

- `CityPopulation` en campaña: 24 NPC (8 nombrados) con casa, mañana, tarde y noche sobre 11 anclas del sector; usa `NpcDirector`, `NpcDefinition` y `ScheduleEntry` de Core.
- Nombres en la tabla de localización; Chanan Cury Coca incluida como NPC narrativo.
- El navmesh de S1 sigue siendo de terreno: las anclas se colocaron con holgura de las casas y la prueba simula 20 min comprobando que nadie queda dentro de una huella. Se probó a tallar las casas en el navmesh, pero desconectaba los enlaces entre sectores y rompía el recorrido regional; queda pendiente con otra técnica.
- El destino de cada NPC se calcula sobre el suelo del punto desplazado por el anillo, no sobre la altura del ancla: en pendiente el NPC quedaba enterrado o flotando hasta 0,7 m. `NpcDirector` acepta un muestreador de altura y la carga corrige la Y guardada.
- Evidencia: `city_population_check` (24/8, 0 dentro de casas, 8 nombrados a 0,9 ± 0,10 m del suelo) y `build/evidencia/city_population.png`.

## 6. F3.5 — Misión principal

Tres etapas, sin sistema genérico de misiones: recursos de misión y banderas en `WorldState`.

1. **La mañana del arrabal:** encargos cotidianos, rumores de la retirada y presentación del ayllu.
2. **La partida:** Viracocha abandona la ciudad; el jugador se queda y ayuda a preparar la defensa.
3. **Carmenca:** el asalto y la resistencia hasta la retirada chanca.

**Criterio:** la misión avanza y termina con una consecuencia persistente; se puede guardar y cargar en cualquier etapa sin perder estado.

**Implementado (2026-11-21) — capa de conversación y diario (3.5.a):**

- HUD de Core instanciado en el mundo regional, con retícula, interacción y aliento.
- `DialoguePresenter` (Core): conecta `DialogueRunner` con el HUD, siembra las banderas del mundo, escribe en `WorldState` las que fija el diálogo y bloquea al jugador mientras habla.
- `NpcInteractable` (Core): colisionador en la capa `interactable` sobre los NPC con `dialogue_id`; el rótulo es «Hablar · <nombre>». Solo existen mientras el LOD mantiene al NPC.
- Diario abierto y cerrado con **J**; Esc también lo cierra. Queda pendiente el contenido de la misión (3.5.b).
- Seis grafos de diálogo en `data/dialogues/` (curáca, molendera, tejedora, agricultor, mensajero y la partida) con textos en la tabla de la campaña.
- Evidencia: `dialogue_check` (6 grafos, bandera `m01_encargos`, diario) y captura `build/evidencia/dialogo_curaca.png`.

**Implementado (2026-11-21) — misión (3.5.b):**

- `MissionDefinition` y `MissionStage` en `data/missions/m01_la_ciudad_que_se_queda.tres`: tres etapas con sus banderas, sin motor genérico.
- Etapa 1, «La mañana del arrabal»: la curáca pide agua, lana y maíz; cada encargo se acepta en una conversación y se cumple en un punto del mundo (`FlagInteractable`: pila del arrabal, atado del taller y saco de los depósitos).
- Etapa 2, «La partida»: una columna de vecinos y orejones abandona la ciudad hacia el oeste; la curáca cambia de conversación y el jugador se queda.
- Etapa 3, «Carmenca»: se arma con la fase de guerra y la cierra la batalla (3.9) con la bandera `m01_victoria`.
- Diario reconstruido desde la etapa guardada; guardado y carga a mitad de misión probados.
- Evidencia: `mission_check` (etapas 1→2→3, tres puntos, partida, fase `guerra`, guardado y carga, diario de 3 entradas) y capturas `mision_partida.png` y `mision_diario.png`.

## 7. F3.6 — Secundarias y descubrimiento

- **Social:** mediar entre dos familias por el turno del agua o del horno; la decisión deja reputación.
- **Económica:** preparar chicha o tejer una manta para quien va a la defensa; el objeto se usa en la batalla.
- **Descubrimiento sin marcador:** el mirador sobre Carmenca, desde donde se ven las tiendas chancas.

**Criterio:** ninguna es un recado vacío; la consecuencia se lee en el mundo o en el diario; el descubrimiento se registra sin marcador.

**Implementado (2026-11-21) — social y económica:**

- `SideActivities` (campaña): escucha las banderas de `WorldState`, cambia la conversación de la molendera, el agricultor y la tejedora, y escribe el diario. Al cargar se reconstruye desde las banderas; no serializa nada aparte.
- **El turno del agua:** al entregar el agua, la molendera plantea el reparto entre la molienda y la chacra. Tres desenlaces (molienda, chacra, turnos) dejan su bandera, su contador de reputación (`rep_molendera`, `rep_chacra`) y una **memoria propia** en el diario con clasificación. La molendera y el agricultor cambian de conversación después.
- **La manta:** al entregar la lana, la tejedora pide una manta para quien salga a la defensa. El telar del taller —los tres postes que ya dibujaba el blockout— la teje; la manta queda colgada y visible. En 3.9 reducirá el daño recibido.
- Evidencia: `side_activities_check` (dos cadenas, negativo del telar sin encargo, diario y guardado/carga) y capturas `secundaria_telar.png` y `secundaria_diario.png`.
- **Descubrimiento sin marcador:** el **mirador de Carmenca**, en S2, marcado por un montón de piedras (apacheta) y con el campamento chanca a la vista. El POI-31 se descubre por proximidad, sin etiqueta ni marcador, y al descubrirlo el diario recibe su memoria y el HUD avisa una sola vez.
- Evidencia de 3.6.b: `mirador_check` (descubrimiento por radio, negativo antes de llegar, campamento de 12 tiendas y carga sin duplicar la memoria) y captura `mirador_carmenca.png`.
- El campamento son tiendas de bloqueo: en 3.9 se poblará para la batalla. La apacheta entra en la lista de elementos apilados a propósito de la auditoría de flotantes.

## 8. F3.7 — Descanso y guardado

Dormir en la casa del jugador avanza a la mañana siguiente. Guardar desde la cama; cargar restaura hora, NPC, misión, inventario y obras.

**Criterio:** ciclo guardar → salir → cargar conserva los cinco estados y la hora avanzada.

**Implementado (2026-11-20):**

- `RestCycle` (Core): la hora de despertar es la misma con la que empieza la partida, **8:00**; dormir después de esa hora salta al día siguiente.
- `SleepSpotInteractable` (Core): el lecho solo responde dentro de una sesión de campaña y pide el descanso por grupo (`campaign_session`). Solo la casa del jugador tiene lecho utilizable.
- `CampaignSession` (campaña): al dormir sale del interior de bolsillo, avanza el reloj, despierta a los NPC en su ancla de mañana y guarda la ranura `auto`. El payload lleva posición, orientación, `CampaignState` (misión e inventario) e instantánea de los 8 NPC con nombre; las obras van en `WorldState.changes`.
- `SleepOverlay` (Core): fundido negro con «Has dormido hasta la mañana · Día N · 08:00 · Partida guardada».
- `SaveManager`: carga pendiente (`request_load` / `consume_pending_load`) y ranura `AUTO_SLOT`.
- `TitleScreen`: botón **Continuar**, activo solo si existe la ranura; «Comenzar» cancela la carga y reinicia mundo, reloj y banderas.
- `CampaignInfo.id`: identificador estable de campaña que da nombre a su carpeta de guardado.
- Límite conocido: misión e inventario todavía no existen como sistemas (llegan con 3.5 y 3.6); su canal de guardado (`player.campaign`) está implementado y probado con datos de esa forma. Las obras se probaron con `WorldState.set_change`, que es la API de 3.8.
- Evidencia: `city_save_round_trip` (día 4 a las 8:00, 8 NPC restaurados, posición a 0,1 m) y capturas `rest_bed`, `rest_sleep`, `rest_morning` y `title_continue`.

## 9. F3.8 — Preparación de la defensa

Fosos con piedra tapados con ramas y púas de palma (PCH-039). De tres a cinco puntos construibles en los accesos del arrabal. Cada obra es una modificación persistente del mundo y la batalla la lee.

**Criterio:** construir, guardar y cargar conserva las obras; en la batalla, una obra reduce o daña la oleada correspondiente.

**Implementado (2026-11-21):**

- `DefenseWorks` (campaña): **cuatro puntos** en el anillo oeste y sur del arrabal. Antes de construir se ve el foso abierto (tierra removida con borde de piedra); al construirlo, se cubre con ramas y nueve púas de palma.
- `ChangeInteractable` (Core): hermano de `FlagInteractable` para las obras; escribe en `WorldState.changes` y deja de responder una vez hecho.
- Solo se puede construir después de decidir quedarse (`m01_queda`): el punto existe, pero no responde antes.
- Persistencia: la obra vive en `WorldState.changes`, que ya viaja en el guardado; al cargar se reconstruye la geometría cubierta.
- La geometría usa el rango de altura de las esquinas: la tapa va arriba y el borde baja hasta el suelo, así no flota en la ladera.
- Evidencia: `defense_works_check` (4 obras, negativo antes de quedarse, construcción, guardado/carga y recuento) y capturas `defensa_fosos.png`, `defensa_foso_abierto.png` y `defensa_foso_cubierto.png`.
- **Falta** la lectura por la batalla: 3.9 hará que cada obra desgaste la oleada de su acceso.

## 10. F3.9 — Carmenca

- Cerro al oeste con la bajada chanca y los accesos documentados.
- Tres oleadas con encuentros authored; aliados de Cusi Yupanqui; estandarte como objetivo final.
- Armas: honda (a distancia) y porra (cuerpo a cuerpo). Sin hacha de guerra salvo como útil de trabajo.
- Sin ejército simulado: máximo 25 enemigos activos y 10 aliados.

**Criterio:** la defensa se puede completar sin bloqueos; perder reinicia la oleada, no la partida; el presupuesto se mantiene.

**Implementado (2026-11-21) — combate del jugador (3.9.a):**

- `PlayerCombat` (Core): envuelve `CharacterState`, `Combatant` y `CombatLoadout` y añade lo que falta: entrada del jugador, rayo hacia el enemigo, arma en pantalla, aviso de munición y daño con parry o bloqueo. Desarmado no hay arma ni golpes; la batalla lo arma.
- Armas: honda (a distancia, 12 piedras), porra (cuerpo a cuerpo) y escudo (bloqueo y parry). Cambio con 1, 2 y 3; ataque con el botón de ataque y carga por pulsación.
- `ChancaWarrior` (campaña): cápsula de bloqueo con `EnemyCombatant`, se acerca, ataca con porra y cae. Sin ejército simulado.
- El HUD recibe salud, estallido de daño y munición sin conocer la campaña.
- Evidencia: `combat_check` (desarme, golpe que quita salud, golpe recibido, escudo que absorbe 6 de 20 y honda que gasta piedra) y captura `combate_chanca.png`.
- **Falta** para cerrar 3.9: las tres oleadas, los aliados, el estandarte, la derrota que reinicia la oleada y el cierre de la misión (3.9.b).

**Implementado (2026-11-21) — la batalla (3.9.b):**

- `CarmencaBattle`: se dispara al **entrar en el campamento** (30 m del estandarte) con la etapa 3. El centro es el de las tiendas de `CarmencaOverlook`, no un punto intermedio: el mirador queda a 42 m y se puede descubrir sin que empiece la batalla. Tres oleadas de 4, 6 y 8 chancas; **cada obra construida resta un enemigo por oleada**, hasta dos. Nunca hay más de 8 enemigos ni más de 6 aliados.
- **Aliados:** seis vecinos (`AlliedWarrior`) que buscan al chanca más cercano, se le acercan y golpean; si no queda ninguno, vuelven junto al jugador.
- **Estandarte:** en el centro del campamento; al caer la tercera oleada se activa y llegar a él fija `m01_victoria` y cierra la misión.
- **Derrota:** caer reinicia la oleada actual (no la partida): se limpian los chancas, se revive al jugador, se le devuelve al borde este del campamento (20 m, fuera del anillo de aparición) junto con los aliados y la oleada vuelve a empezar. Ningún chanca aparece a menos de 6 m del jugador.
- **Manta:** con `s01_manta` el daño recibido baja al 85 %.
- **Director:** máximo dos chancas atacan a la vez; se separan para no solaparse. El chanca colisiona con el jugador y se detiene a 1,15 m, así no se mete en la cámara.
- La batalla **no se serializa**: guardar durante el combate devuelve a la etapa 3 antes de empezar.
- Evidencia: `carmenca_check` (radio de activación por fuera y por dentro, porra inicial y aviso de teclas, tres oleadas, obras que restan, aliados, derrota con reaparición y aliados, estandarte, victoria y diario) y captura `batalla_carmenca.png`.

## 11. F3.10 — Cierre de la slice

- Pasada humana de 30–45 min con contenido no principal.
- Medición por sector y perfil (Medio y Bajo).
- Acta del responsable con decisión: continuar, recortar o replantear.

**Preparado (2026-11-21):**

- **Protocolo humano:** [prueba_vertical_slice.md](../../campaigns/01_pachacutec/documentation/prueba_vertical_slice.md), ocho bloques cronometrados de la mañana del arrabal al estandarte, con registro de incidencias. Desde la v1.5 (2026-12-07) abre con una hoja rápida de una página: qué mirar en cada bloque, lo que solo cubre la pasada humana y la deuda que no se anota como fallo. La pasada del responsable se hizo el 2026-12-21, sin incidencias.
- **Medición F3:** S1 y la batalla de Carmenca, perfil Medio y Bajo, tres pasadas por caso, 1920 × 1080 y vsync libre. Nueva escena `tests/scenes/measure_battle.tscn`, que fuerza la oleada de ocho chancas con los seis aliados y muestrea 300 fotogramas.
  - S1: **66,4 FPS** de mediana en Medio y **61,0** en Bajo; 253 draw calls y 185 MB.
  - Batalla: **66,7 FPS** de mediana en Medio y **61,1** en Bajo; 248 draw calls, 673.578 primitivas y 190 MB; peor fotograma de 24,0 ms.
  - Todo dentro del presupuesto (§13). Detalle y observaciones en el [acta](F3-acta-de-cierre.md) §2.
- **Acta:** [F3-acta-de-cierre.md](F3-acta-de-cierre.md). Versión 1.0, firmada el 2026-12-21 con la decisión «continuar».

**Actualizado (2026-11-24):**

- Protocolo v1.2: 15 regresiones (incluye ratón, diálogo, derrota y NPC en el suelo).
- Acta 0.11: recuento real de **140 pruebas en 62 archivos** y correcciones del lote #56–#60 (§19). La medición de §2 no se repitió tras el traslado del campamento; no añade geometría.
- Sigue faltando la pasada humana y la firma.
- **Fallo corregido en el cierre:** al morir un chanca, su nodo se liberaba a los 1,4 s y la batalla seguía guardando la referencia en su lista; al recorrerla, GDScript lanzaba «Trying to assign invalid previously freed instance» cada fotograma. Ahora el chanca se quita de la lista al salir del árbol (`_forget_enemy`) y `carmenca_check` lo comprueba esperando a que uno caiga y se libere.

## 12. Orden de trabajo y dependencias

| Orden | Tarea | Depende de |
|---|---|---|
| 1 | 3.1 Ciudad habitable | F2 |
| 2 | 3.2 Interiores | 3.1 |
| 3 | 3.3 Día/noche | 3.1 |
| 4 | 3.7 Descanso y guardado | 3.2, 3.3 |
| 5 | 3.4 Población | 3.1, 3.3 |
| 6 | 3.5 Misión principal | 3.4, 3.7 |
| 7 | 3.6 Secundarias | 3.5 |
| 8 | 3.8 Preparación de la defensa | 3.5 |
| 9 | 3.9 Carmenca | 3.8 |
| 10 | 3.10 Cierre | todas |

## 13. Presupuesto

| Métrica | Límite | Dónde se mide |
|---|---|---|
| Draw calls por sector | ≤ 350 | `scene_audit.gd` y `measure_cusco.tscn` |
| Memoria de vídeo | ≤ 250 MB | `measure_cusco.tscn` |
| FPS | ≥ 30 Bajo / ≥ 60 Medio, 1080p, UHD 770 | `measure_cusco.tscn` y `measure_battle.tscn` |
| Hitch | < 50 ms | `sector_streaming_check.gd` y `measure_battle.tscn` |
| Carga de sector | < 150 ms | `sector_streaming_check.gd` |
| Interiores | ≤ 15 draw calls cada uno | `scene_audit.gd` |

## 14. Orden de recorte

Si no cabe, se recorta en este orden:

1. **F3.6** (secundarias y descubrimiento): se posponen a F4.
2. **Población**: de 24 NPC a 16, manteniendo los 8 nombrados.
3. **Interiores**: de tres a uno (la casa del jugador).
4. **Carmenca**: de tres oleadas a una, con el estandarte como objetivo.

**No se recorta nunca:** guardado/carga, misión principal y presupuesto medido.

## 15. Riesgos

| Riesgo | Impacto | Mitigación |
|---|---|---|
| La IA de oleadas se atasca o se desborda | Alto | Encuentros authored, máximo 25 enemigos, perder reinicia la oleada |
| Los interiores se comen el presupuesto | Medio | Instanciar al entrar, luz propia barata, medir con `scene_audit` |
| 24 NPC en callejones estrechos | Alto | Navmesh revisado por sector, rutas cortas y LOD |
| El día/noche rompe la lectura del blockout | Bajo | Franjas fijas para revisión y captura |
| S1 crece de blockout a hub jugable | Alto | Recorte declarado y entrega por tareas |

## 16. Criterio de cierre

- [x] Sector S1 jugable: arrabal, plaza y Coricancha sin huecos ni flotantes.
- [x] Tres interiores transitables.
- [x] Ciclo día/noche con descanso funcional.
- [x] 20–30 NPC, 8 nombrados, con rutinas de mañana, tarde y noche.
- [x] Misión principal de tres etapas con consecuencia persistente.
- [x] Dos actividades secundarias con sentido social o económico.
- [x] Un descubrimiento sin marcador.
- [x] Preparación de la defensa persistente y leída por la batalla.
- [x] Carmenca completable sin bloqueos.
- [x] Guardado/carga conserva misión, NPC, inventario, hora y obras.
- [x] ≥ 30 FPS en Bajo y ≥ 60 FPS en Medio; ≤ 350 draw calls; ≤ 250 MB; hitch < 50 ms; carga de sector < 150 ms.
- [x] Cero errores y advertencias de GDScript procedentes de `res://`.
- [x] Suite y recorrido de la slice en verde.
- [x] 30–45 min de juego real en una pasada humana, con contenido no principal.
- [x] 100 % del contenido usado clasificado y con fuente.
- [x] Acta de revisión con decisión: continuar, recortar o replantear.

Cerrado el 2026-12-21 con la firma del responsable ([acta](F3-acta-de-cierre.md) §6).

## 17. Deuda de arte declarada

La slice se aprueba en **blockout**: los sistemas, el contenido y el flujo están probados, pero casi todo lo que se ve es geometría de bloqueo. Esta lista evita que la deuda se confunda con un fallo y sirve de entrada a F4.

| Área | Estado en F3 | Qué falta |
|---|---|---|
| Arquitectura | Casas, muros, plaza y Coricancha con `BlockoutKit`: cajas, pircas y tejados planos; sin texturas | Modelos y materiales finales por tipología; vanos, dinteles, cubiertas y desgaste |
| Personajes | Jugador maniquí; NPC como cápsulas vestidas con cabeza cónica | Mallas, ropa, peinados y variantes; sin animaciones de trabajo, conversación o combate propias |
| Interiores | Tres salas de 8 × 6 × 3 m con vestido de bloqueo y luz propia | Mobiliario, textiles y objetos domésticos finales; vestidos por casa |
| Campamento chanca | Doce tiendas de bloqueo, empalizada y estandarte de cajas | Tiendas, pertrechos, estandarte y atrezo de campamento |
| Obras de defensa | Foso con borde de piedra, tapa de ramas y nueve púas de caja | Foso, ramas, piedra y púas finales; variantes por acceso |
| Mirador | Terraza de piedra con parapeto y apacheta de cantos | Piedra, parapeto y apacheta finales; vegetación de altura |
| Naturaleza | Terreno con paleta plana; sin texturas ni vegetación de detalle | Terreno texturizado, pastos, arbustos y rocas; LOD de vegetación |
| Cielo y luz | `DayNightCycle` mueve sol, ambiente y niebla; sin cielo ni nubes finales | Cielo, nubes, bruma y exposición finales por franja |
| Audio | Música y ambientes sustitutos declarados en [docs/07](../07_convenciones_historicas.md) §4; pasos de botas filtrados | Registros propios del altiplano, pasos de ojota, voces y mezcla |
| Interfaz | HUD de Core funcional con tipografía y paneles de trabajo | Arte de HUD, iconos, retícula y diario; revisión de accesibilidad |
| Personajes secundarios | Sin retratos ni voces; nombre y rol por tabla de localización | Retratos o modelos de apoyo, si el responsable los aprueba |

No es deuda de arte la **batalla sin serializar** ni el **navmesh de terreno**: son límites de diseño declarados, no falta de producción.

## 18. Correcciones de la revisión (2026-11-21)

Una revisión de la partida real detectó fallos que la suite no cubría. Se corrigieron en una rama propia (`fix/f3-correcciones-revision`) y cada uno tiene prueba o comprobación dirigida.

| Área | Corrección | Evidencia |
|---|---|---|
| Exportación | Diálogos y POI se listan con `ResourceLoader.list_directory`, que resuelve `.tres.remap`; antes el build cargaba 0 de 11 y 0 de 31 | `test_resource_catalog`; `.pck` exportado y montado: 11/31 recursos lógicos |
| Etapa 1 | El reparto del agua ya no cambia al agricultor a la conversación de eco si aún no dio `m01_maiz_pedido`; el cambio llega cuando lo da | `side_activities_check` |
| Etapa 2 | `MissionController` reaplica la conversación de la curáca cuando la población termina de construirse | `mission_stage2_check` |
| Carmenca | La batalla no se reinicia con `m01_victoria`; el diario cierra la etapa al cargar | `carmenca_check` |
| NPC | El actor vive en el centro del cuerpo (`BODY_OFFSET`), la conversación alcanza la cabeza; un NPC que estuvo dormido retoma su ruta al reaparecer | `city_population_check`, `npc_lod_check` |
| Manta | Al cargar con la lana entregada se vuelve a ofrecer la manta aunque no se hubiera aceptado | `side_manta_load_check` |
| Descubrimientos | El servicio se resincroniza con `WorldState` después de cargar | `mirador_check` |
| HUD | El aviso «Hablar» se limpia al perder el foco; la munición solo se ve con la honda en la mano; el arma no reaparece al cerrar el diario si estaba desarmado | `test_hud_interaction`, `test_combat_input`, `test_player_camera_dialogue` |
| Combate | La batalla empieza con la porra y avisa de las teclas; el clic del escudo suelta el bloqueo; el aturdimiento no adelanta la espera | `carmenca_check`, `test_combat_input`, `test_combat` |
| Derrota | Al caer se vuelve al campamento (8 m del estandarte), no a la casa a 320 m | `carmenca_check` |
| Pausa y salto | Esc abre un menú con continuar, volver al título y salir; la acción `jump` despega en el suelo | `test_pause_menu`, `test_jump`, `region_player_check` |
| Ayuda de desarrollo | La etiqueta fija solo queda en la vista de revisión; en partida se muestra el aviso temporal de controles | `region_review_check`, `region_player_check` |
| Guardado | Se aparta la ranura anterior como `.bak` antes de renombrar el temporal y `load_slot` la recupera; las pruebas guardan en `user://test-saves` | `test_save_round_trip`, `city_save_round_trip` |

**Validación ejecutada:** suite completa en verde, recorridos de integración afectados en verde, `gdlint` y `gdformat --check` en los archivos nuevos, importación de las tablas de traducción, exportación Linux/Windows y arranque headless del build de Linux. **No verificado:** la pasada humana de 3.10, la ejecución del `.exe` de Windows y el arranque interactivo del binario exportado.

## 19. Correcciones de la revisión jugada (2026-11-24)

Una segunda pasada sobre la partida real encontró fallos que las pruebas no cubrían porque medían el caso feliz, no el umbral ni el estado de entrada. Se corrigieron en cinco ramas por área, con una prueba o comprobación dirigida por fallo. Las afirmaciones de §18 sobre la porra, el aviso de teclas y el respawn de 8 m no estaban cubiertas por `carmenca_check`; quedan sustituidas por las de esta sección.

| Área | Corrección | Evidencia |
|---|---|---|
| Carmenca | El estandarte y el radio de activación cuelgan del campamento de las tiendas; el radio baja a 30 m, así que el mirador (42 m) se descubre antes de la batalla. La derrota devuelve al borde este (20 m), mirando al campamento y con los aliados; ningún chanca nace a menos de 6 m del jugador | `carmenca_check` |
| Entrada y pausa | «Volver al título» y la pantalla de título dejan el puntero visible; el diálogo no avanza ni elige con el árbol en pausa; un clic fuera del diario no recaptura el ratón; el foco de interacción detecta instancias liberadas y retira el aviso | `test_dialogue_panel`, `test_mouse_capture_requires_focus`, `test_interaction_focus`; el puntero al volver al título, en la pasada humana |
| Combate | La suelta de ataque y escudo se atiende siempre; si llega con los controles bloqueados o en pausa, cancela la carga sin golpear. La carga también se cancela si la suelta se perdió | `test_combat_input` |
| NPC | El destino se calcula sobre el suelo del punto desplazado por el anillo, no sobre la altura del ancla; la carga corrige la Y guardada. Los 8 NPC nombrados quedan a 0,9 ± 0,10 m del suelo | `city_population_check`, `test_npc_ground_goal` |
| Guardado y robustez | `load_slot` reintenta con `.bak` si el principal está corrupto o el esquema no vale; el atuendo tolera una pieza nula | `test_save_round_trip`, `test_character_outfit` |
| Pruebas | `carmenca_check`, `mission_stage2_check` y `defense_works_check` imprimen cada paso con etiqueta y nombran los fallidos. El catálogo exige 11 diálogos y 31 POI por las entradas reales. La etapa 2 fija `m01_queda` recorriendo el grafo de la curáca | Los tres recorridos en verde (`CARMENCA_OK pasos=55`, `STAGE2_OK pasos=18`, `DEFENSE_OK pasos=27`) y `test_resource_catalog` |
| Documentación | El protocolo corrige quién reparte los encargos (la curáca encarga; la molendera, la tejedora y el agricultor aceptan) y deja de presentar `test_resource_catalog` como cobertura del build exportado | [Protocolo](../../campaigns/01_pachacutec/documentation/prueba_vertical_slice.md) §3 y §3.1 |

**Validación ejecutada:** suite completa en verde; `carmenca_check`, `mission_stage2_check`, `defense_works_check`, `city_population_check`, `city_save_round_trip`, `npc_lod_check`, `dialogue_check` e `interiors_check` en verde; `tools/check_test_inventory.py` y `tools/check_gdscript_limits.py` en verde; `gdlint` y `gdformat --check` limpios en los archivos nuevos y reescritos; CI de los cinco PRs en verde (pruebas, lint, inventario y exportación Linux/Windows). **No verificado:** la pasada humana de 3.10 y el modo de ratón en headless (se comprueba en la pasada).

## 20. Correcciones de la segunda revisión jugada (2026-11-24)

La segunda revisión confirmó nueve fallos: dos de entrada, dos del campamento y cinco de cobertura de las pruebas. Se corrigieron en una rama con tres commits por área; cada uno tiene prueba dirigida.

| Área | Corrección | Evidencia |
|---|---|---|
| Ratón | Al liberar los controles se reintenta la captura; cubre el diálogo pausado o con alt-tab y el diario, que tampoco recapturaba | `test_player_mouse_unlock`; el modo real se comprueba en la pasada humana |
| Escudo | El botón derecho guarda su estado y baja en `_process` si la suelta se perdió en pausa o al cambiar de ventana | `test_combat_input` |
| Aliados | Esperan detrás del jugador y ceden en diagonal si los tiene encima; ya no se plantan de frente en la entrada del campamento | `test_allied_follow`, `carmenca_check` |
| Tiendas | Cada tienda lleva la colisión convexa de su cono; el jugador no la atraviesa | `mirador_check` (doce tiendas con `Collision`) |
| Aparición | El anillo se extrae a `CarmencaSpawn.offset` y `carmenca_check` coloca al jugador sobre un hueco de la oleada 2; el paso falla si se desactiva el reflejo | `test_carmenca_spawn`, `carmenca_check` (`pasos=56`) |
| Robustez | `carmenca_check` y `defense_works_check` comprueban el mundo y el foso antes de usarlos y salen con `quit(1)` informando del paso | Los dos recorridos en verde con las guardas |
| Aislamiento | `run_tests.gd` limpia `WorldState` antes de cada archivo; el catálogo ya no contagia descubrimientos | `run_tests` completo en verde |
| Altura al caminar | `NpcMover` aplica el muestreador de suelo en cada tramo | `test_npc_walk_height`, `city_population_check`, `grey_sector_check` |

**Validación ejecutada:** 153 métodos `test_` en verde; `carmenca_check` (`CARMENCA_OK pasos=56`), `defense_works_check` (`DEFENSE_OK pasos=27`), `mirador_check`, `city_population_check`, `grey_sector_check`, `npc_lod_check` y `dialogue_check` en verde; `tools/check_test_inventory.py` y `tools/check_gdscript_limits.py` en verde; `gdlint` limpio en los archivos nuevos y `gdformat --check` limpio en los nuevos y en los tocados que ya estaban formateados (`player_fps.gd` queda sin reformatear por ser heredado). Se comprobó por mutación que el paso de aparición falla al desactivar el reflejo. **No verificado:** el modo de ratón real (headless lee siempre `VISIBLE`), la pasada humana y el presupuesto del sector con las doce colisiones nuevas.

## 21. Correcciones de la revisión de la batalla (2026-11-25)

La revisión de la entrega anterior encontró que la batalla ya no se cerraba: con el jugador quieto, la oleada 1 tardaba 91 s y la 3 no terminaba en 7 min. La causa era doble: el hueco 1 de la oleada 1 nacía dentro de la tienda 4 y los chancas y aliados iban en línea recta contra las tiendas, que ahora tienen colisión. La bitácora del PR anterior declaraba la limitación del navmesh, pero no medía su efecto en la batalla.

| Área | Corrección | Evidencia |
|---|---|---|
| Campamento | `CampLayout` es la única fuente de las doce tiendas: la usan el mirador, la batalla y la aparición | `test_camp_avoidance`, `mirador_check` (12 tiendas) |
| Aparición | `CarmencaSpawn` busca un hueco libre de tiendas con radios y ángulos crecientes, conserva el reflejo por distancia al jugador y los aliados usan el mismo despeje | `test_carmenca_spawn`, `test_camp_avoidance` |
| Movimiento | `CampAvoidance.steer` añade una componente tangencial al rodear una tienda y desempata el caso radial; lo aplican chancas y aliados | `test_camp_avoidance` (simulación de cada hueco), `carmenca_flow_check` |
| Aliados | Seis huecos distintos (tres columnas por dos filas) y órbita del espacio personal en vez del ciclo de ceder y volver al punto | `test_allied_follow`, `carmenca_flow_check` |
| Pruebas | `carmenca_check` comprueba el mundo antes de añadir; `carmenca_flow_check` deja al jugador quieto, juega las tres oleadas (2, 4 y 6) y exige cerrarlas en ≤ 90 s | `CARMENCA_FLOW_OK pasos=14` (tres oleadas en 46,3 s; aliados separados en 7,5 s) y CI |

**Validación ejecutada:** 165 métodos `test_` en verde; `carmenca_check` (`CARMENCA_OK pasos=58`), `carmenca_flow_check` (`CARMENCA_FLOW_OK pasos=14`, tres oleadas en 46,3 s y aliados separados en 7,5 s), `mirador_check` (`tiendas=12`); `tools/check_test_inventory.py` (67 archivos, 32 recorridos) y `tools/check_gdscript_limits.py` en verde; `gdlint` y `gdformat --check` limpios en los archivos nuevos y tocados. **No verificado:** la pasada humana y la comparación de 60 s del revisor con su bot. La medición de rendimiento se repitió después del merge y queda en §22.

## 22. Verificación en main (2026-11-25)

Tras el merge del PR #63 se repitieron las comprobaciones que la entrega dejaba abiertas.

| Comprobación | Resultado |
|---|---|
| Flujo completo | `CARMENCA_FLOW_OK pasos=14`: tres oleadas (2/4/6) en **46,3 s** con el jugador quieto; aliados separados en **7,5 s** |
| `measure_battle` Medio | 70,8 · 71,9 · 70,5 FPS (mediana **70,8**); p1 54,8–66,0; 261 draw calls; 698.066 primitivas; 183,4 MB; peor fotograma 22,6 ms |
| `measure_battle` Bajo | 65,3 · 68,6 · 68,6 FPS (mediana **68,6**); p1 43,0–53,0; 265 draw calls; 698.574 primitivas; 181,2 MB; peor fotograma 26,6 ms |
| Captura | `build/evidencia/batalla_carmenca_oleada3.png`, con el HUD «Chancas 3 · oleada 3 de 3» y los chancas entre las tiendas |

Todo queda bajo el presupuesto de [docs/08](../08_entorno_y_rendimiento.md) §4.2. La mediana de p1 Bajo es 53,0 (77,3 % de su media); una primera pasada quedó en 43,0 (65,8 %) con carga 1,82 y se anota como atípica. Sigue pendiente la pasada humana y la comparación con el bot del revisor.

## 23. Correcciones de la revisión de aliados y chancas (2026-11-25)

La revisión posterior al merge del PR #63 encontró seis frentes que el flujo no cubría: la formación contra las tiendas, la salida de una tienda, el apilamiento en combate, los chancas que esperaban quietos a 24 m, el protocolo que pedía observarlos después de una victoria que los retira y el respaldo de aparición que no miraba las tiendas. La séptima fila de la tabla, Rendimiento, es una medición, no un fallo.

| Área | Corrección | Evidencia |
|---|---|---|
| Formación | `AlliedFormation` resuelve los seis puestos en orden y de forma determinista: si una tienda ocupa un hueco, gira alrededor del jugador, conserva el radio y exige separación entre puestos. No se usa `clear_near` por aliado porque los dos huecos de la fila central acababan en el mismo punto (0,00 m) y dos parejas a 0,65 m. | `test_allied_follow`, `carmenca_flow_check` |
| Seguimiento | El aliado que queda dentro de una tienda sale hacia su puesto; la órbita del espacio personal ya no lo empuja hacia la tienda, y si la salida radial está ocupada primero rodea. | `test_allied_follow` (salida de tienda y borde sin oscilación) |
| Combate | `AlliedFormation.separate_velocity` cancela el acercamiento, empuja en radial y rodea al compañero en tangencial. Se aplica antes y después de la evitación de tiendas. | `carmenca_flow_check` (hueco mínimo **0,98–1,05 m** en las tres oleadas) |
| Chancas | `ChancaWarrior.ALERT_RADIUS = 60` cubre el peor caso: 24 m del anillo más 30 m del radio de activación, con margen. La oleada asalta el campamento y no espera. Decisión de diseño: es un asalto, no una emboscada. | `carmenca_flow_check` (ningún chanca en `IDLE` 1,5 s después de empezar cada oleada) |
| Aparición | El respaldo de `CarmencaSpawn._search` se aleja más que la huella más lejana de las tiendas y refleja la dirección si queda demasiado cerca del jugador. | `test_carmenca_spawn` (tienda sintética de 30 m que fuerza el respaldo) |
| Protocolo | «Aliados separados» pasa a la etapa del estandarte, antes de tocarlo; al ganar, `_victory()` retira a los aliados. | [Protocolo](../../campaigns/01_pachacutec/documentation/prueba_vertical_slice.md) §3.1, v1.4 |
| Rendimiento | Medición repetida con la separación nueva: los aliados son seis cuerpos más de lógica, no geometría. | `measure_battle`: Medio **71,7** FPS (71,2–72,5), Bajo **67,8** (65,9–68,1), 259–261 draw calls, 183,4/181,2 MB, peor fotograma 25,0 ms |

**Validación ejecutada:** 175 métodos `test_` en verde; `carmenca_flow_check` (`CARMENCA_FLOW_OK pasos=18`, tres oleadas 2/4/6 en **33,5–35,5 s**, hueco mínimo **0,98–1,05 m**, aliados quietos, separados y fuera de las tiendas tras 10 s), `carmenca_check` (`CARMENCA_OK pasos=58`) y `mirador_check` (`tiendas=12`); `tools/check_test_inventory.py` (67 archivos, 32 recorridos), `tools/check_gdscript_limits.py`, `gdlint` y `gdformat --check` en verde; `tools/check_output.py` limpio; exportación Linux y arranque headless del build. **No verificado:** la pasada humana de 3.10 y la comparación con el bot del revisor.

## 24. Segunda revisión de aliados y alerta chanca (2026-12-04)

**Nota (2026-12-05):** esta revisión no cerró el temblor. Con los aliados agrupados tras un combate seguía apareciendo; la causa completa y el arreglo están en §25.

La revisión posterior al PR #65 confirmó que el temblor seguía con el jugador quieto entre oleadas o junto al estandarte. Una simulación que replica el orden de `allied_warrior.gd` reprodujo el fallo: con el radio de combate (1,3 m) actuando sobre la formación de espera (1,2 m entre filas), un aliado recorría **4,13 m en 5 s** con **0,04 m** de desplazamiento neto y **271 cambios de sentido** en 300 fotogramas. Al desactivar la separación, el recorrido era **0,00 m**. `carmenca_flow_check` no lo veía porque muestreaba a 0,1 s contra una sola posición inicial y no medía recorrido ni reversos. La prueba tampoco cubría ya CAMP+8, la posición original del fallo, y `test_allied_follow` nunca aplicaba `separate_velocity` al seguir.

| Área | Corrección | Evidencia |
|---|---|---|
| Seguimiento | `AlliedFormation.separate_velocity` separa por modo: **1,3/1,1 en combate** y **1,05/0,95 al seguir**. El radio de seguimiento queda por debajo de la distancia entre filas (1,2 m) y por encima del contacto de dos cuerpos (0,76 m). | `test_allied_follow` (ocho orientaciones a CAMP+8: recorrido ≤ 0,30 m, reversos ≤ 6), `carmenca_flow_check` (**0,00 m** y **0 reversos**) |
| Separación | Al seguir, la separación se omite cerca de una tienda: la evitación de la huella manda y no empuja al aliado contra el borde. En combate, si dos aliados avanzan en la misma línea, se frena el avance mientras están demasiado cerca para que el empuje radial no se pierda al limitar la velocidad. | `test_allied_follow`, `carmenca_flow_check` |
| Combate | Cada aliado flanquea al chanca según su hueco (`_slot % 3`). Sin esto, dos aliados con la misma línea de avance se acercaban en paralelo; el hueco mínimo bajaba a **0,36 m**. | `carmenca_flow_check` (hueco mínimo **1,11 m**, **0,00 s** por debajo de 0,9 m) |
| Aparición | `CarmencaBattle._spawn_allies` usa `AlliedFormation.follow_spots`: los seis nacen separados y fuera de las tiendas. Antes usaba `CarmencaSpawn.clear_near` por aliado y podía devolver el mismo punto. | `test_allied_follow`, `carmenca_flow_check` |
| Tiendas | Los cuerpos de colisión de `CarmencaOverlook` entran en el grupo `camp_tent`; `AlliedWarrior` les añade una excepción. La evitación sigue siendo la que los mantiene fuera, pero si un empuje los mete dentro ya pueden salir: `move_and_slide` los dejaba clavados en el cono. | `carmenca_flow_check` (aliados fuera de las tiendas en CAMP+8 y tienda 7) |
| Chancas | `ChancaWarrior.alert_radius_for(spawn, player)` devuelve `max(60, distancia_en_aparición + 12)`. Una oleada que nace alrededor del campamento avanza aunque el jugador esté a 50 m; si se aleja más allá del margen, deja de perseguirlo. | `test_carmenca_spawn` (0, 30, 50, 80 y 120 m), `carmenca_alert_check` (4 chancas, 0 en `IDLE`, 4 avanzan) |
| Pruebas | `carmenca_flow_check` mide por fotograma de física (recorrido, neto, reversos, hueco y tiendas) y añade la quietud en CAMP+8; el combate se mide solo mientras hay enemigos vivos y se tolera un cruce breve por debajo de 0,9 m, con suelo de contacto en 0,76 m. `test_carmenca_spawn` sustituye la comparación de constantes por la geometría real de aparición. | `CARMENCA_FLOW_OK pasos=22`, `CARMENCA_ALERT_OK pasos=9` |
| Recuento | La revisión del 2026-11-25 hablaba de cinco fallos y la tabla de §23 enumeraba seis frentes. Se unifica en **seis**; la fila de rendimiento es una medición. | §23 corregido, [bitácora](../bitacora.md) |

**Validación ejecutada:** **178 métodos `test_` en 67 archivos, 0 fallos**; `carmenca_flow_check` (`CARMENCA_FLOW_OK pasos=22`: tres oleadas 2/4/6 en **40,2 s**, hueco mínimo **1,11 m**, **0,00 s** bajo 0,9 m, recorrido **0,00 m**, **0 reversos** en CAMP+8 y tienda 7), `carmenca_alert_check` (`CARMENCA_ALERT_OK pasos=9`: 4 chancas, 0 en `IDLE`, 4 avanzan con el jugador a 50 m), `carmenca_check` (`CARMENCA_OK pasos=58`) y `mirador_check` (`tiendas=12`); `tools/check_test_inventory.py` (67 archivos, 33 recorridos), `tools/check_gdscript_limits.py`, `gdlint` y `gdformat --check` en verde; `tools/check_output.py` limpio. **Rojo antes del arreglo:** `test_following_allies_do_not_jitter_at_camp_plus_eight` y `test_wave_enemies_alert_covers_any_player_distance` fallan con el código anterior; `carmenca_flow_check` desde CAMP+8 con el radio viejo daba **3,98 m** de recorrido, **109 reversos** y **0,68 m** de hueco mínimo. **No verificado:** la pasada humana y la sensación de la formación con el radio nuevo.

## 25. Tercera revisión de aliados y guardia chanca (2026-12-05)

La revisión del 2026-12-04 encontró que el temblor seguía: los aliados parten agrupados tras un combate y, en 2 de 6 pasadas, uno recorría 4–5 m en 5 s sin moverse y cambiaba de sentido 120–233 veces. Una simulación con el orden real de `allied_warrior.gd` lo reprodujo. La causa no era solo la zona muerta de 0,4 m: dos aliados dentro de `FOLLOW_AVOID` cancelaban mutuamente su avance y el que tenía que cruzar entre ellos quedaba atrapado. Con el código anterior, un caso persistía a los 60 s con **4,23 m de recorrido y 253 reversos**, y otro con **5,16 m y 287 reversos**; un aliado se quedaba a **1,95 m de su puesto** cuando el jugador se alejaba. El combate también cruzaba por **0,60–0,67 m**, por debajo del contacto de 0,76 m. Y el radio de alerta chanca crecía con la distancia al jugador: a 120 m la oleada lo perseguía por la región.

| Área | Corrección | Evidencia |
|---|---|---|
| Seguimiento | `separate_velocity` no cancela la componente de avance cuando se sigue: dos vecinos dejan de bloquearse y el que pasa rodea. La zona muerta de llegada baja de 0,4 a **0,05 m**, por debajo de la mitad del corredor entre puestos (0,075 m). | `test_allied_cluster` (salida agrupada a 0,15–0,75 m y aliado atrasado), 147 salidas en terreno abierto: 0 casos de temblor y hueco mínimo 1,17 m |
| Contacto | `COMBAT_PUSH = 1,6` y `_resolve_contact`: un desplazamiento posicional de 8 cm de margen después de `move_and_slide` corrige el solape residual que la fuerza suave no evita. `_resolve_tent_overlap` saca al aliado de la huella si un empuje lo mete dentro durante el combate. | `carmenca_flow_check`: hueco mínimo **0,83–0,85 m** (antes 0,60–0,67 m), medido por fotograma, y **sin estancia dentro de tiendas en combate (≤2 fotogramas de tránsito)** |
| Tiendas | Al seguir, la separación se omite solo **dentro** de la huella, no en todo el margen de 0,88 m; el margen del espacio personal baja de 0,25 a 0,10 m para que un aliado a 2,7 m del jugador no entre y salga de la órbita junto a un cono. En combate, la corrección de huella garantiza que no se queden dentro. | `test_allied_cluster` (salida agrupada junto a la tienda 7: 0,00 m de recorrido, hueco 1,46 m), `carmenca_flow_check` (sin estancia dentro de tiendas en combate y fuera en las ventanas de quietud) |
| Chancas | `GUARD_RADIUS = 60` desde el campamento: dentro persiguen; fuera vuelven al estandarte (`set_anchor`, marcha sin atacar). `ALERT_RADIUS = 140` cubre dos puntos opuestos de la guardia. Se retiran `alert_radius_for` y `ASSAULT_MARGIN`. | `test_carmenca_spawn` (50 m dentro, 120 m fuera), `carmenca_alert_check` (a 120 m: 0 en `IDLE`, máx. 2,5 m del campamento, mín. 120,3 m del jugador) |
| Pruebas | `test_allied_cluster` separa las simulaciones para no pasar el límite de 20 métodos y 400 líneas. `carmenca_alert_check` corre las fases de 50 y 120 m. `carmenca_flow_check` mide el combate por fotograma de física. | 181 métodos en 68 archivos, 33 recorridos |
| Recuento | La suite cierra en **181**; el acta tenía 175 en una línea y 178 en otra. Se unifica el recuento real. | §3 del acta, [bitácora](../bitacora.md) |

**Validación ejecutada:** **181 métodos `test_` en 68 archivos, 0 fallos**; `carmenca_flow_check` (`CARMENCA_FLOW_OK pasos=23`: tres oleadas 2/4/6 en **39–46 s**, hueco mínimo **0,83–0,85 m**, **0,01–0,04 s** bajo 0,9 m, recorrido **0,00 m**, **0 reversos** y **sin estancia dentro de tiendas en combate (≤2 fotogramas de tránsito)**), `carmenca_alert_check` (`CARMENCA_ALERT_OK pasos=8`: fase de 50 m con 4 chancas, 0 en `IDLE` y 4 avanzan; fase de 120 m con 0 en `IDLE`, 4 vuelven al campamento, máx. 2,5 m del centro y mín. 120,3 m del jugador), `carmenca_check` (`CARMENCA_OK pasos=58`) y `mirador_check` (`MIRADOR_OK`, 12 tiendas); `tools/check_test_inventory.py` (68 archivos, 33 recorridos), `tools/check_gdscript_limits.py`, `gdlint` y `gdformat --check` del archivo nuevo en verde; `tools/check_output.py` limpio. **Rojo antes del arreglo:** el caso agrupado persistente a 60 s (4,23 m / 253 reversos y 5,16 m / 287 reversos), el aliado a 1,95 m de su puesto, el combate a 0,60–0,67 m, los aliados dentro de tiendas en combate y la persecución a 120 m. **No verificado:** la pasada humana, la sonda exacta del aliado con velocidad cero (se reprodujo la clase de aliado atrasado, no ese caso exacto) y la sensación del combate con el suelo de contacto.

## 26. Cuarta revisión: atrapamiento en Terrain3D, formación y guardia (2026-12-05)

**Nota (2026-12-05):** esta revisión bajó `ALERT_RADIUS` a 90 y no cubrió a un chanca persiguiendo en el borde contrario (puede quedar a 120 m del jugador), y los puestos de 1,6–2,3 m caían en la tienda del jefe. La corrección y la prueba de regresión están en §27.

La revisión de la cuarta pasada dejó un caso alto que las pruebas anteriores no cubrían: un aliado se quedaba atascado en el terreno. La sonda de 48 salidas agrupadas (seis aliados, tres centros y ocho direcciones, con el jugador alejándose 19 m) reproducía **1 caso malo**: el `Aliado_5` quedaba **951 fotogramas** con la velocidad en cero y **1,51 m** fuera de su puesto. Los detalles mostraban que la velocidad deseada sí llegaba (`d3 = (-2,673, 0, -0,380)`) y que `move_and_slide` la anulaba con **tres contactos** contra `RegionTerrain`; no había muro ni tienda (`wall=false`, `inside=false`). Con `safe_margin = 0,001` el cuerpo no se movía; con **0,01 o más** recuperaba el avance, y con 0,05 ya daba un salto vertical de 5 cm. La causa es la costura del trimesh de Terrain3D: el margen de recuperación por defecto es demasiado fino para una cápsula de 1,72 m en una pendiente local. La sonda dirigida al mismo caso (la salida anterior y la mala) confirma el antes/después: con **0,001 → 951 fotogramas y 1,51 m**; con **0,02 → 0 fotogramas y 0,04 m**. Los otros 47 casos del barrido no tenían el fallo.

| Área | Corrección | Evidencia |
|---|---|---|
| Terreno | `AlliedWarrior` y `ChancaWarrior` fijan `safe_margin = 0,02`: la recuperación saca la cápsula de la costura sin el salto visible de 0,05. No se cambia `floor_max_angle` ni `floor_stop_on_slope`; las dos alternativas dejaban la velocidad en cero. | Sonda dirigida al caso malo: con 0,001 **951 fotogramas / 1,51 m**; con 0,02 **0 / 0,04 m**. La prueba de terreno con la misma cápsula mide 0,044 m en el primer fotograma con 0,01+ y 0,00 con el margen por defecto |
| Formación | `AlliedFormation.stable_forward` conserva el rumbo mientras el jugador está quieto y lo actualiza al moverse. `AlliedWarrior` lo reinicia en un teletransporte de más de 1 m. Mirar alrededor ya no hace orbitar a los seis. | `test_allied_cluster` (giro de 90° en reposo conserva el rumbo; con movimiento lo sigue). `carmenca_flow_check` sigue en 0,00 m de recorrido y 0 reversos |
| Guardia | `GUARD_HYSTERESIS = 5`: sale a 60 m y no vuelve a perseguir hasta 55 m. Los puestos se reparten en un anillo; el ancla de la guardia sigue siendo el centro del campamento. En §27 se resuelven contra las tiendas y se corrige el caso de IDLE dentro de la guardia. | `test_carmenca_spawn` (histéresis 60/55), `carmenca_alert_check` (a 120 m con 4: `min_gap = 1,58 m`, máx. 2,3 m del centro) |
| Alerta | `ALERT_RADIUS` baja de 140 a **90**: cubre el anillo de aparición (60 + 24 = 84 m), **no toda la guardia** (el máximo es 120 m). A 120 m `think` devuelve `IDLE`; la guardia lo pasa a `APPROACH`. La comprobación de 120 m deja de ser tautológica; la de 50 m se sustituye por «la oleada avanza». El caso de IDLE dentro de la guardia se corrige en §27. | `carmenca_alert_check` (fase de 50 m: 4 de 4 avanzan; fase de 120 m: 4 vuelven y no se acercan) |
| Formato | `chanca_warrior.gd` y `carmenca_alert_check.gd` pasan `gdformat --check`; el resto de archivos tocados también. | `gdformat --check` y `gdlint` limpios |

**Validación ejecutada:** **185 métodos `test_` en 68 archivos, 0 fallos**; `carmenca_flow_check` (`CARMENCA_FLOW_OK pasos=23`: 41,7 s, hueco mínimo **0,82 m**, **0,08 s** bajo 0,9 m, 0,00 m de recorrido, 0 reversos y 0 estancias en tiendas), `carmenca_alert_check` (`CARMENCA_ALERT_OK pasos=8`: 50 m, 4 de 4 avanzan; 120 m, 0 en `IDLE`, máx. 3,1 m del centro, min_gap **2,45 m** y mín. 120,1 m del jugador), `carmenca_check` (`CARMENCA_OK pasos=58`) y `mirador_check` (`MIRADOR_OK`, 12 tiendas); `tools/check_test_inventory.py` (68 archivos, 33 recorridos), `tools/check_gdscript_limits.py`, `gdlint`, `gdformat --check` y `tools/check_output.py` limpios. **No verificado:** la pasada humana de 30–45 min y la firma. El bot con ventana ya pasa ratón y controles tras diálogos, pausa y «Continuar» (`76/0`); el bot headless no servía porque `Input.mouse_mode` siempre se lee visible y los controles se liberan tras `restore_seconds = 0,4 s`.

## 27. Quinta revisión: guardia, puestos y regresión de la costura (2026-12-05)

La revisión de la cuarta pasada dejó tres huecos que las pruebas no cubrían:

- **Medio 1:** un chanca podía quedarse quieto dentro de la guardia. `ALERT_RADIUS = 90` y un jugador a 54 m con un chanca a 40 m al otro lado dejan **94 m** entre ambos; `think` devuelve `IDLE`, la guardia no manda (54 < 60) y el `match` deja la velocidad en cero. El máximo dentro de la guardia es **120 m** (los dos en extremos opuestos de 60), no los 84 m del anillo de aparición.
- **Medio 2:** los puestos de 1,6–2,3 m caían dentro de la tienda del jefe, cuyo borde está a **1,62 m** del estandarte. Los centros afectados: oleada 2 slot 1 (−0,27 m), oleada 4 slot 2 (−0,59 m), oleada 8 slot 4 (−0,27 m); la oleada 6 slot 3 quedaba a +0,07 m, con el cuerpo de 0,42 m también pegado. El test solo medía separación, no tiendas.
- **Bajo:** la sonda de la costura no estaba en el repositorio, la oleada de 8 no se probaba en juego y quedaban sin documentar el rumbo al caminar de espaldas y la moral que nunca baja.

| Área | Corrección | Evidencia |
|---|---|---|
| Guardia | Dentro de la guardia, si `think` devuelve `IDLE`, se fuerza `APPROACH`: la guardia manda sobre el radio de visión. El comentario de `ALERT_RADIUS` y la documentación se corrigen; el máximo real es 120 m. | `carmenca_alert_check` fase 54/40: el chanca seleccionado pasa de 94 a **86,9 m** en 3 s, con `idle=0` y `seleccionado_idle=false` |
| Puestos | `ChancaPosts` resuelve los puestos contra todas las tiendas, con separación de 0,9 m y margen de cuerpo + parada. La marcha al estandarte usa `STOP_DISTANCE = 0,1` (antes 1,15), así que el punto de parada es el puesto. | `test_carmenca_spawn` (2/4/6/8 puestos fuera de tiendas y separados), `carmenca_alert_check` fase 120 m con 8: **min_gap 0,92 m**, máx. 2,4 m del centro |
| Regresión | `tests/carmenca_seam_check.gd` ejecuta la salida anterior y la mala con el motor real, con `safe_margin = 0,001` y `0,02`. Entra en CI. | `CARMENCA_SEAM_OK pasos=5`: con 0,001 **951 fotogramas / 1,51 m**; con 0,02 **0 / 0,04 m** |
| Pruebas | El test de puestos pasa a `ChancaPosts`; la alerta gana la fase 54/40 y la de 8; el inventario sube a **34 recorridos**. | 186 métodos en 68 archivos, 34 recorridos |
| Deuda | El rumbo de la formación sigue la vista al caminar de espaldas (preexistente) y la moral de los chancas no baja, así que `FLEE` es inalcanzable. Se documenta para F4; no se cambia la sensación de combate en esta revisión. | Acta §5, bitácora |

**Validación ejecutada:** **186 métodos `test_` en 68 archivos, 0 fallos**; `carmenca_flow_check` (`CARMENCA_FLOW_OK pasos=23`: 41,9 s, hueco mínimo **0,82 m**, **0,09 s** bajo 0,9 m, 0,00 m de recorrido, 0 reversos y 0 estancias en tiendas), `carmenca_alert_check` (`CARMENCA_ALERT_OK pasos=13`: 50 m, 4 de 4 avanzan; 54/40 m, el seleccionado avanza y no queda en `IDLE`; 120 m con 4, máx. 2,3 m del centro y min_gap **1,58 m**; 120 m con 8, **8 chancas**, máx. 2,4 m, min_gap **0,92 m** y mín. 120,9 m del jugador), `carmenca_seam_check` (`CARMENCA_SEAM_OK pasos=5`), `carmenca_check` (`CARMENCA_OK pasos=58`) y `mirador_check` (`MIRADOR_OK`, 12 tiendas); `tools/check_test_inventory.py` (68 archivos, 34 recorridos), `tools/check_gdscript_limits.py`, `gdlint`, `gdformat --check` y `tools/check_output.py` limpios. **No verificado:** la pasada humana de 30–45 min y la firma; el `min_gap` de 0,92 m de la oleada de 8 es ajustado y conviene mirarlo en la pasada humana; el rendimiento en la GPU de referencia no se repitió.

## 28. Revisión visual y de rendimiento (2026-12-06)

Tras las cinco revisiones de Carmenca se repitieron la medición de §4.2 y las capturas de la slice con ventana, en la referencia (UHD 770). El rendimiento sigue en presupuesto ([docs/08](../08_entorno_y_rendimiento.md) §4.2, «Repetición tras las revisiones de Carmenca»). Las capturas mostraron dos fallos y dos escenas de captura desfasadas:

- **Viñeta de herido permanente:** la salud no se regenera y solo la derrota la devolvía (`revive`). Quien ganaba con poca vida seguía con la pantalla roja en el resto de la región.
- **HUD bajo la viñeta:** `HealthVignette` estaba después de las etiquetas en `hud.tscn`, así que teñía el estado («Chancas · oleada»), el aliento, los subtítulos y los paneles de pausa y final.
- **`capture_player`:** caminaba 15 s desde la aparición; con la aparición en el arrabal terminaba contra la pared de una casa.
- **`capture_region`:** la niebla de distancia cubría el relieve y las etiquetas de los sectores desde 3 km.

| Área | Corrección | Evidencia |
|---|---|---|
| Victoria | `CarmencaBattle._victory` llama a `combat.revive()`: el jugador termina la batalla con la salud completa y sin viñeta. | `carmenca_check` «la victoria cura al jugador» (llega herido con 60 de daño); sin la corrección la comprobación falla |
| HUD | `HealthVignette` pasa a ser el primer hijo del HUD: se dibuja debajo de todo el texto. | `test_hud_combat::test_health_vignette_draws_under_hud_text` |
| Capturas | `capture_player` hace la segunda toma desde un punto fijo a 22 m de la plaza del Cusco, mirando a ella; `capture_region` apaga la niebla solo para la toma técnica. | `PLAYER_POS plaza x=1178,0 z=400,0 floor=true`; `REGION_CAPTURE fog_off=1` |

**No se cambia:** el encuadre de los diálogos. En las capturas del bot la cámara queda muy cerca de los NPC, pero el bot coloca al jugador a la distancia de interacción y un vecino está junto a la curaca: es disposición de NPC y se valora en la pasada humana. El auditor de `region_world` da 353 draw calls en su vista por defecto, 3 sobre el umbral; los recorridos jugables medidos quedan en 253–257 y se vigila en F4.

**Validación ejecutada:** 187 métodos `test_`, 0 fallos; los 36 recorridos de CI con `check_output` limpio (`CARMENCA_OK pasos=59`); `check_test_inventory`, `check_gdscript_limits`, `gdlint` y `gdformat --check` limpios.

## 29. Partida de extremo a extremo y pirca del arrabal (2026-12-21)

Se jugó la slice completa con entrada simulada —acciones de movimiento, `E`, teclas 1–4, `J`, `Esc` y clic de ataque; ninguna llamada directa a misión, diálogo o batalla— desde «Comenzar» hasta «Continuar». La primera partida llegó a la victoria en Carmenca y se quedó contra la pirca oeste del arrabal al volver a casa.

- **Pirca recta sobre ladera:** cada pirca era una caja apoyada en la altura de su centro. La del norte (96 m) quedaba enterrada 8,5 m al oeste y a 4,6 m del suelo al este; la del oeste (84 m), enterrada al sur y a 2,9 m al norte.
- **Camino principal cortado:** R1 cruza la pirca oeste en (1036, 311,6). Allí quedaba un bordillo de 0,2 m por fuera y 0,6 m por dentro: el jugador no lo pasaba andando. La «abertura al oeste» de §2 no existía en el código.

| Área | Corrección | Evidencia |
|---|---|---|
| Muro | `TerrainWall`: tramos de 2 m con la altura de su propio suelo, una malla y un cuerpo, aberturas por intervalo. | `test_terrain_wall` (8 casos): coronación a 1,2 m sobre una ladera del 15 %, base sin flotar, abertura sin malla ni colisión |
| Arrabal | Las dos pircas usan `TerrainWall`; la del oeste se abre 8 m sobre R1. | `city_check`: `gate_offset=0.0 gate_crossed=4.0`; con el muro original, `gate_crossed=0.0` y `CITY_FAIL` |
| Recorrido | El bot cruza por el camino en los dos sentidos y completa la partida. | 13 min, 55 comprobaciones, 0 incidencias, 3 atascos de su navegación en línea recta contra casas |

**Lo que la partida comprobó sin fallos:** foco de «Comenzar», casa y vuelta a 1,9 m de la puerta, pausa que detiene al jugador, los seis diálogos de la etapa 1 con sus pedidos, tres encargos, turno del agua y eco en molendera y agricultor, manta colgada, foso sin respuesta antes de quedarse, etapa 2 con aviso, «Me quedo» y fase de guerra, diario con `J` y `Esc`, cuatro obras, mirador descubierto (6 → 7 POI) sin arrancar la batalla, batalla a 30,0 m con seis aliados y oleadas de 2, 4 y 6 (cuatro obras), una caída con reinicio de oleada, victoria con la salud completa, dormir con guardado y vuelta al exterior, título con «Continuar», y carga con etapa, victoria, obras, manta, diario, posición (0,11 m) y hora.

**Observaciones que no se cambian** (son del responsable):

- La molendera pide el agua «de la acequia» y el punto del encargo es la pila del arrabal, a 168 m de ella. La hoja de la pasada lo llama «pila».
- Los cuatro vecinos de los encargos están a 160–290 m unos de otros: la etapa 1 son unos 6 min de carrera. Es ritmo de la slice, a valorar en la pasada.
- El corral de la llacta (S3) repite el patrón de la pirca recta: un extremo queda enterrado 3,8 m. S3 está fuera de la slice.

**No verificado:** la partida se jugó sin ventana. El modo de ratón, el encuadre y la sensación del combate no se observan; la pantalla virtual solo ofrece renderizado por software (~8 FPS), que no sirve para jugar ni para medir.

**Validación ejecutada:** 195 métodos `test_` en 69 archivos, 0 fallos; los 36 recorridos de CI con `check_output` limpio (`CITY_OK`, `CARMENCA_OK pasos=59`, `CARMENCA_FLOW_OK pasos=23`); auditoría de flotantes con **344 mallas y 0 flotantes**; `check_test_inventory`, `check_gdscript_limits`, `gdlint` y `gdformat --check` limpios; exportación de Linux y arranque headless del build. Rendimiento de la ciudad (`measure_cusco`, 1920 × 1080, tres pasadas alternadas con el muro original en la misma sesión): **253 draw calls y 181,5 MB** en ambos casos; 52,8 / 49,2 / 51,9 FPS con la corrección frente a 52,4 / 51,0 / 51,0 con el muro original. La sesión tenía carga 5,3–5,9 por procesos ajenos, así que el valor absoluto no sustituye a la medición de referencia del acta §2 (67,8 FPS): solo demuestra que el cambio no añade coste.
