class_name CuscoTrade
extends RefCounted
## Puestos de trueque y almacén del ayllu en el Cusco (PCH-027 y PCH-050): medidas
## y colisión. El aspecto lo pone [TradeArt].

## Puestos: x, z y giro en grados. El frente mira ladera arriba, por donde se entra
## a ras de suelo.
const STALLS: Array[Vector3] = [
	Vector3(-70.0, 50.0, 99.0),
	Vector3(-60.0, 60.0, 105.0),
	Vector3(-80.0, 60.0, 94.0),
	Vector3(-70.0, 70.0, 98.0),
	Vector3(-55.0, 70.0, 113.0),
	Vector3(-85.0, 70.0, 94.0),
]
## Tarima de piedra de un puesto: ancho y fondo.
const STALL_SIZE: Vector2 = Vector2(3.7, 2.8)
## Poyo con el género, al fondo del puesto.
const BENCH: Vector3 = Vector3(2.9, 0.42, 0.9)
const BENCH_BACK: float = 0.62
const POST: Vector3 = Vector3(0.16, 2.2, 0.16)
const POST_SPREAD: Vector2 = Vector2(1.45, 0.95)
## Depósitos: cada fila son tres cuartos que suben con la ladera.
const STORE_ROWS: Array[float] = [-105.0, -95.0, -85.0, -75.0]
const STORE_ROOMS: Array[float] = [111.0, 115.0, 119.0]
const ROOM: Vector3 = Vector3(4.0, 1.75, 4.0)
const ROOM_ROOF: float = 1.3
## Lo que el piso queda sobre el punto más alto de su suelo.
const LIFT: float = 0.05
## Lo que ocupa el cuerpo del jugador alrededor de una tarima.
const STEP_OUT_MARGIN: float = 0.4
## Hundido menos que esto, el jugador está de pie encima y no se mueve.
const STEP_OUT_SLACK: float = 0.12


## Construye la colisión bajo [param parent] y devuelve las etiquetas de los POI.
## [param ground] es `Callable(x: float, z: float) -> float` en coordenadas locales.
static func build(parent: Node3D, ground: Callable) -> Array[Label3D]:
	var root: Node3D = Node3D.new()
	root.name = "Trade"
	parent.add_child(root)
	for stall: Vector3 in STALLS:
		_build_stall(root, ground, stall)
	for z: float in STORE_ROWS:
		for x: float in STORE_ROOMS:
			var at: Transform3D = placed(ground, Vector3(x, z, 0.0), Vector2(ROOM.x, ROOM.z))
			var body: StaticBody3D = _body(root, "StoreRoom", at)
			var tall: float = ROOM.y + ROOM_ROOF * 0.5
			_add_shape(body, Vector3(ROOM.x, tall, ROOM.z), Vector3(0.0, tall * 0.5, 0.0))
			_add_base(body, ground, Vector3(x, z, 0.0), Vector2(ROOM.x, ROOM.z))
	var market: float = ground.call(-70.0, 60.0)
	var store: float = ground.call(115.0, -80.0)
	return [
		BlockoutKit.add_label(parent, "POI-19 · Mercado", Vector3(-70.0, market + 5.0, 60.0)),
		BlockoutKit.add_label(
			parent, "POI-22 · Almacén del ayllu", Vector3(115.0, store + 4.0, -80.0)
		),
	]


## Sitio de una pieza de planta [param size]; [param spot] es x, z y giro en grados.
static func placed(ground: Callable, spot: Vector3, size: Vector2) -> Transform3D:
	var turn: Basis = Basis(Vector3.UP, deg_to_rad(spot.z))
	return Transform3D(turn, Vector3(spot.x, _span(ground, spot, size).y + LIFT, spot.y))


## Del piso al suelo más bajo de la planta, con un poco enterrado.
static func base_depth(ground: Callable, spot: Vector3, size: Vector2) -> float:
	var span: Vector2 = _span(ground, spot, size)
	return span.y + LIFT - span.x + 0.3


## Huellas en el mundo, para recortarlas del navmesh.
static func footprints(origin: Vector3, margin: float) -> Array[PackedVector3Array]:
	var result: Array[PackedVector3Array] = []
	for stall: Vector3 in STALLS:
		result.append(_outline(origin, stall, STALL_SIZE * 0.5 + Vector2.ONE * margin))
	var row: Vector2 = Vector2(STORE_ROOMS[-1] - STORE_ROOMS[0] + ROOM.x, ROOM.z)
	for z: float in STORE_ROWS:
		var middle: Vector3 = Vector3((STORE_ROOMS[0] + STORE_ROOMS[-1]) * 0.5, z, 0.0)
		result.append(_outline(origin, middle, row * 0.5 + Vector2.ONE * margin))
	return result


