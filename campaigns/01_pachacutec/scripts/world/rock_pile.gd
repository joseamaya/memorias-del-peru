class_name RockPile
extends Node3D
## Rocas grandes repartidas por un lugar: una malla repetida por modelo y zona, y
## una colisión sencilla en las que cierran el paso.

enum Rock { SMALL, BLOCK, CRAG, TOWER, SLAB }

const FILES: Array[String] = [
	"pch_rock_a.glb", "pch_rock_b.glb", "pch_crag_a.glb", "pch_crag_b.glb", "pch_crag_slab.glb"
]
const CHUNK: float = 60.0
## A partir de esta altura, una roca cierra el paso.
const SOLID_FROM: float = 0.75
const HULL_POINTS: int = 42
const BODIES_AT_ONCE: int = 8
const BLOCKS_VISIBLE_TO: float = 170.0

static var _hulls: Dictionary[Rock, PackedVector3Array] = {}
static var _sources: Dictionary[Rock, Mesh] = {}

## Lado de cada zona. Más grande, menos llamadas de dibujo y peor descarte.
var chunk: float = CHUNK
## Esquina desde la que se cuentan las zonas.
var corner: Vector2 = Vector2.ZERO
## Por zona y modelo.
var _placed: Dictionary[Vector3i, Array] = {}
## Lo que falta por hacer sólido, todo del mismo modelo.
var _solid: Array[Transform3D] = []
var _solid_rock: Rock = Rock.SMALL
var _next_rock: int = 0


## Añade una roca con la base en [param at]. [param turn] son los giros en
## radianes: cabeceo, rumbo y alabeo.
func add(rock: Rock, at: Vector3, turn: Vector3, size: Vector3) -> void:
	var key: Vector3i = Vector3i(
		floori((at.x - corner.x) / chunk), floori((at.z - corner.y) / chunk), rock
	)
	if not _placed.has(key):
		_placed[key] = []
	_placed[key].append(Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at))


## Monta un trozo y, si queda más, se vuelve a poner a la cola: los choques de
## todas las rocas a la vez paraban el juego más de una décima de segundo.
func build(queue: DressingQueue) -> void:
	if _next_rock < FILES.size():
		_hull(_next_rock as Rock)
		_next_rock += 1
	elif not _solid.is_empty():
		for _i: int in mini(BODIES_AT_ONCE, _solid.size()):
			var item: Transform3D = _solid.pop_back()
			_add_body(_solid_rock, item)
	elif not _placed.is_empty():
		var key: Vector3i = _placed.keys()[0]
		_solid_rock = key.z as Rock
		var transforms: Array[Transform3D] = []
		transforms.assign(_placed[key])
		_placed.erase(key)
		_add_meshes(_solid_rock, transforms)
		var height: float = source(_solid_rock).get_aabb().size.y
		for item: Transform3D in transforms:
			if height * item.basis.get_scale().y >= SOLID_FROM:
				_solid.append(item)
	else:
		return
	queue.add(build.bind(queue))


static func source(rock: Rock) -> Mesh:
	if not _sources.has(rock):
		_sources[rock] = ArrabalNature._meshes([FILES[rock]])[0]
	return _sources[rock]


## Los puntos más salientes en muchas direcciones. `create_convex_shape` da casi
## lo mismo, pero tarda unos 40 ms por modelo.
static func _hull(rock: Rock) -> PackedVector3Array:
	if _hulls.has(rock):
		return _hulls[rock]
	var points: PackedVector3Array = source(rock).get_faces()
	var hull: PackedVector3Array = PackedVector3Array()
	for index: int in HULL_POINTS:
		# Reparto en espiral: direcciones casi igual de separadas.
		var y: float = 1.0 - 2.0 * (float(index) + 0.5) / float(HULL_POINTS)
		var flat: float = sqrt(1.0 - y * y)
		var angle: float = float(index) * PI * (3.0 - sqrt(5.0))
		var way: Vector3 = Vector3(cos(angle) * flat, y, sin(angle) * flat)
		var far: Vector3 = points[0]
		for point: Vector3 in points:
			if way.dot(point) > way.dot(far):
				far = point
		if not hull.has(far):
			hull.append(far)
	_hulls[rock] = hull
	return hull


func _add_meshes(rock: Rock, transforms: Array[Transform3D]) -> void:
	var middle: Vector3 = Vector3.ZERO
	for item: Transform3D in transforms:
		middle += item.origin / float(transforms.size())
	var stones: MultiMesh = MultiMesh.new()
	stones.transform_format = MultiMesh.TRANSFORM_3D
	stones.mesh = source(rock)
	stones.instance_count = transforms.size()
	for index: int in transforms.size():
		stones.set_instance_transform(index, transforms[index].translated(-middle))
	var piece: MultiMeshInstance3D = MultiMeshInstance3D.new()
	piece.multimesh = stones
	piece.position = middle
	piece.material_override = SurfaceMaterials.model_material()
	if rock <= Rock.BLOCK:
		piece.visibility_range_end = BLOCKS_VISIBLE_TO
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)


## La escala va en los puntos: el motor de física no admite cuerpos escalados.
func _add_body(rock: Rock, item: Transform3D) -> void:
	var hull: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	hull.points = Transform3D(item.basis, Vector3.ZERO) * _hull(rock)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = hull
	var body: StaticBody3D = StaticBody3D.new()
	body.position = item.origin
	body.add_child(shape)
	FootstepFloors.mark_stone(body)
	add_child(body)
