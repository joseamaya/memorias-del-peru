class_name EntryBarricade
extends Node3D
## La piedra con la que se tapa una entrada: cada uso pone una hilada, como en
## las pircas del oficio. Dura lo que la batalla; no se guarda.

const THICKNESS: float = 0.6
const LOOSE_PER_COURSE: int = 7
const LOOSE_SIZE: Vector3 = Vector3(0.46, 0.3, 0.36)
## Las piedras sueltas esperan a este lado, hacia el barrio.
const LOOSE_OFFSET: float = 1.3

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _height: float = 1.0
var _total: int = 3
var _courses: int = 0
var _ground: Callable = Callable()
var _masonry: Node3D = null
var _loose: MultiMeshInstance3D = null


func setup(pause: BattlePause, ground: Callable) -> void:
	_from = pause.wall_from
	_to = pause.wall_to
	_height = pause.wall_height
	_total = pause.course_keys.size()
	_ground = ground
	_build_loose()


func get_courses() -> int:
	return _courses


func is_done() -> bool:
	return _courses >= _total


func add_course() -> void:
	_courses = mini(_courses + 1, _total)
	if _masonry != null:
		_masonry.queue_free()
	var size: Vector2 = Vector2(THICKNESS, _height * float(_courses) / float(_total))
	_masonry = TerrainWall.build(self, _from, _to, size, CuscoBlockout.STONE, _ground)
	DryStone.dress(_masonry, _from, _to, size, _ground)
	_loose.multimesh.visible_instance_count = (_total - _courses) * LOOSE_PER_COURSE


func get_loose() -> Node3D:
	return _loose


## Retira las piedras que nadie llegó a poner.
func clear_loose() -> void:
	_loose.visible = false


func _build_loose() -> void:
	var along: Vector2 = _from.direction_to(_to)
	var side: Vector2 = Vector2(absf(along.y), absf(along.x)) * LOOSE_OFFSET
	var points: Array[Vector2] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 436
	for _index: int in _total * LOOSE_PER_COURSE:
		var at: Vector2 = _from.lerp(_to, rng.randf_range(0.05, 0.95))
		points.append(at + side * rng.randf_range(0.7, 1.3))
	_loose = scatter(points, LOOSE_SIZE, _ground)
	add_child(_loose)


## Piedras sueltas en el suelo, en una sola malla repetida.
static func scatter(points: Array[Vector2], size: Vector3, ground: Callable) -> MultiMeshInstance3D:
	var stones: MultiMesh = MultiMesh.new()
	stones.transform_format = MultiMesh.TRANSFORM_3D
	stones.mesh = DryStone.stone_mesh()
	stones.instance_count = points.size()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = points.size()
	for index: int in points.size():
		var height: float = ground.call(points[index].x, points[index].y)
		var at: Vector3 = Vector3(points[index].x, height + size.y * 0.3, points[index].y)
		var turn: Basis = Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0))
		stones.set_instance_transform(index, Transform3D(turn * Basis.from_scale(size), at))
	var result: MultiMeshInstance3D = MultiMeshInstance3D.new()
	result.multimesh = stones
	result.material_override = SurfaceMaterials.layer_material(
		SurfaceMaterials.Layer.STONE, DryStone.TINTS[0]
	)
	return result
