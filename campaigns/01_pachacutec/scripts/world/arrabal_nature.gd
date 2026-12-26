class_name ArrabalNature
extends Node3D
## Ichu, piedras sueltas y queñuas de un barrio (PCH-013, reconstrucción). De
## serie, el arrabal; [method use_layout] lo cambia por otro.
##
## El reparto es determinista. Deja libres plazas, casas, caminos, río y pircas;
## cada mancha es un `MultiMesh` que se oculta a distancia.

const MODEL_DIR: String = "res://campaigns/01_pachacutec/assets/models/"
const ICHU_FILES: Array[String] = ["pch_ichu_a.glb", "pch_ichu_b.glb"]
const QUENUA_FILES: Array[String] = ["pch_quenua_a.glb", "pch_quenua_b.glb"]
## Zona vestida, en coordenadas del sector.
const AREA: Rect2 = Rect2(-186.0, -166.0, 140.0, 156.0)
const CHUNK: float = 40.0
const ICHU_SPACING: float = 1.15
const ICHU_VISIBLE_TO: float = 52.0
const LAYOUT_ICHU_SPACING: float = 1.6
const LAYOUT_ICHU_VISIBLE_TO: float = 38.0
const ICHU_TINT: Color = Color(0.72, 0.71, 0.62)
const ICHU_BEND: float = 0.17
const ROCK_SPACING: float = 4.6
const ROCK_VISIBLE_TO: float = 85.0
const ROCK_SINK: float = 0.3
const QUENUA_BEND: float = 0.008
const TRUNK_RADIUS: float = 0.35
## Queñuas elegidas a mano: contra la pirca y detrás de las casas, fuera del paso.
const QUENUAS: Array[Vector2] = [
	Vector2(-124.0, -137.0),
	Vector2(-120.5, -139.5),
	Vector2(-100.0, -139.0),
	Vector2(-158.0, -127.0),
	Vector2(-159.5, -122.5),
	Vector2(-76.0, -112.0),
	Vector2(-73.5, -108.5),
	Vector2(-159.0, -58.0),
	Vector2(-64.0, -57.0),
]
const HOUSE_CLEARANCE: Vector2 = Vector2(3.6, 3.4)
const PLAZA_CLEARANCE: float = 12.0
const TRAIL_CLEARANCE: float = 2.4
const RIVER_CLEARANCE: float = 6.5

## Filas que se siembran en una tarea de la cola.
const SOWING_ROWS: int = 6


## Una siembra a medias: se reparte en varios fotogramas.
class Sowing:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var spacing: float = 1.0
	var visible_to: float = 0.0
	var rocks: bool = false
	var chunks: Dictionary[Vector2i, Array] = {}

	func _init(seed_value: int, gap: float) -> void:
		rng.seed = seed_value
		spacing = gap


var _ground: Callable = Callable()
var _houses: Array[Vector2] = []
var _trails: Array[PackedVector2Array] = []
var _area: Rect2 = AREA
var _trees: Array[Vector2] = QUENUAS.duplicate()
## Plazas: centro y radio libre.
var _plazas: Array[Vector3] = [
	Vector3(CuscoBlockout.ARRABAL_CENTER.x, CuscoBlockout.ARRABAL_CENTER.y, PLAZA_CLEARANCE)
]
var _layout: NeighborhoodLayout = null


## Deja en [param queue] la siembra: ichu, piedras y queñuas.
func enqueue(ground: Callable, houses: Array[Vector2], queue: DressingQueue) -> void:
	queue.add(func() -> void: configure(ground, houses, _region_trails()))
	# Entre casas el suelo está pisado: menos ichu, y solo cerca.
	var walled: bool = _layout != null
	var ichu: Sowing = Sowing.new(13, LAYOUT_ICHU_SPACING if walled else ICHU_SPACING)
	ichu.visible_to = LAYOUT_ICHU_VISIBLE_TO if walled else ICHU_VISIBLE_TO
	_enqueue_sowing(ichu, queue)
	var rocks: Sowing = Sowing.new(31, ROCK_SPACING)
	rocks.visible_to = ROCK_VISIBLE_TO
	rocks.rocks = true
	_enqueue_sowing(rocks, queue)
	queue.add(_plant_quenuas)


