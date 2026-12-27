# F4 · Producción de la campaña 01 — ficha de alcance

**Estado:** **ficha aprobada por el responsable el 2026-12-21**; decisiones D1–D9 resueltas el mismo día ([veredictos](F4-0-arranque.md) §10) · **Apertura:** 2026-12-21.
**Precondiciones:** F3 cerrada y firmada ([acta 1.0](F3-acta-de-cierre.md), decisión «continuar»).
**Objetivo:** convertir la vertical slice en la campaña completa: las cinco fases de la [biblia](../09_biblia_narrativa.md) §3.5 sobre el mismo territorio, con su contenido, su arte y su audio.
**Alcance:** campaña 01 entera, de «La ciudad que se queda» al epílogo político. Fuera: la validación final cronometrada (F5) y las campañas II–IV (F6).
**Criterio de fase:** el de [docs/05](../05_plan_de_implementacion.md) §Fase 4.

> **La ficha está aprobada; los bloques, todavía no.** El bloque 4.0 está cerrado: las decisiones D1–D9 y el detalle de 4.1 están en [F4-0-arranque.md](F4-0-arranque.md). **El bloque 4.1 está en curso.** El [detalle del 4.2](F4-2-fase-1.md) se aprobó el 2026-12-22. Ningún otro bloque empieza sin su detalle aprobado.

## 1. Punto de partida

Lo que F3 deja hecho y probado ([ficha de F3](F3-vertical-slice.md)):

- **Territorio:** región de 3,5 × 2,5 km en blockout, seis sectores con streaming, ocho rutas, navmesh de terreno y 31 POI.
- **S1 y S2 jugables:** arrabal, plaza y Coricancha exterior; tres interiores; mirador y campamento de Carmenca.
- **Sistemas:** reloj y ciclo día/noche, 24 NPC con rutinas y LOD, diálogo y diario, misión por datos, secundarias por banderas, descubrimiento sin marcador, obras persistentes, combate con oleadas y aliados, descanso y guardado.
- **Contenido:** fases 1 y 2 de la campaña en versión de slice: 1 misión principal de 3 etapas, 2 secundarias, 1 descubrimiento.
- **Calidad:** 195 pruebas, 36 recorridos en CI, presupuesto medido en S1 y en la batalla.

Lo que F3 **no** deja: arte, personajes, audio propio, S3–S6 habitables, las fases 3, 4 y el epílogo, y la deuda del [acta](F3-acta-de-cierre.md) §5.

## 2. Decisiones del responsable

Son de dirección artística, canon, alcance o sensación de juego ([AGENTS.md](../../AGENTS.md) §9). **Resueltas el 2026-12-21:** el responsable aceptó las nueve recomendaciones de [F4-0-arranque.md](F4-0-arranque.md); allí está lo decidido y dónde se aplica. Solo queda elegir el nombre del protagonista (D1).

