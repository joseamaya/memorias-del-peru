class_name PlazaArt
extends Node3D
## Aspecto de la plaza y de la acequia: tierra pisada con losas gastadas, un borde
## de piedras y un canal de agua con pasos de losa donde lo cruzan los caminos.
## Reconstrucción (R): PCH-016, PCH-027 y PCH-054.

const CHUNK: float = 40.0
const STONES_VISIBLE_TO: float = 90.0
const FLAGS_VISIBLE_TO: float = 70.0
## Las piedras tumbadas reciben el sol de lleno.
const TONE: float = 0.62
const PATH_WIDTH: float = 3.4
const WATER_WIDTH: float = 0.9
const WATER_LIFT: float = 0.05
const CURB_GAP: float = 0.6
const CURB_RISE: float = 0.14
## Medio ancho del paso y hasta dónde el agua va por debajo.
const BRIDGE_HALF: float = 1.4
const CULVERT_HALF: float = 0.8
const SLAB: Vector3 = Vector3(0.68, 0.16, 2.1)

var _ground: Callable = Callable()
var _trails: Array[PackedVector2Array] = []
var _channel: PackedVector2Array = PackedVector2Array()
var _crossings: Array[Vector2] = []
var _radius: float = CuscoBlockout.PLAZA_RADIUS
var _flag_lift: float = 0.105


static func dress(blockout: CuscoBlockout, ground: Callable, queue: DressingQueue) -> void:
	var art: PlazaArt = PlazaArt.new()
	art.name = "PlazaArt"
	art._ground = ground
	blockout.add_child(art)
	for point: Vector3 in blockout.get_acequia_points():
		art._channel.append(Vector2(point.x, point.z))
	art._trails = CuscoCanal.trails()
	art._crossings = CuscoCanal.crossings()
	var plaza: MeshInstance3D = blockout.get_node("PlazaCusco") as MeshInstance3D
	var center: Vector2 = Vector2(blockout.global_position.x, blockout.global_position.z)
	plaza.material_override = SurfaceMaterials.plaza_material(center, CuscoBlockout.PLAZA_RADIUS)
	(blockout.get_node("AcequiaUrbana") as MeshInstance3D).visible = false
	for task: Callable in [
		art._build_path, art._build_flags, art._build_rim, art._build_water, art._build_bridges
	]:
		queue.add(task)
	for part: int in ceili(art._channel_length() / CHUNK):
		queue.add(art._build_curbs.bind(float(part) * CHUNK))


## Viste otra plaza, redonda y con centro en el sector, y su acequia. Los caminos
## de [param trails] abren huecos en el borde de piedras.
static func dress_town(
	town: Node3D,
	radius: float,
	trails: Array[PackedVector2Array],
	channel: PackedVector2Array,
	ground: Callable,
	queue: DressingQueue
) -> PlazaArt:
	var art: PlazaArt = PlazaArt.new()
	art.name = "PlazaArt"
	art._ground = ground
	art._radius = radius
	art._flag_lift = 0.075
	art._trails = trails
	art._channel = channel
	town.add_child(art)
	queue.add(art._build_town_flags)
	queue.add(art._build_rim)
	queue.add(art._build_water)
	for part: int in ceili(art._channel_length() / CHUNK):
		queue.add(art._build_curbs.bind(float(part) * CHUNK))
	return art


## Puntos donde un camino cruza la acequia.
func get_crossings() -> Array[Vector2]:
	return _crossings


func _build_path() -> void:
	var points: PackedVector3Array = PackedVector3Array()
	for point: Vector2 in CuscoCanal.SANCTUARY_PATH:
		points.append(Vector3(point.x, 0.0, point.y))
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, BlockoutKit.ribbon_arrays(points, _ground, PATH_WIDTH, 0.12)
	)
	_ground_piece("SanctuaryPath", mesh, SurfaceMaterials.trail_material(PATH_WIDTH))


## Losas gastadas: una franja hacia el santuario y manchas sueltas en la plaza.
func _build_flags() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 54
	var flags: Array[Transform3D] = []
	var origin: Vector3 = _on_ground(Vector2(0.0, 20.0), 0.0)
	var z: float = -8.0
	while z < CuscoSanctuary.STAIR_FOOT_Z - 0.4:
		var inside: bool = z < CuscoBlockout.PLAZA_RADIUS
		var half: float = 2.0 if inside else 1.25
		var x: float = -half + rng.randf_range(-0.2, 0.2)
		while x < half:
			var wide: float = rng.randf_range(0.5, 0.95)
			var at: Vector2 = Vector2(x + wide * 0.5, z + rng.randf_range(-0.1, 0.1))
			x += wide + 0.06
			if rng.randf() < (0.72 if inside else 0.5) and _to_channel(at) > 1.3:
				_add_flag(flags, rng, at, Vector2(wide, rng.randf_range(0.5, 0.72)), inside, origin)
		z += 0.68
	_add_patches(flags, rng, origin, 9)
	_place(flags, origin, rng, "Flags", FLAGS_VISIBLE_TO, 1.9)


