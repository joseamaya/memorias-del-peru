# Acta de cierre de F3 — vertical slice

- **Versión:** 1.0 (firmada) — 2026-12-21
- **Fase:** F3 — vertical slice de mundo abierto
- **Campaña:** 01 — *Pachacútec. El despertar del Sol*
- **Firma:** responsable del proyecto — **Continuar a F4**, 2026-12-21
- **Manda:** criterios de fase en [docs/05](../05_plan_de_implementacion.md) §Fase 3 y criterio de cierre en la [ficha de F3](F3-vertical-slice.md) §16.

**Actualización 0.14:** recuento real de la suite (178 pruebas en 67 archivos, 33 recorridos en CI), correcciones de la segunda revisión de aliados del 2026-12-04 (temblor al seguir, separación por modo, nacimiento en los puestos, flanqueo y alerta chanca por aparición) y nueva comprobación de la oleada con el jugador a 50 m. La pasada humana y la firma siguen pendientes.

**Actualización 0.15 (2026-12-05):** tercera revisión de aliados y chancas. La segunda revisión no había cerrado el temblor: con los aliados agrupados tras un combate seguía apareciendo. La causa completa era la cancelación mutua del avance al seguir, no solo la zona muerta de 0,4 m. Se corrige la separación al seguir, se añade un suelo de contacto posicional en combate, se saca a los aliados de la huella de las tiendas cuando el empuje los mete dentro y la oleada pasa a ser una guardia de 60 m alrededor del campamento: fuera de ella vuelve al estandarte en vez de perseguir al jugador por la región. Suite: **181 pruebas en 68 archivos**, 33 recorridos. La pasada humana y la firma siguen pendientes.

**Actualización 0.16 (2026-12-05):** cuarta revisión. El caso alto de la sonda de 48 salidas era un atrapamiento real de la cápsula en una costura de Terrain3D: con el `safe_margin` por defecto (1 mm), `move_and_slide` devolvía velocidad cero aunque el aliado quisiera avanzar. Se fija `safe_margin = 0,02` en aliados y chancas; la sonda dirigida al caso malo pasa de **951 fotogramas / 1,51 m** a **0 fotogramas / 0,04 m**. Además: la formación conserva el rumbo al mirar en reposo (deja de orbitar con cada giro de cámara), la guardia chanca tiene histéresis 60/55 m, cada chanca vuelve a un puesto separado del estandarte, `ALERT_RADIUS` baja a 90 m para que la comprobación de los 120 m pueda fallar de verdad y se añade la separación mínima entre chancas. Suite: **185 pruebas en 68 archivos**, 33 recorridos. La pasada humana y la firma siguen pendientes; el bot con ventana ya pasa ratón y controles (`76/0`).

**Actualización 0.17 (2026-12-05):** quinta revisión. Un chanca podía quedarse en `IDLE` dentro de la guardia cuando el jugador y él estaban en extremos opuestos (hasta 120 m); ahora la guardia fuerza `APPROACH` y hay una fase 54/40 m que lo comprueba. Los puestos de la oleada se resuelven contra las tiendas con `ChancaPosts` (la tienda del jefe empieza a 1,62 m del estandarte) y la marcha al estandarte usa un `STOP_DISTANCE` de 0,1 m; se prueban 2/4/6/8 puestos y la oleada de 8 en juego (`min_gap 0,92 m`). La sonda de la costura entra en el repositorio y en CI (`carmenca_seam_check`: 951 / 1,51 → 0 / 0,04). Suite: **186 pruebas en 68 archivos**, 34 recorridos. La pasada humana y la firma siguen pendientes.

**Actualización 0.18 (2026-12-06):** revisión visual y de rendimiento. La medición se repite en la referencia sin regresión (batalla 70,9 / 66,7 FPS en Medio / Bajo; Cusco 67,8 / 63,0). La victoria cura al jugador, así que la viñeta de herido ya no persiste tras la batalla, y la viñeta se dibuja debajo del texto del HUD. Suite: **187 pruebas**, 34 recorridos. La pasada humana y la firma siguen pendientes.

**Actualización 0.19 (2026-12-21):** partida de extremo a extremo con entrada simulada y pirca del arrabal. La pirca de borde era una caja recta sobre la ladera: quedaba enterrada en un extremo, a 2,9–4,6 m en el otro y cortaba el camino principal al oeste. Ahora sigue el terreno (`TerrainWall`) y se abre 8 m donde cruza R1; `city_check` cruza la abertura andando. La partida completa termina con 0 incidencias. Suite: **195 pruebas en 69 archivos**, 34 recorridos. La pasada humana y la firma siguen pendientes.