| # | Decisión | Bloquea | Qué hace falta |
|---|---|---|---|
| D1 | **Protagonista:** nombre, oficio y familia (quedan por escribir en la [biblia](../09_biblia_narrativa.md) §3.3; se registrarán como N) | 4.2 en adelante | Propuesta de dos o tres opciones con su encaje en el arrabal |
| D2 | **Versión de las crónicas:** qué jefes chancas y qué nombre de lugar lleva la segunda batalla; las demás versiones van a la Memoria | 4.5, 4.6 | Cuadro comparativo Betanzos / Cieza / Sarmiento |
| D3 | **Guía visual:** paleta, materiales, nivel de detalle y referencias de arquitectura, vestido y paisaje | 4.7 | Propuesta con referencias y una prueba sobre una casa y un personaje |
| D4 | **Addons:** adopción definitiva de Terrain3D y Cyclops, provisionales desde F1 ([docs/13](../13_pipeline_de_escenarios.md)) | 4.7 | Revisión con el sector real de F3: medición, exportación y uso real de Cyclops |
| D5 | **Alcance de contenido:** [docs/11](../11_diseno_de_mundo.md) §8.4 suma 8 misiones principales, 15 secundarias y 12 encargos; §14.1 y [docs/05](../05_plan_de_implementacion.md) piden 12–16 principales. Hay que fijar una cifra | 4.2–4.6 | Estimación de duración por misión a partir de la slice |
| D6 | **El coste:** quién se pierde en Carmenca y con qué presencia previa ([docs/12](../12_campanas.md) §2.6) | 4.3 | Propuesta ligada a un vecino con nombre de la fase 1 |
| D7 | **Deuda con decisión** del acta §5: guardado manual desde la pausa, moral chanca y huida, rumbo de la formación al retroceder, puntero durante el diálogo, aliados que no mueren | 4.1 | Una línea por punto: se hace, se descarta o se aplaza |
| D8 | **Fases del mundo:** [sectores.md](../../campaigns/01_pachacutec/documentation/mundo/sectores.md) §12 describe cinco estados (paz, noticia, guerra, posguerra, obra) y la biblia cinco fases narrativas; el código solo usa `paz` y `guerra` (`WorldState`). Hay que fijar la correspondencia | 4.2 | Tabla fase narrativa → estado del mundo |
| D9 | **Orden de producción:** arte al final de cada fase narrativa (propuesto en §5) o un bloque de arte único tras el contenido | Orden de §5 | Elegir una |

Observaciones de la partida del 2026-12-21 que también esperan veredicto ([ficha de F3](F3-vertical-slice.md) §29): la molendera pide el agua «de la acequia» y el punto es la pila del arrabal; los vecinos de los encargos están a 160–290 m entre sí.

## 3. Bloques

Cada bloque es una serie de tareas con rama y PR propios. **Antes de empezar un bloque se escribe su detalle** —ficha de lugar, función, estado esperado y presupuesto de cada sector que toque— y el responsable lo aprueba. Aquí solo se fija el contenido mínimo y el criterio de paso.

| # | Bloque | Contenido mínimo | Criterio de paso |
|---|---|---|---|
| 4.0 | Arranque | Decisiones D1–D9 resueltas o aplazadas por escrito; revisión de addons; guía visual propuesta; detalle del bloque 4.1 | Ficha aprobada y decisiones anotadas en la bitácora |
| 4.1 | Deuda jugable de la slice | Lo que D7 apruebe; navmesh del Cusco con las casas talladas y S2 hasta el campamento; raíz de guardado propia por prueba; catálogo del build comprobado en CI; perfiles Bajo y Medio; corral de la llacta con `TerrainWall` | Cada punto con prueba; suite y recorridos en verde; medición sin regresión |
| 4.2 | Fase 1 completa — La ciudad que se queda (S1) | De la slice al objetivo de la fase: misiones, secundarias, encargos, POI y acontecimientos que fije D5; vecinos trabajando y conversando; el protagonista de D1 | La fase se juega entera sin marcadores; guardado en cualquier punto; pasada humana de la fase |
| 4.3 | Fase 2 completa — Carmenca (S2 y S1) | Secuencia controlada con las cuatro entradas; el coste de D6; equilibrio de oleadas; el arrabal después del asalto | Batalla completable sin bloqueos; la ausencia se nota en el barrio; sensación de combate aprobada. [Detalle aprobado](F4-3-carmenca.md) |
| 4.4 | Fase 3 — Los emisarios (S3, S4 y S5) | Llacta habitable (casas, interiores, vecinos, curacas); el viaje por quebrada y paso; la embajada y la negativa; fichas PCH-037 y PCH-038 | Ida y vuelta a pie sin marcador; S3–S5 dentro de presupuesto; contenido histórico clasificado |
| 4.5 | Fase 4 — Xaquixaguana (S6) | La expedición al oeste y la segunda batalla como secuencia controlada, con la versión de D2 | Batalla completable; S6 dentro de presupuesto; versiones citadas en la Memoria |
| 4.6 | Epílogo político (S1) | La borla, la negativa de Viracocha y la disputa con Inca Urco como escenas de mundo; S1 transformado; contenido que sigue vivo tras el clímax | Las decisiones de la fase 1 se notan; el mundo ofrece contenido no principal al terminar |
| 4.7 | Arte y audio | Guía visual (D3); arquitectura, props y vegetación por sector; personajes y animación; ambiente, pasos, voces y mezcla. Reparte la [deuda de arte](F3-vertical-slice.md) §17. Resto del Cusco: [plan aprobado](F4-7-arte-del-cusco.md) | Capturas fijas aprobadas por sector; presupuesto medido; licencias y procedencia registradas |
| 4.8 | Persistencia, interfaz y accesibilidad | Guardado completo y migraciones; ~~mapa descubierto~~ (adelantado el 2026-12-27 por encargo del responsable); pantallas; guía opcional, textos legibles, opciones de cámara y audio | Ciclo guardar/cargar probado en cada fase; una partida antigua se migra |
| 4.9 | Integración y cierre | Partida de principio a fin; medición de los seis sectores; acta de cierre de F4 | Criterios de §8 cumplidos y firma del responsable |

