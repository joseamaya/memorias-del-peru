class_name NpcGestures
extends RefCounted
## Gestos de blockout: con una cápsula y unos brazos se distingue quién trabaja,
## quién conversa, quién descansa y quién vigila.
##
## Las mallas y la biblioteca se comparten para que se dibujen juntas. Cada
## gesto fija las tres pistas, para que ninguno herede la postura del anterior.

const WALK: StringName = &"walk"
const CARRY: StringName = &"carry"
const IDLE: StringName = &"idle"

static var _library: AnimationLibrary = null
static var _arms: BoxMesh = null
static var _bodies: Dictionary[Color, CapsuleMesh] = {}


## Gesto de una actividad del horario, o el de espera si no tiene uno propio.
static func gesture_for(activity: StringName) -> StringName:
	return activity if get_library().has_animation(activity) else IDLE


static func get_library() -> AnimationLibrary:
	if _library == null:
		_library = AnimationLibrary.new()
		_add(IDLE, 1.0, [_v(0.0), _v(0.05)], [_v()], [_v()])
		_add(WALK, 0.5, [_v(0.0), _v(0.06)], [Vector3(-0.08, 0.0, 0.0)], [_v()])
		# Inclinado sobre la tarea, con los brazos arriba y abajo.
		_add(
			&"work",
			1.3,
			[_v(-0.1), _v(-0.18)],
			[Vector3(-0.3, 0.0, 0.0), Vector3(-0.6, 0.0, 0.0)],
			[Vector3(0.7, 0.0, 0.0), Vector3(-0.6, 0.0, 0.0)]
		)
		_add(
			NpcPosts.CONVERSE,
			2.6,
			[_v(0.0), _v(0.03)],
			[Vector3(-0.05, -0.18, 0.05), Vector3(0.05, 0.18, -0.05)],
			[Vector3(-0.2, 0.0, 0.0), Vector3(0.9, 0.0, 0.15)]
		)
		# Sentado: el cuerpo baja y apenas respira.
		_add(&"rest", 3.0, [_v(-0.38), _v(-0.36)], [_v()], [Vector3(-0.5, 0.0, 0.0)])
		_add(&"guard", 7.0, [_v()], [Vector3(0.0, -0.8, 0.0), Vector3(0.0, 0.8, 0.0)], [_v()])
	return _library


## Cuerpo compartido por todos los vecinos de ese color.
static func get_body(color: Color) -> CapsuleMesh:
	if not _bodies.has(color):
		var capsule: CapsuleMesh = CapsuleMesh.new()
		capsule.radius = 0.35
		capsule.height = 1.7
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		capsule.material = material
		_bodies[color] = capsule
	return _bodies[color]


static func get_arms() -> BoxMesh:
	if _arms == null:
		_arms = BoxMesh.new()
		_arms.size = Vector3(0.78, 0.12, 0.42)
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = Color(0.42, 0.27, 0.19)
		_arms.material = material
	return _arms


static func _v(height: float = 0.0) -> Vector3:
	return Vector3(0.0, height, 0.0)


## Ida y vuelta entre las posturas dadas. Una sola postura queda fija.
static func _add(
	id: StringName,
	length: float,
	positions: Array[Vector3],
	rotations: Array[Vector3],
	arms: Array[Vector3]
) -> void:
	var animation: Animation = Animation.new()
	animation.length = length
	animation.loop_mode = Animation.LOOP_LINEAR
	_track(animation, ^"Body:position", positions)
	_track(animation, ^"Body:rotation", rotations)
	_track(animation, ^"Body/Arms:rotation", arms)
	_library.add_animation(id, animation)


static func _track(animation: Animation, path: NodePath, poses: Array[Vector3]) -> void:
	var track: int = animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track, path)
	for index: int in poses.size():
		var time: float = animation.length * 0.5 * float(index)
		animation.track_insert_key(track, time, poses[index])
	animation.track_insert_key(track, animation.length, poses[0])
