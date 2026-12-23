class_name DryStone
extends Node3D
## Cubre un muro de maqueta con piedras sueltas en hiladas: una pirca.
##
## El muro de [TerrainWall] queda debajo como relleno de barro y conserva la
## colisión. Las piedras son una sola malla repetida por tramos.

const CHUNK: float = 40.0
## Alto y largo medios de una piedra.
const COURSE: float = 0.24
const LENGTH: float = 0.36
const FILL_TINT: Color = Color(0.27, 0.23, 0.18)
const TINTS: Array[Color] = [
	Color(0.47, 0.44, 0.39),
	Color(0.40, 0.38, 0.35),
	Color(0.52, 0.47, 0.40),
	Color(0.44, 0.38, 0.32)
]
const VISIBLE_TO: float = 160.0

## La misma piedra sirve para todos los muros.
static var _stones: Dictionary[Vector2, ArrayMesh] = {}

var _ground: Callable = Callable()


## Cubre las pircas del arrabal, con las mismas aberturas que la maqueta.
func cover(blockout: CuscoBlockout, ground: Callable) -> void:
	_ground = ground
	for wall: Node in blockout.find_children("Pirca*", "Node3D", false, false):
		_fill(wall)
	for line: Array in CuscoBlockout.arrabal_pircas():
		var from: Vector2 = line[0]
		var to: Vector2 = line[1]
		var gaps: Array[Vector2] = line[2]
		for run: Vector2 in TerrainWall.runs(from.distance_to(to), gaps):
			_face(from, from.direction_to(to), run, CuscoBlockout.ARRABAL_PIRCA_SIZE)


## Cubre un muro suelto de [param size] (grosor, alto) entre dos puntos.
static func dress(
	wall: Node3D, from: Vector2, to: Vector2, size: Vector2, ground: Callable
) -> void:
	var stones: DryStone = DryStone.new()
	stones._ground = ground
	wall.add_child(stones)
	_fill(wall)
	stones._face(from, from.direction_to(to), Vector2(0.0, from.distance_to(to)), size)


## Piedras sueltas ya colocadas, en posiciones relativas a [param origin]. Las que
## miran al cielo reciben más luz que un muro: [param tone] las oscurece.
static func loose(
	transforms: Array[Transform3D],
	origin: Vector3,
	rng: RandomNumberGenerator,
	tone: float = 1.0,
	blockiness: float = 1.45
) -> MultiMeshInstance3D:
	return _multimesh(transforms, origin, rng, tone, blockiness)


## Piedra de una unidad: esfera baja con bultos. Con [param blockiness] alto se
## aplana hacia un bloque de muro; con 1 queda un canto suelto.
static func stone_mesh(seed_value: int = 5, blockiness: float = 1.45) -> ArrayMesh:
	var key: Vector2 = Vector2(float(seed_value), blockiness)
	if not _stones.has(key):
		_stones[key] = _carve(seed_value, blockiness)
	return _stones[key]


static func _carve(seed_value: int, blockiness: float) -> ArrayMesh:
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 7
	sphere.rings = 3
	var arrays: Array = sphere.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for index: int in order:
		var point: Vector3 = points[index]
		# Hacia un bloque: las caras se aplanan y las aristas quedan romas.
		var block: Vector3 = (point * blockiness).clamp(Vector3.ONE * -0.5, Vector3.ONE * 0.5)
		var bump: float = (
			sin(point.x * 9.0 + float(seed_value)) * cos(point.z * 7.0 + point.y * 5.0)
		)
		surface.set_color(Color.WHITE)
		surface.add_vertex(block * (1.0 + bump * (0.08 if blockiness > 1.2 else 0.22)))
	surface.generate_normals()
	return surface.commit()


static func _fill(wall: Node) -> void:
	var mesh: MeshInstance3D = wall.get_node_or_null("Mesh") as MeshInstance3D
	if mesh != null:
		mesh.material_override = SurfaceMaterials.layer_material(
			SurfaceMaterials.Layer.PLASTER, FILL_TINT
		)


func _face(from: Vector2, along: Vector2, run: Vector2, size: Vector2) -> void:
	var start: float = run.x
	while start < run.y - 0.01:
		var end: float = minf(start + CHUNK, run.y)
		_add_chunk(from, along, Vector2(start, end), size)
		start = end


func _add_chunk(from: Vector2, along: Vector2, run: Vector2, size: Vector2) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([from, snappedf(run.x, 0.01)])
	var center: Vector2 = from + along * (run.x + run.y) * 0.5
	var origin: Vector3 = Vector3(center.x, _height(center), center.y)
	add_child(_multimesh(_lay(from, along, run, size, origin, rng), origin, rng))