**Sistemas por demanda.** Inventario y economía, reputación en la hoja del personaje, clima, viaje rápido y relaciones entre NPC no forman un bloque: cada uno entra en el bloque cuya experiencia lo necesite y con su ciclo guardar/cargar declarado ([AGENTS.md](../../AGENTS.md) §2 y §6). Si ninguna experiencia lo pide, no se implementa.

**Lo que no cambia.** Contenido por datos y con ID estable; nada de escenas lineales para resolver el mundo; orientación sin marcadores; secuencias controladas solo en los clímax (4.3 y 4.5); todo texto por `tr()`; contenido histórico y geográfico clasificado antes de usarse.

## 4. Reparto de la deuda de F3

Cada fila del [acta](F3-acta-de-cierre.md) §5 tiene destino.

| Deuda | Bloque |
|---|---|
| Arte, personajes, texturas y materiales, audio | 4.7 |
| Equilibrio (oleadas, salud, aliados) | 4.3 |
| Guardado en combate | 4.3 si D7 lo pide; si no, queda como límite de diseño |
| Navmesh local (casas del Cusco, S2 hasta el campamento) | 4.1 |
| Actividades de NPC | 4.2 |
| Perfiles Bajo y Medio | 4.1 |
| Guardado manual, diálogo y ratón, rumbo al retroceder, moral chanca | 4.1, según D7 |
| Margen de costura | Se vigila en cada medición; sin tarea propia |
| Pruebas que guardan | 4.1 |
| Corral de la llacta | 4.1 |
| Catálogo del build | 4.1 |

## 5. Orden de trabajo y dependencias

**Ajuste del 2026-12-22 (E1):** 4.2 empieza en blockout sin esperar al orden 3; el piloto de arte entra cuando haya referencias y, como tarde, antes de cerrar 4.2.

Propuesta sujeta a D9: cada fase narrativa se cierra con su contenido, su arte y su medición antes de abrir la siguiente, para que el arte no se acumule al final y el presupuesto se mida con geometría real.

| Orden | Bloque | Depende de |
|---|---|---|
| 1 | 4.0 Arranque | F3 |
| 2 | 4.1 Deuda jugable | 4.0 (D7) |
| 3 | 4.7 Guía visual y arte de S1 | 4.0 (D3, D4) |
| 4 | 4.2 Fase 1 completa | 4.1; D1, D5, D8 |
| 5 | 4.3 Fase 2 completa, con arte de S2 | 4.2; D6 |
| 6 | 4.4 Fase 3, con arte de S3–S5 | 4.3 |
| 7 | 4.5 Fase 4, con arte de S6 | 4.4; D2 |
| 8 | 4.6 Epílogo | 4.5 |
| 9 | 4.8 Persistencia, interfaz y accesibilidad | Se reparte: lo que una fase necesita entra con ella; el resto, aquí |
| 10 | 4.9 Integración y cierre | Todas |

## 6. Presupuesto