func _enqueue_sowing(sowing: Sowing, queue: DressingQueue) -> void:
	for row: int in range(0, ceili(_area.size.y / sowing.spacing), SOWING_ROWS):
		queue.add(_sow_rows.bind(sowing, row))
	queue.add(_plant_sowing.bind(sowing))


## Cambia el arrabal por el barrio de [param layout]. Se llama antes de
## [method build].
func use_layout(layout: NeighborhoodLayout) -> void:
	_layout = layout
	_area = layout.area
	_trees.assign(layout.trees)
	_plazas.assign(layout.yards + layout.clearings)


func configure(ground: Callable, houses: Array[Vector2], trails: Array[PackedVector2Array]) -> void:
	_ground = ground
	_houses = houses
	_trails = trails


## Verdadero si en [param point] puede crecer algo. [param extra] ensancha los
## márgenes de caminos y casas.
func is_free(point: Vector2, extra: float = 0.0) -> bool:
	for plaza: Vector3 in _plazas:
		if point.distance_to(Vector2(plaza.x, plaza.y)) < plaza.z + extra:
			return false
	for house: Vector2 in _houses:
		var away: Vector2 = (point - house).abs()
		if away.x < HOUSE_CLEARANCE.x + extra and away.y < HOUSE_CLEARANCE.y + extra:
			return false
	for trail: PackedVector2Array in _trails:
		for index: int in range(trail.size() - 1):
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(
				point, trail[index], trail[index + 1]
			)
			if near.distance_to(point) < TRAIL_CLEARANCE + extra:
				return false
	if _layout != null:
		var stall: bool = _layout.sector == &"s1_cusco" and CuscoTrade.is_stall(point, extra)
		return not (stall or _layout.is_built_on(point, 0.35 + extra))
	for line: Array in CuscoBlockout.arrabal_pircas():
		var from: Vector2 = line[0]
		var to: Vector2 = line[1]
		if Geometry2D.get_closest_point_to_segment(point, from, to).distance_to(point) < 0.7:
			return false
	return not DefenseWorks.is_pit(point, extra)


## Caminos que cruzan el arrabal y el cauce del río, en coordenadas del sector.
func _region_trails() -> Array[PackedVector2Array]:
	var origin: Vector2 = Vector2(global_position.x, global_position.z)
	var result: Array[PackedVector2Array] = []
	for path: String in CampaignRoutes.ROUTE_PATHS:
		var route: CampaignRoute = load(path) as CampaignRoute
		var flat: PackedVector2Array = PackedVector2Array()
		for point: Vector3 in route.points:
			flat.append(Vector2(point.x, point.z) - origin)
		result.append(flat)
	if _layout != null:
		result.append_array(_layout.trails)
		return result
	result.append(PackedVector2Array([Vector2(-112.0, -58.0), Vector2(-112.0, -92.0)]))
	return result


## Siembra unas filas desde [param first]. Van en orden: el azar es uno solo.
func _sow_rows(sowing: Sowing, first: int) -> void:
	var spacing: float = sowing.spacing
	var region: CampaignRegion = get_tree().get_first_node_in_group(&"campaign_region")
	for row: int in range(first, mini(first + SOWING_ROWS, ceili(_area.size.y / spacing))):
		for column: int in ceili(_area.size.x / spacing):
			# Siempre se gastan los mismos números: el reparto no depende de los huecos.
			var jitter: Vector2 = Vector2(sowing.rng.randf(), sowing.rng.randf())
			var roll: float = sowing.rng.randf()
			var turn: float = sowing.rng.randf_range(0.0, TAU)
			var size: float = sowing.rng.randf()
			var point: Vector2 = _area.position + (Vector2(column, row) + jitter) * spacing
			if roll > _density(point, sowing.rocks) or not is_free(point):
				continue
			var world: Vector2 = point + Vector2(global_position.x, global_position.z)
			if region != null and absf(world.y - region.get_river_z(world.x)) < RIVER_CLEARANCE:
				continue
			var key: Vector2i = Vector2i(((point - _area.position) / CHUNK).floor())
			if not sowing.chunks.has(key):
				sowing.chunks[key] = []
			sowing.chunks[key].append(_placement(point, turn, size, sowing.rocks))