func _build_town_flags() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6
	var flags: Array[Transform3D] = []
	var origin: Vector3 = _on_ground(Vector2.ZERO, 0.0)
	_add_patches(flags, rng, origin, 6)
	_place(flags, origin, rng, "Flags", FLAGS_VISIBLE_TO, 1.9)


## Manchas sueltas de losas, entre 8 m del centro y 4 m del borde.
func _add_patches(
	flags: Array[Transform3D], rng: RandomNumberGenerator, origin: Vector3, count: int
) -> void:
	for _patch: int in count:
		var middle: Vector2 = Vector2.from_angle(rng.randf_range(0.0, TAU))
		middle *= rng.randf_range(8.0, _radius - 4.0)
		for _flag: int in 14:
			var at: Vector2 = middle + Vector2(rng.randfn(0.0, 1.3), rng.randfn(0.0, 1.3))
			if absf(at.x) > 2.6 or at.y < -8.5:
				var size: Vector2 = Vector2(rng.randf_range(0.4, 0.9), rng.randf_range(0.4, 0.7))
				_add_flag(flags, rng, at, size, true, origin)


func _add_flag(
	flags: Array[Transform3D],
	rng: RandomNumberGenerator,
	at: Vector2,
	size: Vector2,
	inside: bool,
	origin: Vector3
) -> void:
	var lift: float = (_flag_lift if inside else 0.05) + rng.randf_range(-0.015, 0.015)
	var turn: Basis = _slope(at) * Basis(Vector3.UP, rng.randf_range(-0.25, 0.25))
	turn = turn * Basis.from_scale(Vector3(size.x, 0.13, size.y))
	flags.append(Transform3D(turn, _on_ground(at, lift) - origin))


## Piedras hincadas en el borde, con huecos donde entran los caminos.
func _build_rim() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 28
	var stones: Array[Transform3D] = []
	var origin: Vector3 = _on_ground(Vector2.ZERO, 0.0)
	var radius: float = _radius
	var angle: float = 0.0
	while angle < TAU:
		var wide: float = rng.randf_range(0.3, 0.8)
		var at: Vector2 = Vector2.from_angle(angle) * (radius + rng.randf_range(-0.25, 0.25))
		angle += (wide + 0.05) / radius
		if rng.randf() < 0.14 or _to_trail(at) < 2.4:
			continue
		var tall: float = rng.randf_range(0.26, 0.5)
		var turn: Basis = Basis(Vector3.UP, -at.angle() + PI * 0.5 + rng.randf_range(-0.15, 0.15))
		turn = turn * Basis.from_scale(Vector3(wide, tall, rng.randf_range(0.35, 0.5)))
		stones.append(Transform3D(turn, _on_ground(at, tall * 0.18) - origin))
	_place(stones, origin, rng, "Rim", STONES_VISIBLE_TO)


## Agua a nivel de lado a lado; bajo los pasos se hunde y no se ve.
func _build_water() -> void:
	var points: PackedVector3Array = PackedVector3Array()
	for point: Vector2 in _channel:
		points.append(Vector3(point.x, 0.0, point.y))
	var arrays: Array = BlockoutKit.ribbon_arrays(points, _ground, WATER_WIDTH, WATER_LIFT, 0.5)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index: int in range(0, vertices.size(), 2):
		var a: Vector3 = vertices[index]
		var b: Vector3 = vertices[index + 1]
		var middle: Vector2 = Vector2(a.x + b.x, a.z + b.z) * 0.5
		var away: float = _to_crossing(middle)
		var under: float = minf(a.y, b.y) - 0.35
		var open: float = smoothstep(CULVERT_HALF, BRIDGE_HALF, away)
		var level: float = lerpf(under, maxf(a.y, b.y), open)
		vertices[index].y = level
		vertices[index + 1].y = level
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_ground_piece("Water", mesh, SurfaceMaterials.water_material(), "Acequia")


## Piedras de los dos bordes en un tramo que empieza a [param from] metros.
func _build_curbs(from: float) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 540 + int(from)
	var stones: Array[Transform3D] = []
	var until: float = minf(from + CHUNK, _channel_length())
	var origin: Vector3 = _on_ground(_along_channel((from + until) * 0.5)[0], 0.0)
	for side: float in [-1.0, 1.0]:
		var at: float = from
		while at < until:
			var wide: float = rng.randf_range(0.28, 0.6)
			var spot: Array[Vector2] = _along_channel(at + wide * 0.5)
			at += wide * 0.96
			if _to_crossing(spot[0]) < BRIDGE_HALF:
				continue
			var across: Vector2 = Vector2(-spot[1].y, spot[1].x) * side
			var foot: Vector2 = spot[0] + across * (CURB_GAP + rng.randf_range(-0.04, 0.06))
			var edge: Vector2 = across * WATER_WIDTH * 0.5
			var water: float = maxf(_height(spot[0] + edge), _height(spot[0] - edge)) + WATER_LIFT
			# El borde de ladera abajo es más alto: retiene el agua.
			var crown: float = water + CURB_RISE + rng.randf_range(-0.04, 0.05)
			var low: float = minf(_height(foot), water) - 0.18
			var turn: Basis = Basis(Vector3.UP, -spot[1].angle() + rng.randf_range(-0.12, 0.12))
			turn = (
				turn
				* Basis.from_scale(Vector3(wide * 1.05, crown - low, rng.randf_range(0.28, 0.4)))
			)
			var middle: Vector3 = Vector3(foot.x, (crown + low) * 0.5, foot.y)
			stones.append(Transform3D(turn, middle - origin))
	_place(stones, origin, rng, "Curb", STONES_VISIBLE_TO)


