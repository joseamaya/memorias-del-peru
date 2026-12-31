# 08 — Entorno atmosférico y rendimiento

## 1. Escena base del mundo

Cada escena de mundo de la campaña sigue esta jerarquía:

```text
Mundo (Node3D)
├── WorldEnvironment
├── DirectionalLight3D      "Inti"
├── Terrain (Node3D)
├── PlayerSpawn (Marker3D)
├── EnvironmentAudio (Node3D)
├── PlayerFPS
└── UILayer
```

### 1.1 Cielo

- `Environment.background_mode = BG_SKY` con `Sky` + `PhysicalSkyMaterial`.
- Objetivo: azul profundo de altura, horizonte atmosférico natural, gradientes suaves, sin saturación artificial.
- Parámetros a ajustar (existentes en `PhysicalSkyMaterial`): `rayleigh_coefficient`, `rayleigh_color`, `mie_coefficient`, `mie_eccentricity`, `mie_color`, `turbidity`, `sun_disk_scale`, `ground_color`, `energy_multiplier`. La altitud se simula con baja turbidez y Mie reducido (aire más limpio y seco).
- Sobre el cielo físico, una **cúpula de nubes procedurales** (`shared_assets/materials/nubes.gdshader`): esfera grande vista por dentro, sin texturas externas, que solo dibuja nubes altas y se desvanece cerca del horizonte. Es visual: no tiene colisión ni sombra.
- La posición del sol en el cielo físico la determina la `DirectionalLight3D`, por lo que cielo y luz se mantienen coherentes automáticamente.
- Iluminación ambiental y reflejos tomados del cielo (`ambient_light_source = SKY`, `reflected_light_source = SKY`). La luz ambiental mezcla el cielo (55 %) con un relleno azul grisáceo y tiene energía 1,2, para que las sombras no queden negras sin lavar la escena.

### 1.2 Niebla

Dos capas, ambas en `Environment`:

| Modo | Uso | Coste |
|---|---|---|
| Niebla volumétrica (`volumetric_fog_enabled`) | Perfiles Alto/Ultra: niebla matutina de valle que interactúa con la luz | Alto |
| Niebla de profundidad/altura (`fog_enabled`, con `fog_height` y `fog_height_density`) | Perfiles Bajo/Medio, y como base en todos | Bajo |

Para niebla localizada en valles: `FogVolume` (solo perfiles con volumétrica). Regla: la niebla nunca debe ocultar elementos de juego necesarios (caminos, objetos interactuables cercanos).

La niebla volumétrica de Alto/Ultra se ajusta a densidad 0,004, longitud 100 m, albedo azul grisáceo, emisión oscura y `sky_affect` 0,15. Con los valores por defecto (densidad 0,05 y cielo afectado al 100 %) la escena queda cubierta por una niebla marrón.

### 1.3 Sol (Inti)

- Color cálido de media mañana: `(1, 0,84, 0,66)`, energía 1,35.
- Altura de unos 26° sobre el horizonte, coherente con el guion: la noticia llega «a media mañana».
- Sombras: `shadow_enabled = true`, modo `SHADOW_PARALLEL_4_SPLITS`; distancia y resolución dependen del perfil.

## 2. Perfiles gráficos

Se implementan en `core/systems/graphics/`. Los perfiles se aplican en tiempo de ejecución; **no** modifican `ProjectSettings` (muchas de sus claves solo se leen al arrancar).

| Archivo | Tipo | Responsabilidad |
|---|---|---|
| `core/systems/graphics/graphics_profile.gd` | `class_name GraphicsProfile extends Resource` | Datos de un perfil (propiedades `@export` tipadas) |
| `core/systems/graphics/profiles/{low,medium,high,ultra}.tres` | Recursos `GraphicsProfile` | Valores de cada perfil |
| `core/systems/graphics/graphics_settings.gd` | Autoload `GraphicsSettings` | Perfil activo; aplica lo global (`Viewport`: MSAA, escala 3D, antialiasing de pantalla; `RenderingServer`: calidad de sombras); emite `profile_changed(profile: GraphicsProfile)` |
| `core/systems/graphics/environment_quality_controller.gd` | Nodo que se coloca en cada escena de mundo | Recibe por `@export` su `WorldEnvironment` y su `DirectionalLight3D`; escucha `profile_changed` y aplica niebla, SSAO, SSIL/SDFGI y distancia de sombras |

Así Core no conoce las escenas de campaña: cada mundo de campaña incluye su controlador y le asigna sus propios nodos.

| Ajuste | Bajo | Medio | Alto | Ultra |
|---|---|---|---|---|
| Niebla volumétrica | No | No | Sí | Sí (más densidad de muestras) |
| Niebla de altura | Sí | Sí | Sí | Sí |
| Distancia de sombras | Corta | Media | Larga | Larga |
| Resolución del atlas de sombras | Baja | Media | Alta | Máxima |
| SSAO | No | Sí | Sí | Sí |
| SSIL / SDFGI | No | No | Evaluar | Evaluar |
| Escala de renderizado 3D | 0.60 | 0.68 | 1.0 | 1.0 |
| Antialiasing | FXAA | TAA o MSAA 2× | MSAA 4× / TAA | MSAA 4× + TAA |

Implementación de sombras: atlas de 1024 / 2048 / 4096 / 4096 y filtro `SOFT_VERY_LOW` / `SOFT_LOW` / `SOFT_MEDIUM` / `SOFT_HIGH`. La distancia de sombras la aplica el controlador del mundo según el perfil.

El atlas se fija con `RenderingServer.directional_shadow_atlas_set_size(size, is_16bits)`. **El segundo parámetro es `is_16bits`, no “alta calidad”**: pasar `false` cambia el atlas a 32 bits y duplica su memoria. Los perfiles pasan `true` (`GraphicsSettingsService.SHADOW_ATLAS_16_BITS`).

