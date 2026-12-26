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
const BLOCKS_VISIBLE_TO: float = 170.0

static var _hulls: Dictionary[Rock, PackedVector3Array] = {}
static var _sources: Dictionary[Rock, Mesh] = {}

## Por zona y modelo.
var _placed: Dictionary[Vector3i, Array] = {}


## Añade una roca con la base en [param at]. [param turn] son los giros en
## radianes: cabeceo, rumbo y alabeo.
func add(rock: Rock, at: Vector3, turn: Vector3, size: Vector3) -> void:
	var key: Vector3i = Vector3i(floori(at.x / CHUNK), floori(at.z / CHUNK), rock)
	if not _placed.has(key):
		_placed[key] = []
	_placed[key].append(Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at))


func build() -> void:
	for key: Vector3i in _placed:
		var rock: Rock = key.z as Rock
		var transforms: Array[Transform3D] = []
		transforms.assign(_placed[key])
		_add_meshes(rock, transforms)
		for item: Transform3D in transforms:
			if source(rock).get_aabb().size.y * item.basis.get_scale().y >= SOLID_FROM:
				_add_body(rock, item)
	_placed.clear()


static func source(rock: Rock) -> Mesh:
	if not _sources.has(rock):
		_sources[rock] = ArrabalNature._meshes([FILES[rock]])[0]
	return _sources[rock]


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
	if not _hulls.has(rock):
		_hulls[rock] = source(rock).create_convex_shape(true, true).points
	var hull: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	hull.points = Transform3D(item.basis, Vector3.ZERO) * _hulls[rock]
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = hull
	var body: StaticBody3D = StaticBody3D.new()
	body.position = item.origin
	body.add_child(shape)
	FootstepFloors.mark_stone(body)
	add_child(body)
