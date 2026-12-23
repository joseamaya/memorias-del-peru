class_name SanctuaryArt
extends Node3D
## Aspecto del santuario: sillares toscos, escalones, suelo pisado y el recinto de
## barro ocre con techo de paja. La colisión es la de [CuscoSanctuary].
## Reconstrucción (R): PCH-027.

const MODEL_DIR: String = "res://campaigns/01_pachacutec/assets/models/"
## Más lejos, muros lisos con textura de piedra y la silueta del recinto.
const NEAR: float = 80.0
const OVERLAP: float = 4.0
## Hilada de la terraza y largo de sus piedras.
const COURSE: float = 0.42
const LENGTH: Vector2 = Vector2(0.5, 1.05)
## Lo que cada metro de profundidad saca el pie del muro: el talud.
const BATTER: float = 0.035
const RISER: float = 0.22
const STEP_TONE: float = 0.85
const WALL_FILL: float = 0.66
const PERIMETER_GRAIN: float = 1.8
const JAR: String = "pch_prop_jar.glb"
const JARS: Array[Vector3] = [
	Vector3(-1.5, 83.4, 1.9), Vector3(1.6, 83.5, 1.6), Vector3(-7.4, 84.2, 1.7)
]

var _ground: Callable = Callable()
var _top: float = 0.0
var _origin: Vector3 = Vector3.ZERO


## Oculta las cajas del santuario de [param blockout] y deja el resto en [param queue].
static func dress(blockout: Node3D, ground: Callable, queue: DressingQueue) -> void:
	var art: SanctuaryArt = SanctuaryArt.new()
	art.name = "SanctuaryArt"
	art._ground = ground
	art._top = CuscoSanctuary.floor_height(ground)
	art._origin = Vector3(CuscoSanctuary.CENTER.x, art._top, CuscoSanctuary.CENTER.y)
	for node: Node in blockout.get_children():
		if str(node.get_meta(&"blockout_kind", "")).begins_with("Coricancha"):
			for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
				(mesh as MeshInstance3D).visible = false
	blockout.add_child(art)
	for task: Callable in [
		art._build_core,
		art._build_terrace_faces,
		art._build_stairs,
		art._build_perimeter,
		art._build_room,
		art._build_jars
	]:
		queue.add(task)


## Relleno de terraza, pirca y escalinata: junta oscura de cerca y piedra de lejos.
func _build_core() -> void:
	var pile: MeshPile = MeshPile.new()
	var size: Vector2 = CuscoSanctuary.PLATFORM
	var low: float = BlockoutKit.min_ground(
		_ground, CuscoSanctuary.CENTER.x, CuscoSanctuary.CENTER.y, Vector3(size.x, 0.0, size.y)
	)
	var depth: float = _top - low + 0.4
	_add_box(pile, Vector3(size.x, depth, size.y), CuscoSanctuary.CENTER, _top - depth * 0.5)
	for line: PackedVector2Array in CuscoSanctuary.wall_lines():
		# Sin pasar de los extremos: los cierran las piedras.
		var span: Vector2 = (line[1] - line[0]).abs().max(Vector2.ONE * WALL_FILL)
		var tall: float = CuscoSanctuary.WALL.y
		_add_box(pile, Vector3(span.x, tall, span.y), (line[0] + line[1]) * 0.5, _top + tall * 0.5)
	pile.add(_wedge_arrays())
	var mesh: ArrayMesh = pile.to_mesh()
	var near: MeshInstance3D = _piece("Core", mesh)
	near.material_override = SurfaceMaterials.layer_material(
		SurfaceMaterials.Layer.PLASTER, DryStone.FILL_TINT
	)
	near.visibility_range_end = NEAR
	var far: MeshInstance3D = _piece("FarCore", mesh)
	far.material_override = NeighborhoodWalls.far_wall_material()
	far.visibility_range_begin = NEAR - OVERLAP
	var yard: BoxMesh = BoxMesh.new()
	yard.size = Vector3(size.x - 0.1, 0.06, size.y - 0.1)
	var soil: MeshInstance3D = _piece("Yard", yard)
	soil.position = Vector3(CuscoSanctuary.CENTER.x, _top, CuscoSanctuary.CENTER.y)
	soil.material_override = SurfaceMaterials.layer_material(
		SurfaceMaterials.Layer.DIRT, Color(0.44, 0.375, 0.295)
	)
	soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_box(pile: MeshPile, size: Vector3, at: Vector2, y: float) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	pile.add(box.get_mesh_arrays(), Transform3D(Basis.IDENTITY, Vector3(at.x, y, at.y)))