Los valores concretos se fijan tras medir (§4).

## 3. Escalabilidad prevista

- **LOD:** LOD automático de mallas importadas y `visibility_range` para vegetación y objetos lejanos.
- **Culling:** frustum culling del motor; oclusión (`OccluderInstance3D`) solo si las mediciones lo justifican.
- **Materiales:** materiales compartidos en `shared_assets/materials/`; preferir instancias de un mismo shader con parámetros a materiales duplicados.
- **Vegetación:** `MultiMeshInstance3D` para elementos repetidos (ichu, piedras).
- **Carga de escenas:** carga en segundo plano (`ResourceLoader.load_threaded_request`) por sector; terreno siempre cargado en la región.
- **Iluminación:** luz principal dinámica; evaluar baking (`LightmapGI`) solo para interiores estáticos.
- **Sectores:** presupuesto independiente por sector; el peor caso manda, no la media del mapa.
- **Simulación:** distancia de NPC, animación, sombras y navegación escalan con la cercanía; fuera de sector solo se guarda estado.

**No se optimiza sin medir.** Cada optimización se justifica con una medición antes/después.

## 4. Métricas de referencia

> Las tablas de §4.1 son la línea base de la versión lineal (histórica). El presupuesto del mundo abierto está en §4.2 y se valida por sector en F1–F3.

| Métrica | Herramienta | Objetivo |
|---|---|---|
| FPS medio | Monitor de rendimiento del editor / `Performance` | **Vinculante:** ≥ 30 FPS, perfil Bajo, salida a 1080p, en la referencia con GPU integrada. **Comprometido:** ≥ 60 FPS, perfil Medio, salida a 1080p con el 3D al 68 %, en la misma referencia |
| FPS del percentil 1 % | Medición en script durante un recorrido fijo | Registrar base; no inferior a 2/3 del FPS medio |
| Tiempo de frame (CPU/GPU) | Profiler y monitores del editor | Vinculante: < 33,3 ms. Recomendado: < 16,6 ms |
| Draw calls | `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME` | Registrar base |
| Memoria de vídeo | `Performance.RENDER_VIDEO_MEM_USED` | Registrar base |
| Tiempo de carga de escena | Medición en script | Registrar base |

### Equipo de referencia

Es el equipo **donde se mide**, no el requisito de sistema que se publicará. Los requisitos mínimos y recomendados se definirán más adelante, a partir de estas mediciones.

| Equipo | CPU | GPU | RAM | SO | Origen |
|---|---|---|---|---|---|
| **Referencia con GPU integrada** (el más débil disponible) | Intel Core i7-13700 | Intel UHD Graphics 770 (integrada) | 32 GB | Ubuntu 24.04 LTS | Máquina de desarrollo actual |

> La referencia con GPU integrada no describe la gama del equipo completo: el i7-13700 y los 32 GB son de gama alta; la UHD 770 es el componente limitante para 3D.

Consecuencias de que la referencia tenga GPU integrada:

- El perfil Bajo debe funcionar bien sin niebla volumétrica, SSAO ni SDFGI, y con escala de renderizado 3D reducida.
- La niebla volumétrica es exclusiva de Alto/Ultra y no puede considerarse parte imprescindible de la identidad visual: la niebla de altura debe lograr por sí sola la lectura de valle andino.
- El objetivo de 60 FPS se mide en la GPU integrada, no se aplaza a una GPU dedicada.

### Protocolo de medición

1. Perfil fijado por argumento (`--profile=N`).
2. Recorrido fijo y cronometrado por acto, sin vsync y con `Engine.max_fps = 0`.
3. Tres pasadas por perfil; se publica la mediana y el rango.
4. Se registran FPS medio y p1, tiempo de frame, draw calls y memoria de vídeo.
5. La medición se repite al cerrar cada acto y al cambiar la escena.
6. **La ventana puede ser menor de lo que se pide.** Si el monitor no llega a 1080 líneas, el sistema recorta la ventana y `--resolution 1920x1080` mide menos píxeles. Se comprueba el tamaño real, o se pinta a 1920×1080 por dentro (`content_scale_mode = VIEWPORT` y `content_scale_size`).
7. Las capturas y su revisión siguen el procedimiento de [docs/06](06_estrategia_de_pruebas.md) §4.1.

### 4.1. Auditoría de escena

`tools/scene_audit.gd` cuenta draw calls, primitivas, memoria de vídeo, mallas,
colisiones y luces con sombra de una escena. Con `--breakdown` oculta cada grupo
de primer nivel y mide su aportación, incluido el pase de sombra; es la forma de
decidir dónde optimizar antes de tocar la escena. Se ejecuta con ventana (el
servidor Dummy no cuenta draw calls):

```bash
godot --path . --resolution 1280x720 -s res://tools/scene_audit.gd -- \
    --scene=res://campaigns/01_pachacutec/scenes/world/region_world.tscn --frames=20 \
    --breakdown
```

La auditoría se corre sobre la escena regional y sobre cada sector; los valores vigentes están abajo.

### Mediciones del blockout regional (F2)

La medición vigente es la del territorio de F2, no la de los actos retirados. Protocolo: 1920 × 1080, vsync off, perfil Medio, carga del sistema anotada, con `tests/scenes/measure_cusco.tscn` y `measure_blockout.tscn`.

| Sector | Draw calls | Memoria de vídeo | FPS de Medio |
|---|---|---|---|
| S1 — Cusco | 247 | 128–137 MB | 76,4 / 79,2 / 82,3 (tres pasadas) |
| S3 — Llacta | 120 | — | 78–85 |
| S4 — Quebrada | 146 | — | 80 |
| S5 — Paso | 103 | — | 95 |
| S6 — Frontera | 83 | — | 103 |