func _build_bridges() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 36
	var slabs: Array[Transform3D] = []
	var origin: Vector3 = _on_ground(Vector2(0.0, 36.0), 0.0)
	for index: int in _crossings.size():
		var heading: Vector2 = CuscoCanal.heading(_crossings[index])
		var across: Vector2 = Vector2(-heading.y, heading.x)
		for slab: int in 4:
			var at: Vector2 = _crossings[index] + heading * (float(slab) - 1.5) * SLAB.x
			var front: Vector3 = _on_ground(at + across * SLAB.z * 0.5, 0.08)
			var back: Vector3 = _on_ground(at - across * SLAB.z * 0.5, 0.08)
			var middle: Vector3 = (front + back) * 0.5
			middle.y = maxf(middle.y, _height(at) + 0.08) + rng.randf_range(-0.015, 0.015)
			var deep: Vector3 = (front - back).normalized()
			var wide: Vector3 = Vector3(heading.x, 0.0, heading.y)
			var turn: Basis = Basis(wide, deep.cross(wide), deep)
			var size: Vector3 = SLAB * Vector3(1.03, 1.0, rng.randf_range(0.9, 1.08))
			slabs.append(Transform3D(turn * Basis.from_scale(size), middle - origin))
	_place(slabs, origin, rng, "Bridges", STONES_VISIBLE_TO, 2.2)


func _place(
	stones: Array[Transform3D],
	origin: Vector3,
	rng: RandomNumberGenerator,
	title: String,
	visible_to: float,
	blockiness: float = 1.45
) -> void:
	if stones.is_empty():
		return
	var cover: MultiMeshInstance3D = DryStone.loose(stones, origin, rng, TONE, blockiness)
	cover.name = title
	cover.visibility_range_end = visible_to
	add_child(cover, true)


func _ground_piece(title: String, mesh: Mesh, material: Material, kind: String = "Ribbon") -> void:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = title
	piece.set_meta(&"blockout_kind", kind)
	piece.mesh = mesh
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)


func _channel_length() -> float:
	var total: float = 0.0
	for index: int in range(_channel.size() - 1):
		total += _channel[index].distance_to(_channel[index + 1])
	return total


## Punto y dirección del eje a [param distance] metros del inicio.
func _along_channel(distance: float) -> Array[Vector2]:
	var left: float = distance
	for index: int in range(_channel.size() - 1):
		var length: float = _channel[index].distance_to(_channel[index + 1])
		if left <= length or index == _channel.size() - 2:
			var along: Vector2 = _channel[index].direction_to(_channel[index + 1])
			return [_channel[index] + along * left, along]
		left -= length
	return [_channel[0], Vector2.RIGHT]


func _to_crossing(at: Vector2) -> float:
	var nearest: float = INF
	for crossing: Vector2 in _crossings:
		nearest = minf(nearest, at.distance_to(crossing))
	return nearest


func _to_channel(at: Vector2) -> float:
	return _to_line(at, _channel)


func _to_trail(at: Vector2) -> float:
	var nearest: float = INF
	for trail: PackedVector2Array in _trails:
		nearest = minf(nearest, _to_line(at, trail))
	return nearest


static func _to_line(at: Vector2, line: PackedVector2Array) -> float:
	var nearest: float = INF
	for index: int in range(line.size() - 1):
		var close: Vector2 = Geometry2D.get_closest_point_to_segment(
			at, line[index], line[index + 1]
		)
		nearest = minf(nearest, close.distance_to(at))
	return nearest


## Orientación con el eje Y perpendicular al terreno.
func _slope(at: Vector2) -> Basis:
	var east: Vector3 = _on_ground(at + Vector2(0.5, 0.0), 0.0) - _on_ground(at, 0.0)
	var south: Vector3 = _on_ground(at + Vector2(0.0, 0.5), 0.0) - _on_ground(at, 0.0)
	var up: Vector3 = south.cross(east).normalized()
	var side: Vector3 = east.normalized()
	return Basis(side, up, side.cross(up))


func _on_ground(at: Vector2, lift: float) -> Vector3:
	return Vector3(at.x, _height(at) + lift, at.y)


func _height(at: Vector2) -> float:
	var height: float = _ground.call(at.x, at.y)
	return height