**Cierre 1.0 (2026-12-21):** el responsable jugó la pasada humana con la slice ya corregida (PR #73 en `main`), la dio por buena **sin incidencias** y firmó **continuar a F4**. F3 queda cerrada. La decisión la comunicó el responsable y la transcribe el agente; el registro por bloque del protocolo no trae observaciones propias.

## 1. Qué se entrega

La slice jugable de las fases 1 y 2 de la campaña: la ciudad que se queda y el día de Carmenca.

| # | Tarea | Estado | Evidencia |
|---|---|---|---|
| 3.1 | Ciudad habitable | Base implementada | `city_check`, `cusco_blockout_check`, `measure_cusco` |
| 3.2 | Tres interiores | Base implementada | `interiors_check` |
| 3.3 | Ciclo día/noche | Base implementada | `day_night_check` |
| 3.4 | Población | Base implementada | `city_population_check` |
| 3.5 | Misión principal | Base implementada | `mission_check`, `city_save_round_trip` |
| 3.6 | Secundarias y descubrimiento | Base implementada | `side_activities_check`, `mirador_check` |
| 3.7 | Descanso y guardado | Base implementada | `city_save_round_trip` |
| 3.8 | Preparación de la defensa | Base implementada | `defense_works_check` |
| 3.9 | Carmenca | Base implementada | `combat_check`, `carmenca_check` |
| 3.10 | Cierre de la slice | **Cerrada:** pasada humana sin incidencias y firma del 2026-12-21 | Este acta |

**Base implementada** significa: código, contenido, pruebas e integración en el mundo; el arte es blockout y la aprobación estética es de F4.

## 2. Medición de rendimiento

Protocolo de [docs/08](../08_entorno_y_rendimiento.md) §4.2: 1920 × 1080, vsync libre, tres pasadas por perfil, mediana y rango de p1, carga del sistema anotada. Equipo de referencia: i7-13700 con UHD 770 integrada, Ubuntu 24.04. La ciudad se midió con carga 1,9–5,2; la batalla se repitió el 2026-11-25 con carga 0,8–1,8. En ambos casos se cumple el presupuesto.

Escenas de medición: `tests/scenes/measure_cusco.tscn` para la ciudad (S1) y la nueva `tests/scenes/measure_battle.tscn` para la batalla (S2, oleada de 8 chancas con 6 aliados y el jugador dentro).

| Caso | Perfil | FPS medio (3 pasadas) | FPS p1 | Draw calls | Primitivas | VRAM | Peor fotograma |
|---|---|---|---|---|---|---|---|
| S1 — Cusco | Medio | 66,8 · 66,1 · 66,4 (mediana **66,4**) | 51,7–55,1 | 253 | — | 185,2 MB | — |
| S1 — Cusco | Bajo | 59,2 · 61,0 · 61,1 (mediana **61,0**) | 45,5–48,0 | 253 | — | 183,0 MB | — |
| S2 — batalla de Carmenca | Medio | 70,8 · 71,9 · 70,5 (mediana **70,8**) | 54,8–66,0 | 261 | 698.066 | 183,4 MB | 17,6–22,6 ms |
| S2 — batalla de Carmenca | Bajo | 65,3 · 68,6 · 68,6 (mediana **68,6**) | 43,0–53,0 | 265 | 698.574 | 181,2 MB | 21,5–26,6 ms |

Presupuesto ([docs/08](../08_entorno_y_rendimiento.md) §4.2 y ficha de F3 §13):

| Métrica | Límite | Medido | Veredicto |
|---|---|---|---|
| FPS medio | ≥ 60 Medio · ≥ 30 Bajo | S1 66,4–66,7 · S2 70,8 Medio; S1 61,0 · S2 68,6 Bajo | Cumple |
| FPS p1 | ≥ 2/3 del medio | S1 74,6–78,6 % · S2 77,3 % de mediana | Cumple en mediana; una pasada Baja 65,8 % |
| Draw calls por sector | ≤ 350 | 248–265 | Cumple |
| Primitivas por sector | ≤ 1,2 M | 698.574 | Cumple |
| VRAM | ≤ 250 MB | 181,2–190,2 MB | Cumple |
| Hitch | < 50 ms | 26,6 ms el peor fotograma | Cumple |
| Interiores | ≤ 15 draw calls | Medido en 3.2 | Cumple |

Observaciones:

- La oleada se mide con **8 chancas al empezar y 6–7 al terminar**: los aliados matan alguno durante los 300 fotogramas. El promedio incluye ese desgaste; el peor caso de dibujo es el arranque con los ocho.
- **El perfil Bajo mide menos FPS que el Medio** en la batalla (68,6 frente a 70,8). La causa es la escala de renderizado: Bajo dibuja el 3D al 75 % y Medio al 68 %, así que Bajo pinta más píxeles. Se anota para la revisión de perfiles de F4; no bloquea el cierre porque ambos superan su umbral.
- La medición no cubre el recorrido completo de 10 minutos con streaming, que sigue siendo la de F2 (`region_walkthrough_check` y `streaming_soak_check`); en F3 el mundo no cambió de escala.
- La pirca del arrabal (2026-12-21) pasa de dos cajas a dos mallas que siguen el terreno: **253 draw calls y 181,5 MB**, igual que antes. Medida en alternancia con el muro original bajo carga 5,3–5,9 (52,8 / 49,2 / 51,9 frente a 52,4 / 51,0 / 51,0 FPS): sin diferencia. Con esa carga el valor absoluto no es de referencia y la tabla de esta sección no se sustituye.
- Las correcciones de la revisión (PR #54) no añaden geometría ni draw calls: el actor de los NPC sube al centro del cuerpo, el menú de pausa es un `Control` oculto y el resto son cambios de lógica y datos. La medición de esta sección sigue vigente; no se repitieron las tres pasadas.
- Las correcciones del 2026-11-24 (PRs #56–#60) movieron el campamento y no repitieron la medición entonces. La batalla se volvió a medir el 2026-11-25 con el campamento actual y la corrección de movimiento: S2 Medio 70,8 FPS y Bajo 68,6, 261–265 draw calls, 698.574 primitivas y 181,2–183,4 MB, todo bajo presupuesto. La mediana de p1 Bajo es 77,3 % de su media; una primera pasada quedó en 65,8 % con carga 1,82 y se anota como atípica.
- La captura de la oleada 3 con el campamento actual y los chancas entre las tiendas está en `build/evidencia/batalla_carmenca_oleada3.png` (no versionada).

## 3. Pruebas automatizadas

- Suite completa: **181 métodos `test_` en 68 archivos, 0 fallos** (`tests/run_tests.gd`).
- Recorridos de integración de la slice en verde: `city_check`, `interiors_check`, `day_night_check`, `city_population_check`, `dialogue_check`, `mission_check`, `mission_stage2_check`, `side_activities_check`, `side_manta_load_check`, `mirador_check`, `defense_works_check`, `combat_check`, `carmenca_check`, `city_save_round_trip`, `region_player_check`, `region_walkthrough_check`, `poi_discovery_check`, `lantern_check`, `region_review_check`, `npc_lod_check`.
- Salida de cada ejecución sin errores ni advertencias de `res://` (`tools/check_output.py`).
- `gdlint` y `gdformat --check` limpios en los archivos nuevos; límites de GDScript e inventario de pruebas (**34 recorridos en CI**) OK.
- Exportación de Linux y Windows y arranque headless del build de Linux: OK. Windows se exporta, pero no se ejecuta en la CI ni en esta pasada.
- Correcciones de la revisión (PR #54): catálogos remapeados del build, etapa 1 y etapa 2 cargada, Carmenca tras la victoria, NPC en el centro del cuerpo, manta pendiente, descubrimientos sincronizados, HUD y combate, pausa y salto, guardado con respaldo. Evidencia en la [ficha de F3](F3-vertical-slice.md) §18.
- Correcciones de la revisión jugada del 2026-11-24 (PRs #56–#60): radio y derrota de Carmenca, entrada/pausa/ratón, altura de los NPC en el anillo, respaldo `.bak` ante un principal corrupto, atuendo con pieza nula y pasos etiquetados en las comprobaciones de integración. Evidencia en la [ficha de F3](F3-vertical-slice.md) §19.
- Correcciones de la revisión de la batalla del 2026-11-25: las tiendas ya no atrapan a chancas ni aliados; el anillo de aparición evita las huellas, los aliados tienen seis huecos y órbita del espacio personal, y `carmenca_flow_check` mide las tres oleadas completas. Evidencia en la [ficha de F3](F3-vertical-slice.md) §21.
- Verificación posterior al merge del PR #63: `carmenca_flow_check` en `main` cierra las tres oleadas en 46,3 s; `measure_battle` se repitió tres veces por perfil (Medio 70,8 / Bajo 68,6 FPS) y la captura de la oleada 3 quedó en `build/evidencia/batalla_carmenca_oleada3.png`.
- Correcciones de la revisión de aliados y chancas del 2026-11-25: `AlliedFormation` resuelve los seis puestos contra las tiendas, la separación radial y tangencial evita el apilamiento, los chancas avanzan desde todo el anillo y el respaldo de aparición queda fuera de toda huella. `carmenca_flow_check` cierra las tres oleadas en 33,5–35,5 s con hueco mínimo de 0,98–1,05 m y los aliados quietos, separados y fuera de las tiendas a los 10 s. `measure_battle`: Medio 71,7 FPS y Bajo 67,8, 259–261 draw calls, 183,4/181,2 MB y peor fotograma 25,0 ms. Evidencia en la [ficha de F3](F3-vertical-slice.md) §23.
- Correcciones de la segunda revisión de aliados del 2026-12-04: separación por modo (1,05/0,95 al seguir; 1,3/1,1 en combate), nacimiento en los seis puestos, flanqueo por hueco, excepción de colisión con las tiendas y alerta chanca calculada con la distancia de aparición. `carmenca_flow_check` mide el temblor por fotograma y recupera CAMP+8: hueco mínimo 1,11 m, 0,00 m de recorrido y 0 reversos; `carmenca_alert_check` cubre al jugador a 50 m. Evidencia en la [ficha de F3](F3-vertical-slice.md) §24.
- Correcciones de la tercera revisión del 2026-12-05: el temblor persistía con salidas agrupadas (hasta 5,16 m de recorrido y 287 reversos en 60 s) porque dos aliados cancelaban mutuamente su avance; al seguir ya no se cancela y la zona muerta baja a 0,05 m. La salida agrupada y el aliado atrasado tienen prueba propia (`test_allied_cluster`). El combate usa un suelo posicional de contacto y una salida forzada de la huella de las tiendas: el flujo pasa de 0,60–0,67 m a **0,83–0,85 m** de hueco mínimo y no registra estancias dentro de tiendas en combate (≤2 fotogramas de tránsito). La oleada calcula una guardia de 60 m desde el campamento: a 120 m vuelve al estandarte (máx. 2,5 m del centro) en vez de perseguir al jugador. `carmenca_flow_check` (`CARMENCA_FLOW_OK pasos=23`, 39–46 s, 0,00 m de recorrido, 0 reversos y ≤2 fotogramas de tránsito, sin estancia dentro de tiendas) y `carmenca_alert_check` (`CARMENCA_ALERT_OK pasos=8`, fases de 50 y 120 m). Evidencia en la [ficha de F3](F3-vertical-slice.md) §25.
- Correcciones de la cuarta revisión del 2026-12-05: `safe_margin = 0,02` en aliados y chancas, formación que conserva el rumbo en reposo, histéresis de guardia 60/55 m, puestos separados en el estandarte, `ALERT_RADIUS = 90` y comprobaciones de alerta que pueden fallar. La sonda de 48 salidas tenía **1 caso malo**; la sonda dirigida a ese caso pasa de **951 fotogramas / 1,51 m** a **0 fotogramas / 0,04 m**. El flujo sigue en `CARMENCA_FLOW_OK pasos=23` con 41,7 s y 0 estancias en tiendas. Evidencia en la [ficha de F3](F3-vertical-slice.md) §26.
- Correcciones de la quinta revisión del 2026-12-05: la guardia fuerza `APPROACH` si `think` devuelve `IDLE` (caso 54/40 m), `ChancaPosts` resuelve los puestos contra las tiendas y la marcha usa un `STOP_DISTANCE` de 0,1 m; la oleada de 8 se prueba en juego (`min_gap 0,92 m`). La sonda de la costura entra en CI (`carmenca_seam_check`: 951 / 1,51 → 0 / 0,04). Evidencia en la [ficha de F3](F3-vertical-slice.md) §27.
- Partida de extremo a extremo del 2026-12-21: la pirca del arrabal sigue el terreno y deja libre el camino principal; `test_terrain_wall` y `city_check` (`gate_crossed=4.0`; con el muro original, 0.0). Evidencia en la [ficha de F3](F3-vertical-slice.md) §29.

## 4. Pasada humana

- Protocolo: [prueba_vertical_slice.md](../../campaigns/01_pachacutec/documentation/prueba_vertical_slice.md) v1.6. Hoja rápida de una página (§0), 8 bloques, 30–45 min, con registro de bloques, incidencias y las 22 regresiones de §3.1 (salida oeste del arrabal, pausa, ratón, diálogo, NPC, HUD, etapa 2, manta, victoria, salud tras ganar, viñeta, derrota, batalla sin bloqueos, aliados separados, aparición y build).
- **Resultado (2026-12-21):** pasada completa del responsable en perfil Medio, **sin incidencias**. Todos los bloques y las regresiones de §3.1 quedan en «bien». No se anotó el cronometraje exacto ni la hora de juego final: se registra el intervalo del protocolo (30–45 min). Registro en el [protocolo](../../campaigns/01_pachacutec/documentation/prueba_vertical_slice.md) §4.
- Criterio que cierra: 30–45 min de juego real con contenido no principal, sin bloqueos, con las incidencias anotadas y la decisión firmada.

## 5. Deuda declarada

Lo que la slice **no** resuelve y pasa a F4, para que nadie lo confunda con un fallo:

| Deuda | Detalle |
|---|---|
| Arte | Casas, personajes, campamento, estandarte, obras y props son blockout. La guía visual y los modelos finales son de F4. |
| Personajes | El jugador es un maniquí y los NPC, cápsulas vestidas; sin animación de trabajo, conversación ni combate propia. |
| Texturas y materiales | Paleta plana de blockout; sin texturas de piedra, textil ni tierra. |
| Audio | Sustitutos declarados en [docs/07](../07_convenciones_historicas.md) §4; sin pasos propios del altiplano ni voces. |
| Equilibrio | 4, 6 y 8 chancas, 60 de salud y 6 aliados son números de bloqueo; los aliados no mueren. |
| Guardado en combate | La batalla no se serializa: cargar a mitad de pelea vuelve al inicio de la oleada, por diseño. |
| Navmesh local | El navmesh del Cusco sigue siendo de terreno; las casas no están talladas (3.4). El de S2 termina en z=300 y no cubre el campamento: hoy no hay NPCs allí, pero poblar el campamento exige extender el sector y hornear las tiendas. |
| Actividades de NPC | Las rutinas mueven, pero no hay NPC trabajando ni conversando entre ellos (3.4). |
| Perfiles | La escala de Bajo y Medio se revisa en F4 (§2). |
| Guardado manual | El menú de pausa no guarda; el autoguardado es la cama. Decidir si entra en F4 o se implementa antes. |
| Diálogo y ratón | El panel permite pulsar opciones, pero el puntero sigue capturado durante la conversación. Decidir en F4 si se muestra. |
| Rumbo al retroceder | La formación sigue la vista, no la dirección de movimiento; al caminar de espaldas el jugador atraviesa los puestos. Preexistente; decidir en F4 si el rumbo debe seguir el movimiento. |
| Moral chanca | La moral no baja (`ChancaWarrior.take_damage` no pasa `morale_loss`), así que la rama `FLEE` es inalcanzable. Decidir si la oleada huye o se retira la rama. |
| Margen de costura | `safe_margin = 0,02` deja a los cuerpos ~2 cm sobre el terreno en algunos puntos; es deliberado para no engancharse y no se ha visto temblor. |
| Pruebas que guardan | Las comprobaciones comparten la ranura automática de `user://test-saves`; deben ejecutarse en serie o recibir una raíz propia. |
| Corral de la llacta | Las paredes de 12 m del corral de S3 son cajas rectas: un extremo queda enterrado 3,8 m. Fuera de la slice; se corrige con `TerrainWall` cuando se trabaje la llacta. |
| Catálogo del build | La prueba cubre el árbol de origen; la carga de 11 diálogos y 31 POI del artefacto exportado se comprueba a mano en la pasada. |

El contenido histórico de la slice queda firmado: PCH-039, PCH-040, PCH-041 y PCH-042 se verificaron el 2026-11-21 (ver [hoja de verificación](../../campaigns/01_pachacutec/documentation/hoja_verificacion_fichas.md) §12). PCH-037 y PCH-038 pertenecen a la llacta y no forman parte de la slice.

## 6. Decisión

- [x] **Continuar** a F4 con el alcance previsto.
- [ ] **Recortar** antes de F4 (orden de recorte en la ficha de F3 §14).
- [ ] **Replantear** la slice por un problema de fondo.

Motivo y condiciones:

```text
Firmado por el responsable el 2026-12-21: pasada humana completa, sin incidencias.
Se continúa a F4. F4 empieza por su ficha de alcance (docs/fases/F4-produccion-campana-01.md),
que el responsable aprueba antes de implementar nada. La deuda de §5 se reparte en esa ficha.
```

## 7. Cierre ejecutado

1. [docs/05](../05_plan_de_implementacion.md) marca F3 como cerrada y F4 en preparación.
2. La [ficha de F3](F3-vertical-slice.md) pasa a histórica y su §16 queda marcado.
3. La deuda de §5 se reparte en la [ficha de F4](F4-produccion-campana-01.md) §4.
4. La bitácora registra la decisión con su motivo.