Los seis sectores quedan bajo el presupuesto de 350 draw calls y 250 MB. El detalle por sector vive en la [ficha de F2](../docs/fases/F2-geografia-y-blockout.md) y en el [protocolo de blockout](../campaigns/01_pachacutec/documentation/mundo/prueba_blockout.md).

### 4.2. Presupuesto de mundo abierto (F1–F3)

Los valores siguientes son **provisionales** hasta que F1 mida el terreno y el streaming. Se aplican por **sector**, no por mapa completo.

| Métrica | Presupuesto | Cómo se mide |
|---|---|---|
| FPS medio | ≥ 30 Bajo / ≥ 60 Medio, 1080p, UHD 770 | `measure_cusco.tscn` en el peor sector |
| FPS p1 | ≥ 2/3 del FPS medio | Recorrido fijo de 10 min |
| Draw calls | ≤ 350 por sector, en el peor punto y dirección | `measure_cusco_around.tscn` en S1; `scene_audit.gd --breakdown` |
| Primitivas | ≤ 1,2 M por sector | `scene_audit.gd` |
| VRAM | ≤ 250 MB | `Performance.RENDER_VIDEO_MEM_USED` |
| NPC activos | ≤ 60; animados ≤ 25 | Contador del `NpcDirector` |
| Distancia de sombras | 40–60 m, selectiva | Perfil y auditoría |
| Carga de sector | < 150 ms asíncrona | Instrumentación del `SectorStreamer` |
| Hitch | < 50 ms | Serie de tiempos de fotograma |
| Memoria del proceso | ≤ 4 GB | Monitor del sistema |

**Peor caso de prueba:** mercado o plaza a mediodía, con multitud, sombras, clima y NPC en rutina. No se mide una aldea vacía.

**Regla:** si un sector supera el presupuesto, se recorta antes de subir el límite. La decisión se registra con la medición antes/después.

### Mediciones de F3 (2026-11-21; batalla repetida el 2026-11-25)

Protocolo §4.2: 1920 × 1080, vsync libre, tres pasadas por perfil y caso, mediana y rango de p1. La ciudad conserva la medición del 2026-11-21; la batalla se repitió tras el traslado del campamento, la corrección de movimiento y la separación de los aliados, con carga del sistema entre 1,9 y 2,6. `measure_cusco.tscn` mide la ciudad con su multitud; `measure_battle.tscn` mide la batalla de Carmenca con la oleada de ocho chancas, los seis aliados y el jugador dentro.

| Caso | Perfil | FPS medio | FPS p1 | Draw calls | Primitivas | VRAM | Peor fotograma |
|---|---|---|---|---|---|---|---|
| S1 — Cusco | Medio | 66,4 (66,1–66,8) | 51,7–55,1 | 253 | — | 185,2 MB | — |
| S1 — Cusco | Bajo | 61,0 (59,2–61,1) | 45,5–48,0 | 253 | — | 183,0 MB | — |
| S2 — batalla de Carmenca | Medio | 71,7 (71,2–72,5) | 52,2–59,5 | 259 | 697.912 | 183,4 MB | 18,9–20,3 ms |
| S2 — batalla de Carmenca | Bajo | 67,8 (65,9–68,1) | 41,8–52,2 | 261 | 697.940 | 181,2 MB | 23,6–25,0 ms |

Los cuatro casos quedan bajo el presupuesto: ≥ 60 FPS en Medio, ≥ 30 en Bajo, ≤ 350 draw calls, ≤ 1,2 M de primitivas, ≤ 250 MB y hitch < 50 ms. En la batalla los aliados matan chancas durante el muestreo (8 al empezar, 6–7 al terminar), así que el promedio incluye ese desgaste. La mediana de p1 Bajo es 47,6 (70,2 % de su media); una pasada quedó en 41,8 (61,6 %) con carga 2,09 y se anota como atípica.

**Observación de perfiles:** Bajo mide menos FPS que Medio en esta referencia (67,8 frente a 71,7). La escala de renderizado 3D es 0,75 en Bajo y 0,68 en Medio, de modo que Bajo pinta más píxeles aunque apague la oclusión ambiental. Se revisa en F4; ambos perfiles cumplen su umbral. **Resuelto el 2026-12-21 (F4 4.1.4):** Bajo pasa a 0,60; ver «Perfiles Bajo y Medio» más abajo.

### Repetición tras las revisiones de Carmenca (2026-12-06)