func _plant_sowing(sowing: Sowing) -> void:
	var meshes: Array[Mesh] = []
	var material: ShaderMaterial = null
	if sowing.rocks:
		meshes.append(DryStone.stone_mesh(3, 1.0))
		material = SurfaceMaterials.layer_material(
			SurfaceMaterials.Layer.ROCK, Color(0.46, 0.43, 0.38)
		)
	else:
		for model: Mesh in _meshes(ICHU_FILES):
			meshes.append(ThinLeaf.single_sided(model))
		material = ThinLeaf.material(ICHU_BEND)
		material.set_shader_parameter("upward_normal", 0.8)
		material.set_shader_parameter("tint", ICHU_TINT)
	for key: Vector2i in sowing.chunks:
		var transforms: Array[Transform3D] = []
		transforms.assign(sowing.chunks[key])
		var mesh: Mesh = meshes[(key.x + key.y) % meshes.size()]
		var patch: MultiMeshInstance3D = _repeat(mesh, material, transforms)
		patch.visibility_range_end = sowing.visible_to
		patch.visibility_range_end_margin = 8.0
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Manchas: el ichu crece a corros y las piedras asoman donde escasea.
func _density(point: Vector2, rocks: bool) -> float:
	var wave: float = sin(point.x * 0.11 + 1.3) * cos(point.y * 0.13) + 0.4 * sin(point.y * 0.31)
	var patch: float = clampf(0.5 + wave * 0.5, 0.0, 1.0)
	return lerpf(0.55, 0.2, patch) if rocks else lerpf(0.22, 0.95, patch)


func _placement(point: Vector2, turn: float, size: float, rocks: bool) -> Transform3D:
	var at: Vector3 = Vector3(point.x, _height(point), point.y)
	if not rocks:
		at.y -= 0.04
		return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * lerpf(0.7, 1.35, size)), at)
	# Muchas piedras chicas y alguna grande.
	var width: float = lerpf(0.14, 0.7, pow(size, 4.0))
	at.y += width * (0.35 - ROCK_SINK)
	var shape: Vector3 = Vector3(width * 1.3, width * 0.75, width)
	return Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(shape), at)


func _plant_quenuas() -> void:
	var meshes: Array[Mesh] = _meshes(QUENUA_FILES)
	var material: ShaderMaterial = SurfaceMaterials.vegetation_material(QUENUA_BEND)
	material.set_shader_parameter("upward_normal", 0.35)
	for variant: int in meshes.size():
		var transforms: Array[Transform3D] = []
		for index: int in _trees.size():
			if index % meshes.size() != variant:
				continue
			var at: Vector2 = _trees[index]
			var size: float = 0.85 + 0.12 * float(index % 4)
			var turned: Basis = Basis(Vector3.UP, float(index) * 2.1).scaled(Vector3.ONE * size)
			transforms.append(Transform3D(turned, Vector3(at.x, _height(at) - 0.05, at.y)))
		var trees: MultiMeshInstance3D = _repeat(meshes[variant], material, transforms)
		trees.name = "Quenuas_%d" % variant
	for at: Vector2 in _trees:
		var body: StaticBody3D = StaticBody3D.new()
		var collision: CollisionShape3D = CollisionShape3D.new()
		var trunk: CylinderShape3D = CylinderShape3D.new()
		trunk.radius = TRUNK_RADIUS
		trunk.height = 2.4
		collision.shape = trunk
		body.add_child(collision)
		body.position = Vector3(at.x, _height(at) + 1.2, at.y)
		add_child(body)


func _repeat(
	mesh: Mesh, material: ShaderMaterial, transforms: Array[Transform3D]
) -> MultiMeshInstance3D:
	var center: Vector3 = Vector3.ZERO
	for item: Transform3D in transforms:
		center += item.origin / float(transforms.size())
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for index: int in transforms.size():
		var item: Transform3D = transforms[index]
		item.origin -= center
		multimesh.set_instance_transform(index, item)
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.position = center
	instance.material_override = material
	add_child(instance)
	return instance


static func _meshes(files: Array[String]) -> Array[Mesh]:
	var result: Array[Mesh] = []
	for file: String in files:
		var model: Node = (load(MODEL_DIR + file) as PackedScene).instantiate()
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			result.append((node as MeshInstance3D).mesh)
			break
		model.free()
	return result


func _height(at: Vector2) -> float:
	var height: float = _ground.call(at.x, at.y)
	return height - global_position.y
