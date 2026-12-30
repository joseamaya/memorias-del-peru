class_name ChancaPosts
extends RefCounted
## Puestos de la oleada chanca alrededor del centro del campamento.
##
## El anillo base de 1,6–2,3 m cae dentro de la tienda del jefe, cuyo borde
## está a 1,62 m: sin resolver los puestos contra las tiendas,
## media oleada apunta dentro del cono. La búsqueda conserva el ángulo de cada
## hueco y prueba radios y giros hasta encontrar un punto libre y separado.

## Radio del cuerpo del chanca; debe coincidir con `ChancaWarrior.BODY_RADIUS`.
const BODY_RADIUS: float = 0.42
const POST_RADIUS: float = 1.6
const POST_SCALE_STEP: float = 0.35
## Separación mínima entre dos puestos y margen libre con las tiendas. El
## cuerpo mide 0,84 m de diámetro; el puesto de parada queda a 0,1 m del
## objetivo y el margen incluye el cuerpo para que no se pegue al cono.
const GAP: float = 0.9
const STOP_DISTANCE: float = 0.1
const CLEARANCE: float = BODY_RADIUS + STOP_DISTANCE + 0.15
## Búsqueda de un puesto libre: 5° por paso, hasta media vuelta, y varios
## radios por si el anillo base cae dentro de la tienda del jefe.
const ANGLE_STEP: float = PI / 36.0
const MAX_ANGLE: float = PI
const RADII: Array[float] = [1.6, 1.95, 2.3, 2.6, 1.4, 1.2, 1.0, 3.0]


## Los puestos de una oleada, resueltos contra las tiendas y separados entre sí.
static func positions(
	anchor: Vector3,
	count: int,
	tents: Array[CampLayout.Tent] = [],
) -> Array[Vector3]:
	var posts: Array[Vector3] = []
	var total: int = maxi(count, 1)
	for slot: int in total:
		var angle: float = TAU * float(slot) / float(total)
		var radius: float = POST_RADIUS + POST_SCALE_STEP * float(slot % 3)
		posts.append(_clear_post(anchor, angle, radius, tents, posts))
	return posts


## Puesto resultante para un hueco concreto.
static func position(
	anchor: Vector3, slot: int, count: int, tents: Array[CampLayout.Tent] = []
) -> Vector3:
	var posts: Array[Vector3] = positions(anchor, count, tents)
	return posts[clampi(slot, 0, posts.size() - 1)]


## Busca el primer punto libre y separado de los puestos ya elegidos.
static func _clear_post(
	anchor: Vector3,
	base_angle: float,
	base_radius: float,
	tents: Array[CampLayout.Tent],
	used: Array[Vector3],
) -> Vector3:
	var base: Vector3 = _post_at(anchor, base_angle, base_radius)
	if _post_is_free(base, tents, used):
		return base
	var radii: Array[float] = [base_radius]
	for radius: float in RADII:
		if not is_equal_approx(radius, base_radius):
			radii.append(radius)
	for radius: float in radii:
		var step: int = 1
		while float(step) * ANGLE_STEP <= MAX_ANGLE:
			var offset: float = float(step) * ANGLE_STEP
			var candidate: Vector3 = _post_at(anchor, base_angle + offset, radius)
			if _post_is_free(candidate, tents, used):
				return candidate
			candidate = _post_at(anchor, base_angle - offset, radius)
			if _post_is_free(candidate, tents, used):
				return candidate
			step += 1
	return _fallback_post(anchor, base_angle, tents, used)


## Último recurso: un radio mayor que la huella más lejana deja el punto fuera
## de todas las tiendas por construcción.
static func _fallback_post(
	anchor: Vector3,
	base_angle: float,
	tents: Array[CampLayout.Tent],
	used: Array[Vector3],
) -> Vector3:
	var radius: float = 3.0
	for tent: CampLayout.Tent in tents:
		radius = maxf(
			radius, CampAvoidance.flat_distance(anchor, tent.center) + tent.radius + CLEARANCE + 0.5
		)
	var step: int = 0
	while float(step) * ANGLE_STEP <= MAX_ANGLE:
		var offset: float = float(step) * ANGLE_STEP
		var candidate: Vector3 = _post_at(anchor, base_angle + offset, radius)
		if _post_is_free(candidate, tents, used):
			return candidate
		if step > 0:
			candidate = _post_at(anchor, base_angle - offset, radius)
			if _post_is_free(candidate, tents, used):
				return candidate
		step += 1
	return _post_at(anchor, base_angle, radius + float(used.size()) * GAP)


## Punto a `radius` del centro del campamento en el ángulo dado.
static func _post_at(anchor: Vector3, angle: float, radius: float) -> Vector3:
	return anchor + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)


## ¿El puesto está fuera de las tiendas y separado de los anteriores?
static func _post_is_free(
	spot: Vector3, tents: Array[CampLayout.Tent], used: Array[Vector3]
) -> bool:
	if not CampAvoidance.is_clear(spot, tents, CLEARANCE):
		return false
	for other: Vector3 in used:
		if CampAvoidance.flat_distance(spot, other) < GAP:
			return false
	return true
