# Guía visual — campaña 01

**Estado:** propuesta en revisión, con el arrabal como piloto · **Dirección elegida por el responsable (2026-12-22):** realismo sencillo.

Piedra, barro, paja y tierra con textura de verdad, formas simples y mucha luz. El responsable aprueba sobre imagen; nada de esto se extiende a otros sitios hasta entonces.

## Materiales

| Material | Color base (sRGB) | Dónde |
|---|---|---|
| Piedra | grises pardos, 0,40–0,52 | muros, pircas, zócalos |
| Barro | 0,55 / 0,43 / 0,31 | enlucidos y juntas |
| Paja | 0,49–0,68, ocre apagado | techos |
| Hierba seca | 0,43 / 0,41 / 0,28 | terreno llano |
| Roca | 0,45 / 0,41 / 0,36 | pendientes |
| Tierra pisada | 0,45 / 0,36 / 0,26 | plazas y caminos |

Todas salen de las mismas texturas CC0 ([licencias](../../../shared_assets/textures/LICENSE.md)) y las reparte `SurfaceMaterials`.

## Presupuesto por pieza

| Pieza | Triángulos | Regla |
|---|---|---|
| Casa | 15 000–20 000 | una malla y un material; la sombra la da una silueta simple |
| Mata de ichu | 260–340 | repetida, sin sombra, hasta 52 m |
| Queñua | 2 650 | repetida |
| Piedra de pirca | menos de 60 | repetida por tramos de 24 m |

## Lo que no se hace

1. Bordes rectos entre camino y hierba.
2. Colores saturados o blancos puros en piedra, paja o plantas.
3. Un modelo que cambie la huella, la colisión o el paso de lo ya jugable.

## Piloto: antes y después

Mismo sitio y misma hora; a la izquierda, la maqueta.

| Hora | Imagen |
|---|---|
| 7:30 | [mañana](img/piloto_arrabal/manana.jpg) |
| 12:00 | [mediodía](img/piloto_arrabal/mediodia.jpg) |
| 17:00 | [tarde](img/piloto_arrabal/tarde.jpg) |

Se repiten con `tests/scenes/capture_arrabal.tscn`. **Fuera del piloto:** personajes, interiores, fosos, la pila del agua y el resto del Cusco, que siguen en maqueta.
