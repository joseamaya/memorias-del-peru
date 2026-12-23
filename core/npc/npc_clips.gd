class_name NpcClips
extends RefCounted
## Animaciones compartidas de los vecinos con modelo.
##
## Los clips salen de las bibliotecas gratuitas UAL1 y UAL2 y se preparan una
## vez por altura de cadera. Las esperas vienen en guardia de combate: aquí se
## juntan las piernas y se sueltan los dedos, igual que en el generador de los
## modelos, que cuelga la ropa sobre esa misma postura.

const UAL1: String = "res://shared_assets/characters/mannequin/ual1_standard.glb"
const UAL2: String = "res://shared_assets/characters/quaternius/animations/UAL2_Prototype.glb"
## Gesto del juego: biblioteca, clip y si se corrige la postura de guardia.
const SOURCES: Dictionary[StringName, Array] = {
	&"idle": [UAL1, &"Idle", true],
	&"walk": [UAL1, &"Walk", false],
	&"converse": [UAL1, &"Idle_Talking", true],
	&"guard": [UAL1, &"Idle", true],
	&"work": [UAL2, &"Farm_Harvest", false],
	&"carry": [UAL2, &"Walk_Carry", false],
	&"rest": [UAL1, &"Fixing_Kneeling", false],
}
## Velocidad a la que el paso del clip no patina, a escala 1.
const WALK_SPEED: float = 0.98
const CARRY_SPEED: float = 1.0
## Tramo del clip que se repite; los demás se repiten enteros. El de descanso
## deja fuera agacharse y levantarse.
const SECTIONS: Dictionary[StringName, Vector2] = {&"rest": Vector2(1.3, 3.6)}
const STANCE: float = 8.0
const RELAXED: float = 0.35
const FINGERS: Array[String] = ["thumb", "index", "middle", "ring", "pinky"]

static var _libraries: Dictionary[int, AnimationLibrary] = {}


## Biblioteca para [param skeleton]. Se comparte entre los de su misma altura.
static func get_library(skeleton: Skeleton3D) -> AnimationLibrary:
	var hip: float = skeleton.get_bone_rest(skeleton.find_bone("pelvis")).origin.length()
	var key: int = roundi(hip * 1000.0)
	if not _libraries.has(key):
		_libraries[key] = _build(skeleton, hip)
	return _libraries[key]


## Pone a [param skeleton] en el primer instante de [param clip].
static func pose_at_start(skeleton: Skeleton3D, clip: Animation) -> void:
	for track: int in clip.get_track_count():
		var bone: int = skeleton.find_bone(clip.track_get_path(track).get_concatenated_subnames())
		if bone < 0:
			continue
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			skeleton.set_bone_pose_rotation(bone, clip.rotation_track_interpolate(track, 0.0))
		elif clip.track_get_type(track) == Animation.TYPE_POSITION_3D:
			skeleton.set_bone_pose_position(bone, clip.position_track_interpolate(track, 0.0))


static func _build(skeleton: Skeleton3D, hip: float) -> AnimationLibrary:
	var library: AnimationLibrary = AnimationLibrary.new()
	var holders: Dictionary[String, Node] = {}
	for gesture: StringName in SOURCES:
		var path: String = SOURCES[gesture][0]
		if not holders.has(path):
			holders[path] = (load(path) as PackedScene).instantiate()
		var source: Node = holders[path]
		var player: AnimationPlayer = source.find_child("AnimationPlayer", true, false)
		var clip_name: StringName = SOURCES[gesture][1]
		var clip: Animation = player.get_animation(clip_name).duplicate() as Animation
		clip.loop_mode = Animation.LOOP_LINEAR
		var rig: Skeleton3D = source.find_child("Skeleton3D", true, false)
		var source_hip: float = rig.get_bone_rest(rig.find_bone("pelvis")).origin.length()
		var at_ease: bool = SOURCES[gesture][2]
		_fit(clip, skeleton, hip / source_hip, at_ease)
		library.add_animation(gesture, clip)
	for craft: StringName in NpcCraftClips.ALL:
		var kneeling: Animation = library.get_animation(&"rest")
		library.add_animation(craft, NpcCraftClips.build(craft, kneeling, skeleton))
	for holder: Node in holders.values():
		holder.free()
	return library


static func _fit(clip: Animation, skeleton: Skeleton3D, ratio: float, at_ease: bool) -> void:
	for track: int in clip.get_track_count():
		if clip.track_get_type(track) == Animation.TYPE_POSITION_3D:
			for key: int in clip.track_get_key_count(track):
				var at: Vector3 = clip.track_get_key_value(track, key)
				clip.track_set_key_value(track, key, at * ratio)
		elif at_ease and clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			_ease_track(clip, track, skeleton)


static func _ease_track(clip: Animation, track: int, skeleton: Skeleton3D) -> void:
	var bone_name: String = clip.track_get_path(track).get_concatenated_subnames()
	var bone: int = skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var finger: bool = FINGERS.any(func(part: String) -> bool: return bone_name.begins_with(part))
	var turn: Quaternion = _stance_turn(bone_name, skeleton, bone)
	if not finger and turn.is_equal_approx(Quaternion.IDENTITY):
		return
	var rest: Quaternion = skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	for key: int in clip.track_get_key_count(track):
		var pose: Quaternion = clip.track_get_key_value(track, key)
		pose = rest.slerp(pose, RELAXED) if finger else turn * pose
		clip.track_set_key_value(track, key, pose)


## Giro que junta una pierna, o que devuelve su pie al suelo, visto desde el
## hueso padre.
static func _stance_turn(bone_name: String, skeleton: Skeleton3D, bone: int) -> Quaternion:
	var angle: float = 0.0
	if bone_name.begins_with("thigh_"):
		angle = STANCE
	elif bone_name.begins_with("foot_"):
		angle = -STANCE
	else:
		return Quaternion.IDENTITY
	if bone_name.ends_with("_l"):
		angle = -angle
	var parent: Basis = skeleton.get_bone_global_rest(skeleton.get_bone_parent(bone)).basis
	var axis: Vector3 = (parent.orthonormalized().inverse() * Vector3.BACK).normalized()
	return Quaternion(axis, deg_to_rad(angle))
