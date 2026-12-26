class_name ContourTerraces
extends Node3D
## Andenes que siguen la ladera: cada uno va de una curva de nivel a la siguiente,
## con un muro de piedra seca delante y surcos de papa a lo largo.
##
## Muro y tierra según PCH-008; el sitio y la forma son reconstrucción (R).

const STEP: float = 1.5
const COLUMN: float = 1.5
## Inicio y fin de cada andén en X, de abajo arriba.
const SPANS: Array[Vector2] = [
	Vector2(-87.0, -46.5), Vector2(-90.0, -42.0), Vector2(-85.5, -45.0), Vector2(-79.5, -51.0)
]
## Por aquí pasa el pie del muro de abajo.
const FOOT: Vector2 = Vector2(-66.0, 48.0)
const FURROWS: int = 4
const RIDGE: float = 0.17
const PLANT_GAP: float = 0.6
const COURSE: float = 0.26
const STONE_LENGTH: float = 0.46
const SOIL_TINT: Color = Color(0.36, 0.28, 0.20)
const STONE_TONE: float = 0.78
const PLANTS_VISIBLE_TO: float = 45.0
const STONES_VISIBLE_TO: float = 150.0

var _ground: Callable = Callable()
var _foot: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Colisión y macizo de tierra. Lo demás lo pone [method dress].
func build(ground: Callable) -> void:
	_ground = ground
	_rng.seed = 77
	_foot = _height(FOOT)
	var solid: PackedVector3Array = PackedVector3Array()
	for tier: int in SPANS.size():
		solid.append_array(_mass(tier))
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(solid)
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Terraces"
	body.add_child(collision)
	add_child(body)
	# Detrás de las piedras solo se ve barro en las juntas.
	var fill: MeshInstance3D = _surface("TerraceFill", solid)
	fill.material_override = SurfaceMaterials.layer_material(
		SurfaceMaterials.Layer.PLASTER, DryStone.FILL_TINT
	)


func enqueue(queue: DressingQueue) -> void:
	for tier: int in SPANS.size():
		queue.add(_add_soil.bind(tier))
		queue.add(_add_wall.bind(tier))
		queue.add(_add_plants.bind(tier))


## Claros para que la paja no crezca sobre los andenes: x, z y radio.
func clearings() -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array()
	for x: int in range(-84, -44, 7):
		result.append(Vector3(x, edge(1, x).lerp(edge(3, x), 0.5).y, 5.6))
	return result


## Punto de la curva de nivel donde empieza el andén [param tier] en [param x].
func edge(tier: int, x: float) -> Vector2:
	var level: float = _foot + STEP * float(tier)
	var low: float = FOOT.y - 26.0
	var high: float = FOOT.y + 40.0
	for _i: int in 14:
		var middle: float = (low + high) * 0.5
		if _height(Vector2(x, middle)) < level:
			low = middle
		else:
			high = middle
	return Vector2(x, (low + high) * 0.5)


func top(tier: int) -> float:
	return _foot + STEP * float(tier + 1) + 0.05


func _columns(tier: int) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	var span: Vector2 = SPANS[tier]
	var count: int = roundi((span.y - span.x) / COLUMN)
	for index: int in count + 1:
		result.append(lerpf(span.x, span.y, float(index) / float(count)))
	return result


## Triángulos del macizo: frente, piso y los dos cierres.
func _mass(tier: int) -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array()
	var level: float = top(tier) - 0.04
	var columns: PackedFloat32Array = _columns(tier)
	var before: Array[Vector3] = []
	for index: int in columns.size():
		var front: Vector2 = edge(tier, columns[index])
		var back: Vector2 = edge(tier + 1, columns[index])
		var section: Array[Vector3] = [
			Vector3(front.x, level - STEP - 0.4, front.y),
			Vector3(front.x, level, front.y),
			Vector3(back.x, level, back.y),
		]
		if index == 0:
			result.append_array([section[0], section[1], section[2]])
		else:
			for side: int in 2:
				var a: Vector3 = before[side]
				var b: Vector3 = section[side + 1]
				result.append_array([a, section[side], b, a, b, before[side + 1]])
		if index == columns.size() - 1:
			result.append_array([section[0], section[2], section[1]])
		before = section
	return result


func _add_soil(tier: int) -> void:
	var columns: PackedFloat32Array = _columns(tier)
	var rows: int = FURROWS * 2
	var points: Array[PackedVector3Array] = []
	for x: float in columns:
		var line: PackedVector3Array = PackedVector3Array()
		for row: int in rows + 1:
			var flat: Vector2 = edge(tier, x).lerp(edge(tier + 1, x), float(row) / float(rows))
			var lift: float = RIDGE if row % 2 == 1 else 0.0
			line.append(Vector3(flat.x, top(tier) + lift, flat.y))
		points.append(line)
	var faces: PackedVector3Array = PackedVector3Array()
	for index: int in range(points.size() - 1):
		for row: int in rows:
			var a: Vector3 = points[index][row]
			var c: Vector3 = points[index + 1][row + 1]
			faces.append_array([a, points[index + 1][row], c, a, c, points[index][row + 1]])
	var soil: MeshInstance3D = _surface("TerraceSoil", faces)
	soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	soil.material_override = SurfaceMaterials.layer_material(SurfaceMaterials.Layer.SOIL, SOIL_TINT)