## Cubre varios muros con una sola malla repetida. [param grain] agranda las
## piedras: con 1,35 una pirca de patio gasta la mitad.
func cover_lines(
	lines: Array[PackedVector2Array], size: Vector2, ground: Callable, origin: Vector3, grain: float
) -> MultiMeshInstance3D:
	_ground = ground
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(lines)
	var transforms: Array[Transform3D] = []
	for line: PackedVector2Array in lines:
		var run: Vector2 = Vector2(0.0, line[0].distance_to(line[1]))
		var along: Vector2 = line[0].direction_to(line[1])
		transforms.append_array(_lay(line[0], along, run, size, origin, rng, grain))
		for end: Vector2 in line:
			transforms.append_array(_cap_end(end, along, size, origin, rng, grain))
	var stones: MultiMeshInstance3D = _multimesh(transforms, origin, rng)
	add_child(stones)
	return stones


## Piedras atravesadas que cierran un extremo o una esquina.
func _cap_end(
	at: Vector2,
	along: Vector2,
	size: Vector2,
	origin: Vector3,
	rng: RandomNumberGenerator,
	grain: float
) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var rise: float = COURSE * grain
	for course: int in ceili(size.y / rise) + 1:
		var turn: float = -along.angle() + PI * 0.5 + rng.randf_range(-0.15, 0.15)
		var shape: Vector3 = Vector3(size.x * rng.randf_range(1.25, 1.5), rise * 1.15, 0.36)
		var spot: Vector3 = Vector3(at.x, _height(at) + rise * (float(course) + 0.35), at.y)
		result.append(Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(shape), spot - origin))
	return result


## Piedras de un tramo, en posiciones relativas a [param origin].
func _lay(
	from: Vector2,
	along: Vector2,
	run: Vector2,
	size: Vector2,
	origin: Vector3,
	rng: RandomNumberGenerator,
	grain: float = 1.0
) -> Array[Transform3D]:
	var start: float = run.x
	var end: float = run.y
	var side: Vector2 = Vector2(-along.y, along.x)
	var heading: float = -along.angle()
	var transforms: Array[Transform3D] = []
	var rise: float = COURSE * grain
	var courses: int = ceili(size.y / rise) + 1
	for course: int in courses:
		# La última hilada va al centro y remata el muro.
		var cap: bool = course == courses - 1
		var faces: PackedFloat32Array = [-0.5, 0.5]
		if cap:
			faces = [0.0]
		for face: float in faces:
			var at: float = start + rng.randf_range(0.0, LENGTH * 0.5)
			while at < end:
				var length: float = LENGTH * grain * rng.randf_range(0.75, 1.5)
				var batter: float = 1.0 - 0.18 * float(course) / float(courses)
				var spot: Vector2 = (
					from + along * (at + length * 0.5) + side * face * size.x * batter
				)
				var deep: float = size.x * 0.85 if cap else 0.30
				var tall: float = rise * rng.randf_range(0.95, 1.3)
				var lift: float = rise * (float(course) + 0.35) + rng.randf_range(-0.03, 0.03)
				var turn: Basis = Basis.from_euler(
					Vector3(
						rng.randf_range(-0.12, 0.12),
						heading + rng.randf_range(-0.12, 0.12),
						rng.randf_range(-0.1, 0.1)
					)
				)
				turn = turn * Basis.from_scale(Vector3(length * 1.06, tall, deep))
				transforms.append(
					Transform3D(turn, Vector3(spot.x, _height(spot) + lift, spot.y) - origin)
				)
				at += length
	return transforms


static func _multimesh(
	transforms: Array[Transform3D],
	origin: Vector3,
	rng: RandomNumberGenerator,
	tone: float = 1.0,
	blockiness: float = 1.45
) -> MultiMeshInstance3D:
	var stones: MultiMesh = MultiMesh.new()
	stones.transform_format = MultiMesh.TRANSFORM_3D
	stones.use_colors = true
	stones.mesh = stone_mesh(5, blockiness)
	stones.instance_count = transforms.size()
	for index: int in transforms.size():
		stones.set_instance_transform(index, transforms[index])
		var shade: Color = TINTS[rng.randi_range(0, TINTS.size() - 1)]
		shade = shade * rng.randf_range(0.82, 1.12) * tone
		stones.set_instance_color(index, shade.srgb_to_linear())
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.multimesh = stones
	instance.position = origin
	instance.visibility_range_end = VISIBLE_TO
	# La sombra la da el relleno, que es una sola malla.
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.material_override = SurfaceMaterials.layer_material(
		SurfaceMaterials.Layer.STONE, Color.WHITE, true
	)
	return instance


func _height(at: Vector2) -> float:
	var height: float = _ground.call(at.x, at.y)
	return height - global_position.y