func _wedge_arrays() -> Array:
	var points: PackedVector3Array = CuscoSanctuary.stair_wedge(_ground, _top)
	var prism: PrismMesh = PrismMesh.new()
	var run: float = points[1].z - points[0].z
	# Triángulo rectángulo con el lado recto contra la terraza.
	prism.left_to_right = 0.0
	prism.size = Vector3(run, points[2].y - points[1].y, CuscoSanctuary.STAIR_WIDTH)
	var middle: Vector3 = Vector3(
		CuscoSanctuary.CENTER.x, (points[1].y + points[2].y) * 0.5 - RISER, points[0].z + run * 0.5
	)
	var pile: MeshPile = MeshPile.new()
	pile.add(prism.get_mesh_arrays(), Transform3D(Basis(Vector3.UP, PI * 0.5), middle))
	return pile.to_arrays()


func _build_terrace_faces() -> void:
	var low: Vector2 = CuscoSanctuary.CENTER - CuscoSanctuary.PLATFORM * 0.5
	var high: Vector2 = CuscoSanctuary.CENTER + CuscoSanctuary.PLATFORM * 0.5
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 27
	var level: Callable = func(_along: float) -> float: return _top
	var stones: Array[Transform3D] = []
	_face(stones, rng, low, Vector2(high.x, low.y), level)
	_face(stones, rng, Vector2(high.x, low.y), high, level)
	_face(stones, rng, high, Vector2(low.x, high.y), level)
	_face(stones, rng, Vector2(low.x, high.y), low, level)
	# Costados de la escalinata: la coronación baja con los escalones.
	var foot: Vector2 = Vector2(
		CuscoSanctuary.CENTER.x - CuscoSanctuary.STAIR_WIDTH * 0.5, CuscoSanctuary.STAIR_FOOT_Z
	)
	var head: Vector2 = Vector2(foot.x, CuscoSanctuary.stair_top_z())
	var across: Vector2 = Vector2(CuscoSanctuary.STAIR_WIDTH, 0.0)
	var start: float = CuscoSanctuary.stair_foot(_ground)
	var length: float = foot.distance_to(head)
	var falling: Callable = func(along: float) -> float: return lerpf(_top, start, along / length)
	var rising: Callable = func(along: float) -> float: return lerpf(start, _top, along / length)
	_face(stones, rng, head, foot, falling)
	_face(stones, rng, foot + across, head + across, rising)
	_place(stones, rng, "TerraceStones")


## Cara de un muro de contención en hiladas a nivel, de arriba hasta el terreno. Se
## recorre con la cara vista a la izquierda, mirando desde [param from] hacia
## [param to]. [param crown] da la altura de la coronación a tantos metros del inicio.
func _face(
	stones: Array[Transform3D],
	rng: RandomNumberGenerator,
	from: Vector2,
	to: Vector2,
	crown: Callable
) -> void:
	var along: Vector2 = from.direction_to(to)
	var outward: Vector2 = Vector2(along.y, -along.x)
	var length: float = from.distance_to(to)
	for course: int in 40:
		var y: float = _top - COURSE * (float(course) + 0.5)
		var buried: bool = true
		var at: float = -rng.randf_range(0.0, LENGTH.x)
		while at < length:
			var wide: float = rng.randf_range(LENGTH.x, LENGTH.y)
			var middle: float = clampf(at + wide * 0.5, 0.0, length)
			at += wide
			var spot: Vector2 = from + along * middle
			spot += outward * (BATTER * (_top - y) + rng.randf_range(-0.03, 0.05))
			var limit: float = crown.call(middle)
			if y + COURSE * 0.6 < _height(spot):
				continue
			buried = false
			if y - COURSE * 0.1 > limit:
				continue
			var turn: Basis = Basis.from_euler(
				Vector3(
					rng.randf_range(-0.05, 0.05),
					-along.angle() + rng.randf_range(-0.05, 0.05),
					rng.randf_range(-0.03, 0.03)
				)
			)
			turn = turn * Basis.from_scale(Vector3(wide * 1.05, COURSE * 1.12, 0.5))
			stones.append(Transform3D(turn, Vector3(spot.x, y, spot.y) - _origin))
		if buried:
			return


