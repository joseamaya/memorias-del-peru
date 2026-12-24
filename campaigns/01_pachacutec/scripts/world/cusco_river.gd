class_name CuscoRiver
extends RefCounted
## Pasos del río a su paso por el Cusco, en coordenadas de S1. Los comparten el
## dibujo, la colisión, el navmesh y la altura de los vecinos, que solo cruzan por
## las piedras. El jugador puede vadear por donde quiera. Reconstrucción (R): PCH-059.

## Tramo con agua dentro del sector: el río acaba en x = 0.
const FROM_X: float = -175.0
const TO_X: float = 0.0
## Caminos que cruzan el río: ahí va un vado ancho.
const ROADS: Array[String] = [
	"res://campaigns/01_pachacutec/data/routes/r1_camino_principal.tres",
	"res://campaigns/01_pachacutec/data/routes/r3_ruta_del_rio.tres",
]
const ROAD_HALF: float = 2.4
## Pasaderas de la calle del arrabal, sin camino dibujado: por ahí cruza quien va
## a la plaza. Más al este, en x = -56, había rodeos de 64 m.
const STEPS_X: float = -88.0
const STEPS_HALF: float = 1.0
## Medio ancho que no se pisa fuera de los pasos: agua y cuerpo de quien pasa.
const CLOSED_HALF: float = 5.0
## Lo que el navmesh estrecha cada paso, para que nadie corte la esquina.
const GATE_INSET: float = 0.35
## Medio largo de un paso, de orilla a orilla, y lo que sube en cada extremo.
const LENGTH_HALF: float = 5.8
const RAMP: float = 1.2
## Altura de la cara de las piedras sobre el fondo.
const LIFT: float = 0.34
const STRIP_STEP: float = 8.0
## Lo que se cierra más allá de la punta, para que nadie la bordee mojándose.
const END_MARGIN: float = 2.5


## Eje del río en coordenadas del sector.
static func axis_at(x: float) -> Vector2:
	var center: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
	return Vector2(x, CampaignRegion.river_axis_z(center.x + x) - center.z)


## Dirección del agua, hacia el este.
static func heading(x: float) -> Vector2:
	return axis_at(x - 0.5).direction_to(axis_at(x + 0.5))


## Pasos de oeste a este: x, z y medio ancho.
static func fords() -> Array[Vector3]:
	var center: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
	var result: Array[Vector3] = []
	for path: String in ROADS:
		var points: PackedVector3Array = (load(path) as CampaignRoute).points
		for index: int in range(points.size() - 1):
			var from: Vector2 = Vector2(points[index].x - center.x, points[index].z - center.z)
			var to: Vector2 = Vector2(
				points[index + 1].x - center.x, points[index + 1].z - center.z
			)
			var at: float = _crossing(from, to)
			if at >= FROM_X and at <= TO_X:
				var spot: Vector2 = axis_at(at)
				result.append(Vector3(spot.x, spot.y, ROAD_HALF))
	var steps: Vector2 = axis_at(STEPS_X)
	result.append(Vector3(steps.x, steps.y, STEPS_HALF))
	result.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	return result


## Lo que las piedras levantan a quien pasa por [param at], o 0 fuera de un paso.
static func lift_at(at: Vector2, passes: Array[Vector3]) -> float:
	for ford: Vector3 in passes:
		var away: Vector2 = at - Vector2(ford.x, ford.y)
		if absf(away.x) > LENGTH_HALF * 2.0 or absf(away.y) > LENGTH_HALF * 2.0:
			continue
		var along: Vector2 = heading(ford.x)
		if absf(away.dot(along)) > ford.z + 0.3:
			continue
		var across: float = absf(away.dot(along.orthogonal()))
		return LIFT * (1.0 - smoothstep(LENGTH_HALF - RAMP, LENGTH_HALF, across))
	return 0.0


## Si [param at] cae en el agua, fuera de los pasos.
static func is_wet(at: Vector2, half_width: float, passes: Array[Vector3]) -> bool:
	if at.x < FROM_X or at.x > TO_X:
		return false
	if absf((at - axis_at(at.x)).dot(heading(at.x).orthogonal())) > half_width:
		return false
	for ford: Vector3 in passes:
		if absf((at - Vector2(ford.x, ford.y)).dot(heading(ford.x))) <= ford.z + 0.3:
			return false
	return true


## Tramos cerrados al paso, entre vados, para recortar del navmesh.
static func footprints(origin: Vector3) -> Array[PackedVector3Array]:
	var result: Array[PackedVector3Array] = []
	var start: float = FROM_X
	for ford: Vector3 in fords():
		var half: float = (ford.z - GATE_INSET) * heading(ford.x).x
		_close(result, origin, start, ford.x - half)
		start = ford.x + half
	_close(result, origin, start, TO_X + END_MARGIN)
	return result


static func _close(
	result: Array[PackedVector3Array], origin: Vector3, from: float, to: float
) -> void:
	if to - from < 0.1:
		return
	var pieces: int = ceili((to - from) / STRIP_STEP)
	for piece: int in pieces:
		var strip: PackedVector3Array = PackedVector3Array()
		var near: float = lerpf(from, to, float(piece) / float(pieces))
		var far: float = lerpf(from, to, float(piece + 1) / float(pieces))
		for corner: Vector2 in [
			_bank(near, 1.0), _bank(far, 1.0), _bank(far, -1.0), _bank(near, -1.0)
		]:
			strip.append(origin + Vector3(corner.x, 0.0, corner.y))
		result.append(strip)


static func _bank(x: float, side: float) -> Vector2:
	return axis_at(x) + heading(x).orthogonal() * CLOSED_HALF * side


## x donde el tramo corta el eje del río, o infinito si no lo corta.
static func _crossing(from: Vector2, to: Vector2) -> float:
	var low: float = 0.0
	var high: float = 1.0
	var side: float = signf(from.y - axis_at(from.x).y)
	if side == signf(to.y - axis_at(to.x).y):
		return INF
	for _step: int in 24:
		var middle: float = (low + high) * 0.5
		var spot: Vector2 = from.lerp(to, middle)
		if signf(spot.y - axis_at(spot.x).y) == side:
			low = middle
		else:
			high = middle
	return lerpf(from.x, to.x, low)
