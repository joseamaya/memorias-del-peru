class_name CuscoCanal
extends RefCounted
## Trazado de la acequia del Cusco y de sus pasos, en coordenadas de S1. Lo
## comparten el dibujo del canal y el navmesh: los vecinos solo la cruzan por las
## losas. Reconstrucción (R): PCH-054.

## Eje del canal: va por el corredor entre la plaza y la fila de casas de z = 45.
const AXIS: Array[Vector2] = [
	Vector2(-140.0, 30.0),
	Vector2(-80.0, 34.0),
	Vector2(0.0, 36.0),
	Vector2(80.0, 34.0),
	Vector2(140.0, 30.0),
]
## De la plaza al pie de la escalinata.
const SANCTUARY_PATH: Array[Vector2] = [Vector2(0.0, 20.0), Vector2(0.0, 44.0), Vector2(0.0, 66.5)]
## Pasos de losa sin camino dibujado: por donde cruzan los vecinos del oeste y
## del este. Sin ellos daban rodeos de hasta 90 m.
const STEPS: Array[Vector2] = [Vector2(-80.0, 34.0), Vector2(74.0, 34.15)]
## Medio ancho que no se pisa: agua, bordes de piedra y el cuerpo de quien pasa.
const CLOSED_HALF: float = 1.2
## Medio ancho libre en cada paso, dentro de sus losas.
const GATE_HALF: float = 1.0


## Caminos que se dibujan en la ciudad.
static func trails() -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	var center: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
	var origin: Vector2 = Vector2(center.x, center.z)
	for path: String in CampaignRoutes.ROUTE_PATHS:
		var flat: PackedVector2Array = PackedVector2Array()
		for point: Vector3 in (load(path) as CampaignRoute).points:
			flat.append(Vector2(point.x, point.z) - origin)
		result.append(flat)
	for layout: NeighborhoodLayout in NeighborhoodLayout.all():
		result.append_array(layout.trails)
	result.append(PackedVector2Array(SANCTUARY_PATH))
	return result


## Puntos con losas: donde un camino cruza el canal, y los pasos sueltos.
static func crossings() -> Array[Vector2]:
	var result: Array[Vector2] = STEPS.duplicate()
	for trail: PackedVector2Array in trails():
		for index: int in range(trail.size() - 1):
			for part: int in range(AXIS.size() - 1):
				var hit: Variant = Geometry2D.segment_intersects_segment(
					trail[index], trail[index + 1], AXIS[part], AXIS[part + 1]
				)
				if hit != null:
					var at: Vector2 = hit
					if not result.has(at):
						result.append(at)
	return result


## Dirección del canal en el tramo más cercano a [param at].
static func heading(at: Vector2) -> Vector2:
	var nearest: float = INF
	var result: Vector2 = Vector2.RIGHT
	for part: int in range(AXIS.size() - 1):
		var close: Vector2 = Geometry2D.get_closest_point_to_segment(at, AXIS[part], AXIS[part + 1])
		if close.distance_to(at) < nearest:
			nearest = close.distance_to(at)
			result = AXIS[part].direction_to(AXIS[part + 1])
	return result


## Si [param at] cae en el agua o en sus bordes, fuera de los pasos.
static func is_wet(at: Vector2, half_width: float, gates: Array[Vector2]) -> bool:
	for gate: Vector2 in gates:
		if at.distance_to(gate) < PlazaArt.BRIDGE_HALF:
			return false
	for part: int in range(AXIS.size() - 1):
		var close: Vector2 = Geometry2D.get_closest_point_to_segment(at, AXIS[part], AXIS[part + 1])
		if close.distance_to(at) < half_width:
			return true
	return false


## Tramos cerrados al paso, entre losas, para recortar del navmesh.
static func footprints(origin: Vector3) -> Array[PackedVector3Array]:
	var result: Array[PackedVector3Array] = []
	var gates: Array[Vector2] = crossings()
	for part: int in range(AXIS.size() - 1):
		var from: Vector2 = AXIS[part]
		var along: Vector2 = from.direction_to(AXIS[part + 1])
		var length: float = from.distance_to(AXIS[part + 1])
		var stops: Array[float] = []
		for gate: Vector2 in gates:
			var at: float = (gate - from).dot(along)
			if at > -GATE_HALF and at < length + GATE_HALF:
				stops.append(at)
		stops.sort()
		stops.append(length + GATE_HALF * 2.0)
		# Los extremos se cierran un poco más allá del agua.
		var last: float = length + (GATE_HALF if part == AXIS.size() - 2 else 0.0)
		var start: float = -GATE_HALF if part == 0 else 0.0
		for stop: float in stops:
			var end: float = minf(stop - GATE_HALF, last)
			if end - start > 0.1:
				result.append(_strip(origin, from + along * start, from + along * end))
			start = maxf(start, stop + GATE_HALF)
	return result


static func _strip(origin: Vector3, from: Vector2, to: Vector2) -> PackedVector3Array:
	var side: Vector2 = from.direction_to(to).orthogonal() * CLOSED_HALF
	var strip: PackedVector3Array = PackedVector3Array()
	for corner: Vector2 in [from + side, to + side, to - side, from - side]:
		strip.append(origin + Vector3(corner.x, 0.0, corner.y))
	return strip