## Escalones de bloques. La cuña de la colisión pasa por el medio de cada uno.
func _build_stairs() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 127
	var stones: Array[Transform3D] = []
	var start: float = CuscoSanctuary.stair_foot(_ground)
	var run: float = CuscoSanctuary.stair_top_z() - CuscoSanctuary.STAIR_FOOT_Z
	var count: int = roundi((_top - start) / RISER)
	var rise: float = (_top - start) / float(count)
	var tread: float = run / float(count)
	var half: float = CuscoSanctuary.STAIR_WIDTH * 0.5
	for step: int in count:
		var y: float = start + rise * (float(step) + 0.5)
		var z: float = CuscoSanctuary.STAIR_FOOT_Z + tread * (float(step) + 0.5)
		var x: float = -half
		while x < half - 0.05:
			var wide: float = minf(rng.randf_range(0.6, 1.3), half - x)
			if half - x - wide < 0.4:
				wide = half - x
			var spot: Vector3 = Vector3(
				CuscoSanctuary.CENTER.x + x + wide * 0.5, y + rng.randf_range(-0.015, 0.015), z
			)
			var turn: Basis = Basis(Vector3.UP, rng.randf_range(-0.03, 0.03))
			turn = turn * Basis.from_scale(Vector3(wide * 1.02, rise * 1.5, tread * 1.7))
			stones.append(Transform3D(turn, spot - Vector3.UP * rise * 0.25 - _origin))
			x += wide
	_place(stones, rng, "Steps", STEP_TONE, 2.2)


func _build_perimeter() -> void:
	var walls: DryStone = DryStone.new()
	walls.name = "Perimeter"
	add_child(walls)
	var level: Callable = func(_x: float, _z: float) -> float: return _top
	var stones: MultiMeshInstance3D = walls.cover_lines(
		CuscoSanctuary.wall_lines(), CuscoSanctuary.WALL, level, _origin, PERIMETER_GRAIN
	)
	stones.visibility_range_end = NEAR


func _build_room() -> void:
	for file: String in ["pch_sanctuary", "pch_sanctuary_far"]:
		var model: Node3D = (load(MODEL_DIR + file + ".glb") as PackedScene).instantiate() as Node3D
		model.set_meta(&"blockout_kind", "Casa")
		for body: Node in model.find_children("*", "StaticBody3D", true, false):
			body.get_parent().remove_child(body)
			body.free()
		# La puerta del modelo mira a −Z, hacia la escalinata.
		model.position = Vector3(CuscoSanctuary.ROOM_CENTER.x, _top, CuscoSanctuary.ROOM_CENTER.y)
		SurfaceMaterials.apply_to_model(model)
		add_child(model)
		var far: bool = file.ends_with("_far")
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node as MeshInstance3D
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if far:
				mesh.visibility_range_begin = NEAR
				# La silueta da la sombra a cualquier distancia, por poco.
				var shadow: MeshInstance3D = _piece("RoomShadow", mesh.mesh)
				shadow.position = model.position
				shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			else:
				mesh.visibility_range_end = NEAR


func _build_jars() -> void:
	for jar: Vector3 in JARS:
		var prop: Node3D = (load(MODEL_DIR + JAR) as PackedScene).instantiate() as Node3D
		prop.set_meta(&"blockout_kind", "SobreTerraza")
		prop.position = Vector3(jar.x, _top + 0.01, jar.y)
		prop.rotation.y = jar.x
		prop.scale = Vector3.ONE * jar.z
		SurfaceMaterials.apply_to_model(prop)
		add_child(prop, true)
		for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node as MeshInstance3D
			mesh.visibility_range_end = 32.0
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _place(
	stones: Array[Transform3D],
	rng: RandomNumberGenerator,
	title: String,
	tone: float = 1.0,
	blockiness: float = 1.45
) -> void:
	var cover: MultiMeshInstance3D = DryStone.loose(stones, _origin, rng, tone, blockiness)
	cover.name = title
	cover.visibility_range_end = NEAR
	add_child(cover)


func _piece(title: String, mesh: Mesh) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = title
	piece.set_meta(&"blockout_kind", BlockoutBatch.KIND)
	piece.mesh = mesh
	add_child(piece)
	return piece


func _height(at: Vector2) -> float:
	var height: float = _ground.call(at.x, at.y)
	return height
