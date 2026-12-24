class_name FordArt
extends Node3D
## Vados del río en el Cusco: piedras planas de orilla a orilla, con el agua entre
## ellas, y algún canto en los bordes. El trazado está en [CuscoRiver]. PCH-059.

const VISIBLE_TO: float = 110.0
const TONE: float = 0.66
## Losa del vado y piedra de pasadera: lado, grosor y lado.
const ROAD_SLAB: Vector3 = Vector3(1.22, 0.5, 1.12)
const STEP_SLAB: Vector3 = Vector3(0.98, 0.5, 0.84)
const BOULDERS: int = 7
## Cortes del suelo macizo, en metros desde el eje del río: las puntas se hunden en
## la orilla y entre las rampas queda llano.
const BODY_CUTS: Array[float] = [-6.6, -4.6, 0.0, 4.6, 6.6]
const BODY_SINK: float = 0.22
## Grueso del suelo macizo, hundido en el cauce.
const BODY_DEPTH: float = 0.8

var _ground: Callable = Callable()
var _fords: Array[Vector3] = []


## La colisión se crea ya; las piedras esperan turno en [param queue].
static func dress(blockout: CuscoBlockout, ground: Callable, queue: DressingQueue) -> void:
	var art: FordArt = FordArt.new()
	art.name = "FordArt"
	art._ground = ground
	art._fords = CuscoRiver.fords()
	blockout.add_child(art)
	for ford: Vector3 in art._fords:
		art._build_body(ford)
		queue.add(art._build_stones.bind(ford))


func _build_stones(ford: Vector3) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(absf(ford.x) * 10.0)
	var slab: Vector3 = ROAD_SLAB if ford.z > CuscoRiver.STEPS_HALF else STEP_SLAB
	var along: Vector2 = CuscoRiver.heading(ford.x)
	var across: Vector2 = along.orthogonal()
	var center: Vector2 = Vector2(ford.x, ford.y)
	var origin: Vector3 = _on_ground(center, 0.0)
	var columns: int = maxi(roundi(ford.z * 2.0 / slab.x), 1)
	var rows: int = floori(CuscoRiver.LENGTH_HALF * 2.0 / slab.z)
	var stones: Array[Transform3D] = []
	for row: int in rows:
		var shift: float = 0.22 if row % 2 == 0 else -0.22
		for column: int in columns:
			var at: Vector2 = center + across * (float(row) - float(rows - 1) * 0.5) * slab.z
			at += along * ((float(column) - float(columns - 1) * 0.5) * slab.x + shift)
			at += Vector2(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.07, 0.07))
			var top: float = maxf(CuscoRiver.lift_at(at, _fords), 0.05)
			var turn: Basis = _slope(at) * Basis(Vector3.UP, rng.randf_range(-0.22, 0.22))
			turn = turn * Basis(Vector3.UP, -along.angle())
			var size: Vector3 = slab * Vector3(rng.randf_range(0.86, 1.02), 1.0, 0.92)
			var middle: Vector3 = _on_ground(at, top - slab.y * 0.5 + rng.randf_range(-0.03, 0.0))
			stones.append(Transform3D(turn * Basis.from_scale(size), middle - origin))
	_place(stones, origin, rng, "Ford_%d" % absi(roundi(ford.x)), 2.4)
	var loose: Array[Transform3D] = []
	for index: int in BOULDERS:
		var side: float = -1.0 if index % 2 == 0 else 1.0
		var at: Vector2 = center + along * side * (ford.z + rng.randf_range(0.7, 2.6))
		at += across * rng.randf_range(-5.5, 5.5)
		var size: float = rng.randf_range(0.35, 0.8)
		var turn: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		var frame: Basis = turn * Basis.from_scale(Vector3(size, size * 0.7, size * 0.85))
		loose.append(Transform3D(frame, _on_ground(at, size * 0.15) - origin))
	_place(loose, origin, rng, "Boulders_%d" % absi(roundi(ford.x)), 1.2)


## Suelo macizo de cada paso, de una pieza y con rampa en cada orilla. Hecho por
## tramos, el jugador se quedaba clavado en una junta en 4 de cada 90 cruces.
func _build_body(ford: Vector3) -> void:
	var along: Vector2 = CuscoRiver.heading(ford.x)
	var across: Vector2 = along.orthogonal()
	var center: Vector2 = Vector2(ford.x, ford.y)
	var origin: Vector3 = _on_ground(center, 0.0)
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "FordBody_%d" % absi(roundi(ford.x))
	body.position = origin
	var points: PackedVector3Array = PackedVector3Array()
	for far: float in BODY_CUTS:
		for side: float in [-1.0, 1.0]:
			var at: Vector2 = center + across * far + along * side * ford.z
			var lift: float = CuscoRiver.lift_at(at, _fords) - 0.03
			if absf(far) > CuscoRiver.LENGTH_HALF:
				lift = -BODY_SINK
			points.append(_on_ground(at, lift) - origin)
			points.append(points[points.size() - 1] + Vector3.DOWN * BODY_DEPTH)
	var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	shape.points = points
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	FootstepFloors.mark_stone(body)


func _place(
	stones: Array[Transform3D],
	origin: Vector3,
	rng: RandomNumberGenerator,
	title: String,
	blockiness: float
) -> void:
	var cover: MultiMeshInstance3D = DryStone.loose(stones, origin, rng, TONE, blockiness)
	cover.name = title
	cover.visibility_range_end = VISIBLE_TO
	add_child(cover)


## Orientación con el eje Y perpendicular al terreno.
func _slope(at: Vector2) -> Basis:
	var east: Vector3 = _on_ground(at + Vector2(0.5, 0.0), 0.0) - _on_ground(at, 0.0)
	var south: Vector3 = _on_ground(at + Vector2(0.0, 0.5), 0.0) - _on_ground(at, 0.0)
	var up: Vector3 = south.cross(east).normalized()
	var side: Vector3 = east.normalized()
	return Basis(side, up, side.cross(up))


func _on_ground(at: Vector2, lift: float) -> Vector3:
	var height: float = _ground.call(at.x, at.y)
	return Vector3(at.x, height + lift, at.y)