## Verdadero si en [param point] (sector) hay un puesto.
static func is_stall(point: Vector2, margin: float = 0.0) -> bool:
	for stall: Vector3 in STALLS:
		if point.distance_to(Vector2(stall.x, stall.y)) < STALL_SIZE.length() * 0.5 + margin:
			return true
	return false


## Lleva delante del puesto una posición guardada (mundo) que quedó dentro de su
## tarima. En cualquier otro sitio la devuelve igual.
static func step_out(point: Vector3, region: CampaignRegion) -> Vector3:
	var origin: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
	var ground: Callable = func(x: float, z: float) -> float:
		return region.height_at(origin.x + x, origin.z + z)
	for stall: Vector3 in STALLS:
		if Vector2(point.x - origin.x - stall.x, point.z - origin.z - stall.y).length() > 3.0:
			continue
		var at: Transform3D = placed(ground, stall, STALL_SIZE)
		var local: Vector3 = at.affine_inverse() * (point - Vector3(origin.x, 0.0, origin.z))
		var reach: Vector2 = STALL_SIZE * 0.5 + Vector2.ONE * STEP_OUT_MARGIN
		if absf(local.x) > reach.x or absf(local.z) > reach.y or local.y > -STEP_OUT_SLACK:
			continue
		var front: Vector3 = at * Vector3(0.0, 0.0, -reach.y - STEP_OUT_MARGIN)
		front += Vector3(origin.x, 0.0, origin.z)
		return Vector3(front.x, region.height_at(front.x, front.z) + 0.1, front.z)
	return point


static func _build_stall(root: Node3D, ground: Callable, spot: Vector3) -> void:
	var body: StaticBody3D = _body(root, "Stall", placed(ground, spot, STALL_SIZE))
	_add_shape(body, BENCH, Vector3(0.0, BENCH.y * 0.5, BENCH_BACK))
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			var at: Vector3 = Vector3(side * POST_SPREAD.x, POST.y * 0.5, end * POST_SPREAD.y)
			_add_shape(body, POST, at)
	var depth: float = _add_base(body, ground, spot, STALL_SIZE)
	_add_shape(body, Vector3(STALL_SIZE.x, depth, STALL_SIZE.y), Vector3(0.0, -depth * 0.5, 0.0))


static func _body(root: Node3D, title: String, at: Transform3D) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = title
	body.transform = at
	root.add_child(body, true)
	return body


static func _add_shape(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	body.add_child(shape)


## Cimiento oculto para la auditoría de flotantes; el que se ve es de [TradeArt].
static func _add_base(body: StaticBody3D, ground: Callable, spot: Vector3, size: Vector2) -> float:
	var depth: float = base_depth(ground, spot, size)
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(size.x, depth, size.y)
	var base: MeshInstance3D = MeshInstance3D.new()
	base.name = "Base"
	base.set_meta(&"blockout_kind", "Foundation")
	base.mesh = box
	base.visible = false
	base.position = Vector3(0.0, -depth * 0.5, 0.0)
	body.add_child(base)
	return depth


static func _outline(origin: Vector3, spot: Vector3, half: Vector2) -> PackedVector3Array:
	var turn: Basis = Basis(Vector3.UP, deg_to_rad(spot.z))
	var result: PackedVector3Array = PackedVector3Array()
	for corner: Vector2 in [-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]:
		var at: Vector3 = Vector3(spot.x, 0.0, spot.y) + turn * Vector3(corner.x, 0.0, corner.y)
		result.append(origin + at)
	return result


## Suelo más bajo y más alto bajo la planta.
static func _span(ground: Callable, spot: Vector3, size: Vector2) -> Vector2:
	var center: float = ground.call(spot.x, spot.y)
	var result: Vector2 = Vector2.ONE * center
	for corner: Vector3 in _outline(Vector3.ZERO, spot, size * 0.5):
		var height: float = ground.call(corner.x, corner.z)
		result = Vector2(minf(result.x, height), maxf(result.y, height))
	return result
