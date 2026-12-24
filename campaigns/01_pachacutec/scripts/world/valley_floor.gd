class_name ValleyFloor
extends RefCounted
## Fondo de valle donde se asienta el Cusco: apaga las lomas del relieve, deja el
## río en un cauce tendido y sube suave hacia los lados. Los pueblos de la época
## estaban en terrazas bajas y laderas suaves (PCH-060). Reconstrucción (R).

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