Se mantiene el de F3 por sector ([docs/08](../08_entorno_y_rendimiento.md) §4.2); cualquier cambio se acuerda antes de producir arte.

| Métrica | Límite | Dónde se mide |
|---|---|---|
| Draw calls por sector | ≤ 350 | `scene_audit.gd` y la escena de medición del sector |
| Primitivas por sector | ≤ 1,2 M; ≤ 1,8 M solo durante la batalla de Carmenca | Escena de medición del sector |
| Memoria de vídeo | ≤ 250 MB | Escena de medición del sector |
| FPS | ≥ 30 Bajo / ≥ 60 Medio, 1080p, UHD 770 | Escena de medición del sector y de cada batalla |
| Hitch | < 50 ms | `sector_streaming_check.gd` y las batallas |
| Carga de sector | < 150 ms | `sector_streaming_check.gd` |
| Interiores | ≤ 15 draw calls cada uno | `scene_audit.gd` |
| NPC | 60 activos y 25 animados como máximo | `npc_lod_check.gd` |

Hoy S1 mide 253 draw calls con geometría de blockout y sin texturas: el arte de 4.7 es el mayor riesgo del presupuesto.

## 7. Orden de recorte y riesgos

Si no cabe, se recorta en el orden de [docs/11](../11_diseno_de_mundo.md) §14.2: región a 2 × 2 km; multitud ambiente y NPC de tier C; interiores a tres por comunidad; clima a claro y lluvia; combate a encuentros authored; viaje rápido eliminado.

**No se recorta nunca:** las cinco fases, el guardado/carga, la clasificación histórica y el presupuesto medido.

| Riesgo | Impacto | Mitigación |
|---|---|---|
| El arte rompe el presupuesto de S1 | Alto | Guía visual con presupuesto por pieza; medir en 4.7 antes de extender a otros sectores |
| El contenido crece más que la capacidad de producirlo | Muy alto | D5 fija la cifra; cada fase se cierra antes de abrir la siguiente; recorte declarado |
| La historia se diluye en el mundo | Alto | Fases claras, diario y secuencias controladas en los clímax ([docs/12](../12_campanas.md) §2.6) |
| El combate domina la campaña | Medio | Dos batallas authored; el resto del conflicto se evita o se rodea |
| S3–S6 nunca se han jugado, solo recorrido | Alto | Detalle y ficha de lugar por sector antes de construir; pasada humana por fase |
| Decisiones de canon sin tomar frenan el contenido | Alto | 4.0 las reúne todas; lo que no bloquea un bloque se aplaza por escrito |
| Guardados antiguos dejan de cargar | Medio | Migraciones con prueba desde la primera fase que cambie el esquema |

## 8. Criterio de cierre

Los de [docs/05](../05_plan_de_implementacion.md) §Fase 4, más los de proceso:

- [ ] La campaña se juega de principio a fin sin bloqueos.
- [ ] Las cinco fases se sienten como el mismo lugar transformado, no como cinco mapas.
- [ ] Las decisiones de la fase 1 se notan en las fases 3 y 4 y en el epílogo.
- [ ] El mundo sigue ofreciendo contenido no principal después del clímax.
- [ ] Rendimiento y duración dentro de objetivo; los seis sectores medidos.
- [ ] Rigor histórico completo y revisado: 100 % del contenido clasificado y con fuente.
- [ ] Guardado/carga probado en cada fase, con migración de una partida anterior.
- [ ] Cero errores y advertencias de GDScript procedentes de `res://`; suite y recorridos en verde.
- [ ] Pasada humana por fase y acta de cierre con la decisión del responsable.

## 9. Siguiente paso

1. ~~El responsable revisa esta ficha~~ — aprobada el 2026-12-21.
2. ~~El bloque 4.0 prepara las propuestas de D1–D9 y el detalle de 4.1~~ — hecho: [F4-0-arranque.md](F4-0-arranque.md).
3. El responsable responde la hoja de ese documento (§10) y da el visto bueno al detalle de 4.1 (§11).
4. Ningún bloque posterior empieza sin su detalle aprobado.