Mismo protocolo, sobre `main` en `55e4741` (PR #63–#70), con carga del sistema entre 2,6 y 6,6 (navegador abierto): las cifras son conservadoras.

| Caso | Perfil | FPS medio | FPS p1 | Draw calls | Primitivas | VRAM | Peor fotograma |
|---|---|---|---|---|---|---|---|
| S1 — Cusco | Medio | 67,8 (67,3–67,9) | 52,6–53,5 | 253 | — | 181,5 MB | — |
| S1 — Cusco | Bajo | 63,0 (61,2–63,1) | 48,6–50,7 | 253 | — | 179,3 MB | — |
| S2 — batalla de Carmenca | Medio | 70,9 (67,8–71,5) | 51,3–53,7 | 255–257 | 696.952–696.980 | 183,4 MB | 19,4–24,2 ms |
| S2 — batalla de Carmenca | Bajo | 66,7 (66,7–66,9) | 48,4–50,0 | 257 | 696.980 | 181,2 MB | 20,4–21,4 ms |

Los cuatro casos siguen bajo el presupuesto y en línea con la medición del 2026-11-25: las cinco revisiones de aliados y chancas no cuestan rendimiento. `scene_audit.gd` sobre `region_world.tscn` (vista por defecto, 1280 × 720) da **353 draw calls**, 515.538 primitivas y 175,6 MB; el desglose atribuye 282 a `SectorStreamer` y 209 a `Region`. No es un caso jugable (los recorridos medidos quedan en 253–257), pero supera en 3 el umbral de 350 y no tenía cifra anterior: se vigila en F4.


### Perfiles Bajo y Medio (F4 4.1.4, 2026-12-21)

Mismo protocolo: 1920 × 1080, vsync libre, tres pasadas alternadas, mediana y rango, carga del sistema entre 1,0 y 1,5. La escala de renderizado de Bajo baja de 0,75 a **0,60**; Medio no cambia.

| Caso | Perfil | Escala | FPS medio | FPS p1 | Draw calls | VRAM | Peor fotograma |
|---|---|---|---|---|---|---|---|
| S1 — Cusco | Medio | 0,68 | 68,1 (67,5–69,4) | 54,8–57,0 | 253 | 181,5 MB | — |
| S1 — Cusco | Bajo, antes | 0,75 | 62,3 (61,5–62,3) | 36,6–49,4 | 253 | 179,3 MB | — |
| S1 — Cusco | **Bajo** | **0,60** | **83,3 (83,3–84,5)** | 62,3–64,0 | 253 | 169,3 MB | — |
| S1 — Cusco | Bajo, descartado | 0,50 | 105,2 (104,3–106,3) | 74,7–100,0 | 253 | 163,9 MB | — |
| S2 — batalla de Carmenca | Medio | 0,68 | 74,1 (72,7–75,1) | 56,6–57,0 | 251–255 | 183,4 MB | 18,6–20,0 ms |
| S2 — batalla de Carmenca | **Bajo** | **0,60** | **87,2 (85,1–87,9)** | 66,1–68,1 | 247 | 171,2 MB | 16,0–16,8 ms |

Bajo mide ahora un 22 % más que Medio en la ciudad y un 18 % más en la batalla, y los dos cumplen su umbral. Se descarta 0,50: da más margen, pero renderiza el 3D a 960 × 540 y Bajo ya supera con holgura los 30 FPS que se le piden. `test_graphics_profiles_load` impide que un perfil más bajo vuelva a tener una escala mayor que el siguiente. **No verificado:** la nitidez de Bajo a 0,60 a ojo; solo se midió.

### El Cusco mirando alrededor (F4 4.2.12, 2026-12-22)

La cámara fija de `measure_cusco` daba 253 draw calls y ocultaba que el jugador veía bastantes más. `measure_cusco_around.tscn` mide a la altura del jugador, en seis puntos y ocho direcciones, y publica el peor.

**Causa:** cada caja del blockout era una malla con su material, y se dibujaba otra vez en cada pase de sombra. Los fosos de Carmenca, sumaban unos 60 desde cualquier punto. `BlockoutBatch` junta las piezas quietas por zonas de 120 m, con el color en los vértices.

| S1, fase `noticia`, 1080p | Antes | Después |
|---|---|---|
| Draw calls, peor punto | 621 | **296** (almacén) |
| Primitivas | 716.836 | 720.682 |
| Memoria de vídeo, Medio | 183,8 MB | 184,2 MB |

| Fase | Plaza | Mercado | Arrabal | Ayllus | Almacén | Taller |
|---|---|---|---|---|---|---|
| `paz` | 230 | 206 | 209 | 242 | 268 | 255 |
| `noticia` | 254 | 222 | 251 | 266 | 296 | 281 |
| `guerra` | 229 | 224 | 279 | 239 | 216 | 211 |

La cámara fija baja de 253 a 133 y la batalla queda en 243–245. Comparadas cuatro vistas antes y después, ningún píxel cambia de forma apreciable.

**Los FPS no son concluyentes.** Se midieron con otros programas ocupando el equipo (carga 11–13, cuando el protocolo pide el equipo libre): Medio 58,4 (38,0–61,0) y Bajo 76,5 (75,9–77,6) en tres pasadas. Sin fusionar, una sola pasada dio 66,6 y 45,0: la dispersión es mayor que cualquier diferencia. **No verificado:** 60 FPS en Medio con el equipo libre, y si la fusión mejora los FPS.

### El arrabal con arte (piloto de 4.7, 2026-12-22)

Con el equipo libre (carga 1,2–2,1), a 1080p y tres pasadas por perfil en `noticia`:

| Perfil | FPS, mediana (rango) | 1 % peor | Objetivo |
|---|---|---|---|
| Medio | **65,2** (65,0–67,8) | 38–42 | 60 |
| Bajo | **77,7** (77,6–78,8) | 46–48 | 30 |

| Fase | Peor punto (draw calls) | Primitivas |
|---|---|---|
| `paz` | 298, antes de agrandar las manchas de plantas | 0,97 M |
| `noticia` | 336 (arrabal) | 0,99 M |
| `guerra` | **345** (arrabal) | 0,99 M |

Memoria de vídeo: 230 MB en Medio y 218 en Bajo. La batalla queda en 62,3 FPS y 325 draw calls, en una pasada.

La primera versión dibujaba 403 órdenes y 2,59 M de primitivas: cada pase de sombra repetía casas de 17.000 triángulos. Ahora la sombra la proyecta una silueta simple. **Quedan 5 órdenes de margen**: el resto del Cusco no puede vestirse igual sin agrupar más. No hay una medida comparable sin arte con el equipo libre.

### Con los vados del río (4.7, 2026-12-23 y 24)

`measure_cusco_around`, 1080p, Medio, versiones alternadas. En `noticia`, equipo en calma (carga 1,0–2,2) salvo en la última pasada, que acabó con carga 7,9. En `guerra`, equipo recién arrancado (carga 1,2–2,9).

| Caso | FPS | 1 % peor | Draw calls, peor punto | Memoria de vídeo |
|---|---|---|---|---|
| `noticia`, con vados | 70,8 / 70,1 | 51,4 / 51,4 | 278 | 228 MB |
| `noticia`, sin ellos | 70,3 / 67,7 | 51,4 / 48,0 | 278 | 228 MB |
| `guerra`, con vados | 71,0 / 70,9 | 52,5 / 51,4 | 280 | 228 MB |
| `guerra`, sin ellos | 70,7 / 70,9 | 51,4 / 51,9 | 280 | 228 MB |

Triángulos: 0,80 millones en `noticia` y 0,82 en `guerra`. Los vados no cuestan FPS en ninguna de las dos fases. El perfil Bajo no se midió. Se descartan las pasadas hechas con la gráfica ocupada.

### Con todos los oficios (4.7, 2026-12-23)

`measure_cusco_around`, 1080p, versión nueva y anterior alternadas con el equipo en calma (carga 1,1–1,7). Chrome abierto.

| Caso | FPS | 1 % peor | Draw calls, peor punto | Memoria de vídeo |
|---|---|---|---|---|
| Medio, `noticia`, con oficios | 71,2 / 68,2 / 70,9 | 50,8 / 48,0 / 51,4 | 278 | 228 MB |
| Medio, `noticia`, sin ellos | 71,0 / 69,9 | 50,8 / 49,2 | 275 | 227 MB |
| Medio, `guerra`, con oficios (1 pasada) | 67,6 | 47,1 | 279 | 228 MB |
| Bajo, `noticia`, con oficios (1 pasada) | 71,6 | 49,1 | 277 | 216 MB |

Triángulos: 0,79 millones. Un fotograma aislado de 51 ms en una pasada. Se descartan las pasadas hechas con otra batería de pruebas en marcha o recién terminada: 44,9 y 57,8 FPS en `noticia` y 59,0 en `guerra` con oficios, y 46,0 en `noticia` sin ellos.

### Con los tres primeros vecinos (4.7, 2026-12-22)

Mismo protocolo, carga 2,0–4,4 por otros programas abiertos.

| Caso | FPS | 1 % peor | Draw calls, peor punto |
|---|---|---|---|
| Medio, `noticia` (3 pasadas) | **61,6** (61,2–62,6) | 34–40 | 338 |
| Medio, `guerra` (1 pasada) | 60,0 | 36 | **347** |
| Bajo, `noticia` (1 pasada) | 75,2 | 43 | 338 |

Memoria de vídeo: 242 MB en Medio, 12 más. Cada persona es una sola orden más su sombra. **Medio cumple sin holgura:** vestir a los otros 25 pide antes ganar margen en el arrabal o repartir atlas entre vecinos.

### Con interiores y objetos (4.7, 2026-12-23)

`measure_cusco_around`, Medio, 1080p. Chrome abierto, sin otros programas usando la gráfica.

| Caso | FPS | 1 % peor | Draw calls, peor punto | Memoria de vídeo |
|---|---|---|---|---|
| `noticia` | 71,4 | 52,5 | 275 | 225,5 MB |
| `guerra` | 64,0 | 42,0 | 275 | 225,2 MB |

Triángulos: 0,80 y 0,83 millones. Se midió antes de unir los enseres de las salas, que desde fuera no se dibujan.

**Dentro de las salas** (`capture_objects`): entre 2 y 10 draw calls comparando la sala visible y oculta, con sus residentes incluidos. Entrar costó entre 12 y 27 ms, con otras pruebas en marcha.

### Con trueque, taller y almacén (4.7, 2026-12-23)

`measure_cusco_around`, Medio, 1080p. Chrome abierto.

| Caso | FPS | 1 % peor | Draw calls, peor punto | Memoria de vídeo |
|---|---|---|---|---|
| Versión final, `noticia` | 71,1 | 50,8 | 278 | 223 MB |
| Versión final, `guerra` | 61,6 | 45,2 | 278 | 223 MB |

Triángulos: 0,78 millones.

**Pasadas con el equipo cargado:** una batería de navegadores y otro Godot, ajenos a la medida, usaban la gráfica. Con ellos o justo después, la zona anterior dio 48,1 y 51,8 FPS, y esta, sin aligerar, 58,2, 45,5 y 68,2 en `noticia` y 54,9 en `guerra`. Esas cifras no sirven para comparar versiones: una medida exige comprobar antes qué más está en marcha.

### Con la plaza y el santuario (4.7, 2026-12-23)

`measure_cusco_around` suma un punto al pie del santuario. Chrome abierto.

| Caso | FPS | 1 % peor | Draw calls, peor punto |
|---|---|---|---|
| Medio, `noticia`, 1.ª pasada (sin el punto nuevo) | 67,0 | 48,0 | 267 |
| Medio, `noticia`, 2.ª pasada | 71,1 | 50,0 | 267 |

Triángulos: 0,78 millones. Memoria de vídeo: 218 MB. En la plaza el fotograma medio pasa de 10,0 a 14,5 ms: el suelo pisado y las piedras cubren casi toda la pantalla.

### Llegada al Cusco desde lejos (4.7, 2026-12-23)

Con ventana, 1280×720 y sin vsync: el objetivo salta de la frontera a 760 m de la ciudad, dos veces.

| Versión | Peor fotograma |
|---|---|
| Z2 | 1.248 y 1.329 ms |
| Mallas unidas en memoria | 556 y 559 ms |
| Además, repartido en fotogramas | 29 y 33 ms |

Con la plaza y el santuario puestos, en primera persona y en seis llegadas, el peor fotograma es de **29 ms**. `city_dressing_check` con ventana da 100–120 ms, con y sin esa zona: usa la cámara aérea de revisión, no la del jugador.

Sustituye a la medida de montaje de la sección siguiente, hecha sin ventana. La memoria de vídeo baja de 239 a **216 MB** en Medio, porque todos los muros comparten la misma piedra; FPS (75,0) y draw calls (258), sin cambio.

### Con los cinco barrios (4.7, 2026-12-23)

`measure_cusco_around` suma un punto en el sudoeste, el nordeste y el este: la media ya no se compara directamente con las tablas de abajo. Chrome abierto, como en la anterior.

| Caso (1 pasada) | FPS | 1 % peor | Draw calls, peor punto |
|---|---|---|---|
| Medio, `noticia` | 73,7 | 48,0 | 258 |
| Medio, `guerra` | 74,7 | 49,4 | 261 |
| Bajo, `noticia` | 88,4 | 57,8 | 261 |

Triángulos: 0,78 millones. Memoria de vídeo: **239 MB de 250** en Medio y 227 en Bajo. Hubo un fotograma aislado de 70 ms en `noticia` y otro de 96 ms en `guerra`; en las pasadas anteriores no pasaron de 24 ms.

Montar la ciudad (sin ventana, con los modelos ya cargados): 89 ms sin barrios, 563 en la primera versión y unos 310 en la entregada. Ocurre en un solo fotograma.

### Con el barrio del sudeste (4.7, 2026-12-23)

`measure_cusco_around` suma la plazuela del barrio y el tiempo medio de cada punto. Chrome estaba abierto y usa la misma gráfica: de tres pasadas en Medio `noticia` con esta versión, dos salieron bajas (69,7 y 55,8 FPS) en todos los puntos, también lejos del barrio. La tabla da la tercera; con el equipo libre está **sin repetir**.

| Caso (1 pasada) | FPS | 1 % peor | Draw calls, peor punto |
|---|---|---|---|
| Medio, `noticia` | 82,5 | 52,5 | 216 |
| Medio, `guerra` | 82,9 | 49,1 | 216 |
| Bajo, `noticia` | 96,6 | 59,8 | 216 |

Triángulos: 0,78 millones, igual que antes. Memoria de vídeo: 233 MB en Medio y 221 en Bajo.

| Dentro del barrio, tiempo de gráfica | ms por imagen |
|---|---|
| Sin el barrio | 10,0 |
| Primera versión | 16,1 |
| Versión entregada | 12,0–13,7 |

El arrabal sigue siendo el punto más caro: 16,1 ms de gráfica.

### Con los 28 vecinos (4.7, 2026-12-22)

Mismo protocolo, carga 3,7–7,1 por otros programas abiertos.

| Caso | FPS | 1 % peor | Draw calls, peor punto |
|---|---|---|---|
| Medio, `noticia` (3 pasadas) | **85,9** (82,3–89,0) | 49–51 | 172 |
| Medio, `guerra` (1 pasada) | 76,2 | 44 | 164 |
| Bajo, `noticia` (1 pasada) | 102,2 | 54 | 172 |

Memoria de vídeo: 230 MB en Medio y 218 en Bajo. De dónde sale el margen:

| Cambio | Efecto |
|---|---|
| Los sectores lejanos y el campamento también se fusionan; sombra en dos tramos y no cuatro | 351 → 165 draw calls en el arrabal |
| Terrain3D ya no dibuja la llanura de fuera de la región | 4,7 ms menos de 22 por imagen |
| Reflejo del cielo a 128 y no 256 | 29 MB menos |
| Atlas de 1024 y no 2048 | un cuarto por persona |

Comparadas 48 vistas, 32 sin la llanura y 16 con el cielo a 128, desde cimas, bordes, el arrabal y el río: a ojo no cambia nada. Los vecinos cuestan 0,2 ms de GPU con ocho a la vista. El terreno sigue siendo lo más caro.

### Con el relieve de los vecinos (4.7, 2026-12-24)

Plaza a las 10:00, 1280×720, 24 vecinos con modelo a la vez delante de la cámara. Mediana de tres pasadas alternas.

| Medida | Antes | Después |
|---|---|---|
| ms por imagen | **12,7** (12,3–12,8) | **13,4** (13,0–14,1) |
| Draw calls | 228 | 228 |
| Memoria de texturas | 114 MB | 134 MB |

No se ha repetido `measure_cusco_around` a 1080p con este cambio.

### La llacta vestida, a 1080p real (4.7, 2026-12-24)

Perfil Medio, 1920×1080 pintados por dentro, seis puntos de la llacta y ocho direcciones en cada uno. Pasadas alternas del antes (`main`) y el después, con otro programa usando la gráfica a ratos.

| Medida | Antes | Después | Límite |
|---|---|---|---|
| FPS, versión final (2 pasadas) | 65,5 / 84,0 | **63,0 / 63,5** | ≥ 60 |
| 1 % peor | 43,8 / 67,5 | 50,0 / 48,0 | — |
| Draw calls, peor punto | 173 | 217 | ≤ 350 |
| Triángulos, peor punto | 0,51 M | 0,75 M | ≤ 1,2 M |
| Memoria de vídeo | **267,6 MB** | **244,5 MB** | ≤ 250 MB |

Sin el centro opaco de la plaza daba 51,5–57,6 FPS en tres pasadas. La llacta cumple con poco margen: visto desde la plaza, el terreno se lleva unos 11 ms de los 18 que costaba cada imagen antes de ese arreglo.

Al medir el Cusco con el mismo método salieron 43,3 FPS: la sección siguiente lo corrige.

### El Cusco, a 1080p real (4.7, 2026-12-26)

`measure_cusco_around` pinta ahora a 1920×1080 por dentro: once puntos y ocho direcciones. Equipo en calma, carga del sistema entre 1 y 2.

| Caso | Antes | Después | 1 % peor | Límite |
|---|---|---|---|---|
| Cusco, Medio, `noticia` | 47,5 | **67,9** | 54,9 | ≥ 60 |
| Cusco, Medio, `guerra` | — | 67,4 | 53,3 | ≥ 60 |
| Cusco, Bajo, `noticia` | — | 78,5 | 60,0 | ≥ 30 |
| Batalla, Medio | — | 84,8 | 80,0 | ≥ 60 |
| Llacta, Medio (2 pasadas) | 63,0 / 63,5 | 74,8 / 74,6 | 60,0 | ≥ 60 |

La primera fila es una pasada de la versión final. Las demás se midieron justo antes de recuperar las versiones lejanas del ichu, que solo quitan trabajo.

En `noticia`: 292 draw calls de 350, 0,97 millones de triángulos de 1,2 y 239 MB de 250.

**Puntos más justos:** el arrabal (16,9 ms, 59 FPS) y el nordeste (16,8 ms). La media cumple; esos dos sitios se quedan a un paso.

Coste en la gráfica desde el arrabal, el nordeste y el sudeste, comparado por parejas en la misma vista (margen de error de unos 0,8 ms):

| Cambio | Ahorro por imagen |
|---|---|
| Sombreador del terreno | 2,1–3,2 ms |
| Ichu con una sola lectura de textura | 0,9–1,4 ms |
| Ichu con una sola cara por hoja | 1,3–1,5 ms en el arrabal |

**Las cifras «1080p» de las secciones anteriores no son comparables con estas:** se tomaron sin anotar el tamaño real de la ventana.

### La quebrada vestida, a 1080p real (4.7, 2026-12-26)

Ocho puntos y ocho direcciones, con una copia de `measure_cusco_around` colocada en S4. Dos pasadas por perfil, alternas. **Otro programa ocupaba el procesador** (carga del sistema entre 4 y 13), así que los FPS son un mínimo y no sirven para comparar Medio con Bajo.

| Medida | Medio | Bajo | Límite |
|---|---|---|---|
| FPS de media | 74,0 / 65,3 | 59,4 / 58,6 | ≥ 60 / ≥ 30 |
| 1 % peor | 55,4 / 47,1 | 37,3 / 33,1 | — |
| Draw calls, peor punto | 167 | 167 | ≤ 180 (ficha de S4) |
| Triángulos, peor punto | 0,76 M | 0,71 M | ≤ 1,2 M |
| Memoria de vídeo | 223,5 MB | 208,8 MB | ≤ 250 MB |

**Tirón al llegar**, andando desde 1.500 m a 40 m/s y sin otra carga: 26,1 y 25,8 ms en el peor fotograma. Montar las rocas de una vez costaba 131 ms; en la maqueta eran 23. Ahora se montan por partes y la colisión de cada modelo sale de 42 puntos en vez de `create_convex_shape`.

### El paso vestido, a 1080p real (4.7, 2026-12-26)

Mismo método que en la quebrada, con ocho puntos de S5 y el equipo sin otra carga. Dos pasadas en Medio y una en Bajo.

| Medida | Medio | Bajo | Límite |
|---|---|---|---|
| FPS de media | 67,4 / 67,1 | 76,1 | ≥ 60 / ≥ 30 |
| 1 % peor | 47,1 / 48,3 | 48,0 | — |
| Draw calls, peor punto | 150 | 150 | ≤ 150 (ficha de S5) |
| Triángulos, peor punto | 0,59 M | 0,59 M | ≤ 1,2 M |
| Memoria de vídeo | 227,8 MB | 213,0 MB | ≤ 250 MB |

**Tirón al llegar**, andando desde 1.500 m a 40 m/s: 28,3 ms en el peor fotograma. **Las draw calls quedan justo en el límite:** lo que se añada al paso, gente incluida, obliga a quitar algo o a revisar la ficha.

**Aparecer de golpe dentro del sector**, como al cargar una partida guardada allí, lo monta de una vez: cerca de 1 s en el primer fotograma, medido sin ventana y con el equipo cargado.

### La quebrada con el corral de altura, a 1080p real (4.7, 2026-12-26)

Ocho puntos, tres de ellos en el corral, con el equipo libre. Una pasada por perfil. Los puntos no son los mismos que en la medida anterior de la quebrada.

| Medida | Medio | Bajo | Límite |
|---|---|---|---|
| FPS de media | 64,0 | 72,3 | ≥ 60 / ≥ 30 |
| 1 % peor | 48,0 | 52,5 | — |
| Draw calls, peor punto | 175 | 177 | ≤ 180 (ficha de S4) |
| Triángulos, peor punto | 0,80 M | 0,80 M | ≤ 1,2 M |
| Memoria de vídeo | 228,2 MB | 213,4 MB | ≤ 250 MB |

**Tirón al llegar**, a 40 m/s: 32,0 ms en el peor fotograma. **Quedan tres draw calls de margen:** poner animales o gente en la quebrada obliga a quitar algo o a revisar la ficha.

### El caserío del camino, a 1080p real (4.7, 2026-12-26)

Cuatro puntos de S7, girando la vista entera en cada uno. Una pasada por perfil, con el Cusco aún cargado a lo lejos, que es el peor caso.

| Medida | Medio | Bajo | Límite |
|---|---|---|---|
| FPS de media | 71,0 | 84,3 | ≥ 60 / ≥ 30 |
| 1 % peor | 55,4 | 66,7 | — |
| Draw calls, peor punto | 219 | 219 | ≤ 220 (ficha de S7) |
| Triángulos, peor punto | 0,73 M | 0,73 M | ≤ 1,2 M |
| Memoria de vídeo | 247 MB | 232 MB | ≤ 250 MB |

De las 219, unas 94 son del Cusco y unas 14 de la llacta; el caserío pone unas 40. El sitio vacío ya gastaba 189. **No queda margen para gente** sin recortar antes lo que el Cusco dibuja a más de un kilómetro. En la quebrada y la llacta no suben las draw calls por tener el caserío cargado.

### Una batalla en el arrabal, a 1080p real (4.3.1, 2026-12-26)

Ocho chancas y seis vecinos con modelo, animación, sombra y porra, peleando alrededor del jugador. Ocho direcciones por punto; mediana de tres o cuatro pasadas, solo las que se midieron sin otro programa en la gráfica. Entre pasadas la media varía 0,3 FPS como mucho.

| Punto | Caso | Medio: FPS | 1 % peor | Peor dirección | Gráfica | Bajo: FPS |
|---|---|---|---|---|---|---|
| Entrada del oeste | Sin batalla | 63,3 | 55,4 | 57,7 | 14,9 ms | 72,5 |
| Entrada del oeste | **Batalla** | **60,5** | 55,4 | 55,7 | 15,7 ms | **68,5** |
| Entrada del oeste | Batalla, vecinos a cubierto | 60,9 | 55,4 | 56,1 | 15,5 ms | 69,4 |
| Entre las casas | Sin batalla | 65,2 | 55,4 | 58,9 | 14,5 ms | 74,5 |
| Entre las casas | **Batalla** | **60,9** | 51,4 | 54,4 | 15,6 ms | **69,0** |
| Entre las casas | Batalla, vecinos a cubierto | 61,6 | 54,2 | 55,4 | 15,3 ms | 69,9 |

| Medida, peor caso en Medio | Batalla | Con mallas simplificadas | Límite |
|---|---|---|---|
| Draw calls | 291 | 291 | 350 |
| Triángulos | 1,71 M | 1,55 M | 1,8 M, solo en batalla |
| Memoria de vídeo | 246 MB | 246 MB | 250 MB |

- **La media cumple sin margen.** En la peor dirección baja a 54–56 FPS; sin batalla ya bajaba a 58–59.
- **Con el mapa en pantalla (2026-12-27, Medio, tres pasadas):** 59,9 FPS en la entrada y 60,6 entre las casas; sin mapa, 60,4 y 60,7. Cuesta unos 0,1 ms de GPU y hasta 24 draw calls (314 de 350). La entrada queda una décima bajo el objetivo: falta ganar margen. La memoria de vídeo es de 249 MB, con mapa y sin él.
- **Con el relieve de los personajes a 512 (2026-12-30, Medio):** la memoria de vídeo baja de 249 a **235 MB** en el peor punto. El tiempo de GPU no cambia (15,7–15,8 ms).
- **Los triángulos pasan de los 1,2 M generales.** El responsable admitió el 2026-12-26 hasta 1,8 M solo durante la batalla. Sin batalla ya hay 0,98 M y cada combatiente suma unos 50.000, contando su sombra. Simplificar las mallas (`lod_bias` 0,2, una pasada) gana menos de 1 FPS: no son lo que frena.
- **Poner a cubierto a los vecinos ahorra 0,2–0,3 ms**, no lo que se esperaba.
- Los guerreros chancas llevan modelos de vecino, porque los suyos no existen. No se han medido heridos, sonido ni HUD de batalla.

### El arrabal con las cuatro entradas y la chacra (4.3.2, 2026-12-27)

La misma prueba de 4.3.1, con el mapa redondo en pantalla y sin otro programa en la gráfica. Medio: mediana de cuatro pasadas. Bajo: una sola pasada.

| Punto | Medio: FPS | Antes, con mapa | 1 % peor | Peor dirección | Gráfica | Bajo: FPS |
|---|---|---|---|---|---|---|
| Batalla, entrada del oeste | 60,3 | 59,9 | 53,3 | 53,7 | 15,8 ms | 66,1 |
| Batalla, entre las casas | **59,9** | 60,6 | 51,5 | 53,6 | 15,8 ms | 67,8 |

- **No se cumplen los 60 FPS entre las casas, por una décima**, y `measure_arrabal_battle` sale con código 1. La entrada sube 0,4 y las casas bajan 0,7 respecto a la medida anterior.
- Peor caso en batalla: 314 draw calls de 350, 1,71 M de triángulos de 1,8 M y **249,2 MB de vídeo de 250**. Como antes de este cambio.
- Todo el Cusco en guerra, sin batalla (`measure_cusco_around --phase=guerra`, una pasada): 67,2 FPS, 323 draw calls, 0,94 M de triángulos y 244 MB.
- El margen se gana dentro del bloque 4.3, según la decisión del responsable del 2026-12-27.

### El discurso en la plaza del arrabal (4.3.7b, 2026-12-30)

Corro de trece vecinos, Cusi Yupanqui y tres capitanes, visto desde dentro a 1080p, en Medio, con el mapa. **Había otros programas usando la gráfica:** los FPS son orientativos; los triángulos y los draw calls, no.

| Caso | Triángulos, peor dirección | Gráfica, mirando al corro |
|---|---|---|
| Antes de simplificar | 1,32 M | — |
| Con `lod_bias` 0,35 en los vecinos | **1,08 M** de 1,2 M | 20,0 ms |
| Lo mismo, sin los tres capitanes | — | 20,1 ms |
| La plaza sin nadie | 0,84 M | 15,7 ms |

- La columna de la gráfica es la mediana de ocho pasadas alternas en la misma vista.
- **No se cumplen los 60 FPS:** con 20 ms son unos 50. El responsable lo aceptó el 2026-12-30, solo para el discurso. La plaza vacía ya está en el límite y el corro añade unos 4 ms.
- Draw calls: 271 de 350. En Bajo, 52 FPS en la peor dirección, sobre 30.
- Falta repetirla con la gráfica libre.
