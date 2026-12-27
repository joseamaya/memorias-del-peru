class_name ValleyFloor
extends RefCounted
## Suelo donde se asientan los pueblos, que en la época estaban en terrazas bajas y
## laderas suaves (PCH-060). Reconstrucción (R).
##
## En el Cusco apaga las lomas del relieve, deja el río en un cauce tendido y sube
## suave hacia los lados. En la llacta abre un rellano ancho en la ladera,
## y bajo los refugios de altura, uno del tamaño de la cabaña.

const CITY: Vector2 = Vector2(1200.0, 400.0)
## Llano hasta aquí; desde [constant EDGE] el relieve es el de siempre. Carmenca,
## con su mirador y su batalla, queda fuera.
const FULL: float = 190.0
const EDGE: float = 345.0
## Parte de las lomas y del cauce que se conserva dentro.
const HILLS_KEPT: float = 0.2
const CHANNEL_KEPT: float = 0.4
## Lo que sube el valle al alejarse del río.
const TILT: float = 0.04
const TILT_FROM: float = 15.0
const TOWN: Vector2 = Vector2(300.0, 0.0)
const TOWN_FULL: float = 75.0
## Ancho a propósito: con un borde corto, la ladera de alrededor pasaba de 45°.
const TOWN_EDGE: float = 360.0
const TOWN_HEIGHT: float = 3612.0
## Caída del rellano hacia el este, valle abajo.
const TOWN_FALL: float = 0.12
## Rellanos pequeños, del tamaño de lo que se asienta en ellos: refugio de la
## quebrada, refugio del paso, poza del salto de agua, suelo de la cueva y corral de
## altura, que conserva la mitad de la cuesta.
const SHELVES: Array[Vector2] = [
	Vector2(-680.0, 405.0), Vector2(-1298.0, 112.0), Vector2(-688.0, 274.0), Vector2(-813.0, 294.0),
	Vector2(-678.5, 452.0)
]
const SHELF_HEIGHTS: Array[float] = [3978.1, 4088.4, 3885.0, 3949.0, 3992.8]
## Lo que cae el suelo por metro hacia el este y hacia el sur.
const SHELF_FALLS: Array[Vector2] = [
	Vector2(-0.040, 0.155), Vector2(-0.02, -0.02), Vector2.ZERO, Vector2(-0.05, 0.02),
	Vector2(-0.12, 0.10)
]
const SHELF_FULL: float = 6.0
## Dónde acaba cada rellano. En el paso es más ancho: con 30 m el suelo atravesaba
## la nieve de al lado. En la quebrada, más ancho dejaba un corte alrededor. En la
## poza y la cueva el corte se busca: es la pared de roca.
const SHELF_EDGES: Array[float] = [30.0, 60.0, 17.0, 15.0, 17.0]


## Cuánto manda el fondo del valle en ese punto del mundo, de 0 a 1.
static func city_share(x: float, z: float) -> float:
	return 1.0 - smoothstep(FULL, EDGE, Vector2(x, z).distance_to(CITY))


## Lo que cambia la altura en un punto a [param river] metros del río, donde el
## relieve tiene lomas de [param hills] y un cauce de [param channel].
static func change_at(x: float, z: float, river: float, hills: float, channel: float) -> float:
	var share: float = city_share(x, z)
	if share <= 0.0:
		return 0.0
	var rise: float = maxf(river - TILT_FROM, 0.0) * TILT
	return share * (rise - hills * (1.0 - HILLS_KEPT) - channel * (1.0 - CHANNEL_KEPT))


## La altura [param relief] ya con el rellano de la llacta.
static func settle_town(x: float, z: float, relief: float) -> float:
	var away: float = Vector2(x, z).distance_to(TOWN)
	if away >= TOWN_EDGE:
		return relief
	var shelf: float = TOWN_HEIGHT - (x - TOWN.x) * TOWN_FALL
	return lerpf(shelf, relief, smoothstep(TOWN_FULL, TOWN_EDGE, away))


## La altura [param relief] ya con los rellanos pequeños.
static func settle_shelves(x: float, z: float, relief: float) -> float:
	for index: int in SHELVES.size():
		var offset: Vector2 = Vector2(x, z) - SHELVES[index]
		var away: float = offset.length()
		if away < SHELF_EDGES[index]:
			var shelf: float = SHELF_HEIGHTS[index] + offset.dot(SHELF_FALLS[index])
			return lerpf(shelf, relief, smoothstep(SHELF_FULL, SHELF_EDGES[index], away))
	return relief