## Una sola cara de piedras, la que se ve, y los dos cierres de los extremos.
func _add_wall(tier: int) -> void:
	var span: Vector2 = SPANS[tier]
	var line: PackedVector2Array = PackedVector2Array([edge(tier + 1, span.x)])
	for x: float in _columns(tier):
		line.append(edge(tier, x))
	line.append(edge(tier + 1, span.y))
	var origin: Vector3 = Vector3(line[line.size() / 2].x, top(tier), line[line.size() / 2].y)
	var stones: Array[Transform3D] = []
	for index: int in range(line.size() - 1):
		_lay(line[index], line[index + 1], top(tier), origin, stones)
	var wall: MultiMeshInstance3D = DryStone.loose(stones, origin, _rng, STONE_TONE)
	wall.name = "TerraceWall_%d" % tier
	wall.visibility_range_end = STONES_VISIBLE_TO
	add_child(wall)


func _lay(
	from: Vector2, to: Vector2, crown: float, origin: Vector3, stones: Array[Transform3D]
) -> void:
	var along: Vector2 = from.direction_to(to)
	var length: float = from.distance_to(to)
	var course: int = 0
	while float(course) * COURSE < STEP + 0.3:
		var y: float = crown - COURSE * (float(course) + 0.3)
		var at: float = _rng.randf_range(-0.2, 0.1)
		while at < length:
			var wide: float = STONE_LENGTH * _rng.randf_range(0.7, 1.4)
			var flat: Vector2 = from + along * (at + wide * 0.5)
			at += wide * 0.96
			if y < _height(flat) - 0.3:
				continue
			# El muro se inclina hacia la ladera: abajo sale un poco más.
			var out: Vector2 = Vector2(along.y, -along.x) * (0.02 + 0.045 * float(course))
			var turn: Basis = Basis.from_euler(
				Vector3(_rng.randf_range(-0.1, 0.1), -along.angle(), _rng.randf_range(-0.08, 0.08))
			)
			var tall: float = COURSE * _rng.randf_range(1.0, 1.3)
			turn *= Basis.from_scale(Vector3(wide * 1.05, tall, _rng.randf_range(0.34, 0.46)))
			var spot: Vector2 = flat + out
			stones.append(Transform3D(turn, Vector3(spot.x, y, spot.y) - origin))
		course += 1


func _add_plants(tier: int) -> void:
	var span: Vector2 = SPANS[tier]
	var spots: Array[Transform3D] = []
	for furrow: int in FURROWS:
		var x: float = span.x + 0.6
		while x < span.y - 0.5:
			var share: float = (float(furrow) + 0.5) / float(FURROWS)
			var flat: Vector2 = edge(tier, x).lerp(edge(tier + 1, x), share)
			var at: Vector3 = Vector3(flat.x, top(tier) + RIDGE - 0.04, flat.y)
			var turn: Basis = Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
			# La papa de altura es rala: faltan matas.
			if _rng.randf() < 0.86:
				turn = turn.scaled(Vector3.ONE * _rng.randf_range(0.7, 1.2))
				spots.append(Transform3D(turn, at))
			x += PLANT_GAP * _rng.randf_range(0.85, 1.2)
	var plants: MultiMesh = MultiMesh.new()
	plants.transform_format = MultiMesh.TRANSFORM_3D
	plants.mesh = ArrabalNature._meshes([NeighborhoodGardens.CROPS[0]])[0]
	plants.instance_count = spots.size()
	for index: int in spots.size():
		plants.set_instance_transform(index, spots[index])
	var patch: MultiMeshInstance3D = MultiMeshInstance3D.new()
	patch.multimesh = plants
	var material: ShaderMaterial = SurfaceMaterials.vegetation_material(NeighborhoodGardens.BEND)
	material.set_shader_parameter("upward_normal", 0.6)
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = PLANTS_VISIBLE_TO
	add_child(patch)


func _surface(title: String, faces: PackedVector3Array) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point: Vector3 in faces:
		tool.add_vertex(point)
	tool.generate_normals()
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = title
	piece.set_meta(&"blockout_kind", BlockoutBatch.KIND)
	piece.mesh = tool.commit()
	add_child(piece)
	return piece


func _height(at: Vector2) -> float:
	var height: float = _ground.call(at.x, at.y)
	return height - global_position.y
