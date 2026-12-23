# Licencias de texturas

Toda textura de `shared_assets/textures/` se registra aquí con autor, origen, licencia y fecha de descarga. El proyecto exige licencia compatible con uso comercial y sin addons ([AGENTS.md](../../AGENTS.md) §5).

Las dos imágenes del juego son tiras verticales de 9 capas de 1024 × 1024 que Godot importa como `Texture2DArray` (ADR-0014, histórico; registro en la [bitácora](../../docs/bitacora.md)):

- `superficies_detalle.webp`: color de detalle **relativo a su media** (en lineal, × 0,5) en RGB y rugosidad en alfa. El color final lo pone la paleta del juego; la textura solo aporta la variación.
- `superficies_normal.webp`: normales en convención OpenGL.

| Capa | Uso en el juego | Textura | Autor | Origen | Licencia | Añadido |
|---|---|---|---|---|---|---|
| 0 Piedra | Muros de casas y terrazas, rampas | Rock Surface | Amal Kumar | https://polyhaven.com/a/rock_surface | CC0 1.0 | 2026-11-11 |
| 1 Barro | Barro de las juntas y enlucidos | Clay Plaster | Amal Kumar | https://polyhaven.com/a/clay_plaster | CC0 1.0 | 2026-11-11 |
| 2 Paja | Techos de ichu | Thatch Roof Angled | Rob Tuytel, Dimitrios Savva | https://polyhaven.com/a/thatch_roof_angled | CC0 1.0 | 2026-11-11 |
| 3 Madera | Postes, telar, leña, corteza de queñua | Rough Wood | Rob Tuytel | https://polyhaven.com/a/rough_wood | CC0 1.0 | 2026-11-11 |
| 4 Tejido | Ropa de lana y cuerdas | Fabric 031 («large weave wool») | ambientCG | https://ambientcg.com/view?id=Fabric031 | CC0 1.0 | 2026-11-12 (sustituye a Hessian 230 de Poly Haven, que hacía parecer la ropa un saco) |
| 5 Hierba | Pasto seco del terreno | Grass Ground | Charlotte Baglioni | https://polyhaven.com/a/grass_ground | CC0 1.0 | 2026-11-11 |
| 6 Tierra | Plaza y caminos | Brown Mud Dry | Rob Tuytel | https://polyhaven.com/a/brown_mud_dry | CC0 1.0 | 2026-11-11 |
| 7 Roca | Laderas, cresta y juntas de piedra seca | Rock Face 03 | Dario Barresi, Rico Cilliers | https://polyhaven.com/a/rock_face_03 | CC0 1.0 | 2026-11-11 |
| 8 Suelo de cultivo | Tierra con surcos de las terrazas | Farm Soil | Amal Kumar | https://polyhaven.com/a/farm_soil | CC0 1.0 | 2026-11-11 |

Los originales (mapas *Diffuse*, *nor_gl* y *Rough* a 1K, JPG) se descargaron de la API pública de Poly Haven el 2026-11-11, con permiso del responsable del proyecto, y **no se versionan**. Se procesaron con Python (Pillow y NumPy):

1. Paso a lineal del mapa de color, división por su color medio y × 0,5, recortado a [0, 1].
2. Rugosidad en el canal alfa.
3. Unión de las 9 capas en una tira y guardado en WebP con calidad 92 (alfa 95), para que el repositorio no cargue 47 MB de PNG.

La capa 4 se sustituyó el 2026-11-12 (ADR-0020, histórico; registro en la [bitácora](../../docs/bitacora.md)) por Fabric031 de ambientCG, descargada con permiso del responsable del proyecto (paquete *2K-JPG*, SHA-256 `64c3fb14…82f9`, no se versiona). Licencia CC0 1.0 según https://docs.ambientcg.com/license/. Se procesó con la misma receta, reduciendo los mapas *Color*, *Roughness* y *NormalGL* a 1024 × 1024.

`terreno_hierba*.webp` y `terreno_roca*.webp` (2026-12-22) derivan de las capas 5 y 7, CC0 1.0. Las genera `tools/build_terrain_textures.py`: color teñido con la altura en alfa y normal con la rugosidad en alfa, el formato que pide Terrain3D.

## Criterios

- Se prefieren obras propias, CC0 o de dominio público. Poly Haven publica todo su catálogo en CC0.
- Las texturas son genéricas (piedra, barro, paja, madera, tejido, suelos). No representan objetos históricos concretos ni sustituyen a la paleta, que sigue las fichas del registro histórico.
- Cada archivo importado por Godot conserva su `.import` versionado.
