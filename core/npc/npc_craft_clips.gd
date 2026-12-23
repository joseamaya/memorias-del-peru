class_name NpcCraftClips
extends RefCounted
## Gestos de oficio que no traen las bibliotecas: tejer, moler y escoger.
##
## Parten del cuerpo arrodillado del descanso y llevan las manos por un recorrido
## sobre la labor. El hombro y el codo se resuelven aquí, una vez por altura.

const WEAVE: StringName = &"weave"
const GRIND: StringName = &"grind"
## Escoger grano o lana: de la cesta al regazo, puñado a puñado.
const SORT: StringName = &"sort"
const ALL: Array[StringName] = [WEAVE, GRIND, SORT]
## Instante del descanso que sirve de postura.
const HOLD_TIME: float = 2.0
## Baja el cuerpo para que la falda asiente también en cuesta.
const SINK: float = 0.09
const STEPS: int = 24
const ITERATIONS: int = 14
## Por gesto: duración y, en cada instante (0 a 1), dónde va la muñeca derecha
## (x hacia fuera, altura, distancia delante) y cuánto se inclina el tronco. La
## izquierda es su espejo.
const LENGTHS: Dictionary[StringName, float] = {WEAVE: 3.6, GRIND: 1.5, SORT: 2.8}
const PATHS: Dictionary[StringName, Dictionary] = {
	WEAVE:
	{
		0.0: [Vector3(0.22, 0.51, 0.48), 0.0],
		0.22: [Vector3(0.08, 0.54, 0.48), 0.04],
		0.4: [Vector3(0.22, 0.51, 0.48), 0.0],
		0.55: [Vector3(0.2, 0.51, 0.6), 0.08],
		0.7: [Vector3(0.2, 0.47, 0.38), -0.06],
		0.85: [Vector3(0.2, 0.51, 0.58), 0.06],
		1.0: [Vector3(0.22, 0.51, 0.48), 0.0],
	},
	SORT:
	{
		0.0: [Vector3(0.11, 0.45, 0.6), 0.08],
		0.2: [Vector3(0.07, 0.41, 0.62), 0.1],
		0.5: [Vector3(0.11, 0.42, 0.42), -0.02],
		0.65: [Vector3(0.07, 0.4, 0.42), -0.02],
		0.8: [Vector3(0.12, 0.41, 0.44), 0.0],
		1.0: [Vector3(0.11, 0.45, 0.6), 0.08],
	},
	GRIND:
	{
		0.0: [Vector3(0.12, 0.35, 0.42), -0.05],
		0.5: [Vector3(0.12, 0.34, 0.64), 0.16],
		1.0: [Vector3(0.12, 0.35, 0.42), -0.05],
	},
}


## Gesto [param craft] para [param skeleton], a partir de su clip de descanso.
static func build(craft: StringName, rest: Animation, skeleton: Skeleton3D) -> Animation:
	var clip: Animation = Animation.new()
	clip.length = LENGTHS[craft]
	clip.loop_mode = Animation.LOOP_LINEAR
	var tracks: Dictionary[StringName, int] = {}
	for source: int in rest.get_track_count():
		var kind: int = rest.track_get_type(source)
		if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D:
			continue
		var track: int = clip.add_track(kind)
		var path: NodePath = rest.track_get_path(source)
		clip.track_set_path(track, path)
		var bone: int = skeleton.find_bone(path.get_concatenated_subnames())
		if kind == Animation.TYPE_POSITION_3D:
			var at: Vector3 = rest.position_track_interpolate(source, HOLD_TIME)
			if bone >= 0 and skeleton.get_bone_name(bone) == "pelvis":
				at.y -= SINK
			clip.position_track_insert_key(track, 0.0, at)
			if bone >= 0:
				skeleton.set_bone_pose_position(bone, at)
			continue
		var turn: Quaternion = rest.rotation_track_interpolate(source, HOLD_TIME)
		clip.rotation_track_insert_key(track, 0.0, turn)
		if bone >= 0:
			skeleton.set_bone_pose_rotation(bone, turn)
			tracks[skeleton.get_bone_name(bone)] = track
	var moving: Array[StringName] = [
		&"spine_01", &"upperarm_l", &"lowerarm_l", &"upperarm_r", &"lowerarm_r"
	]
	var base: Dictionary[StringName, Quaternion] = {}
	var root: String = str(clip.track_get_path(0).get_concatenated_names())
	for bone_name: StringName in moving:
		# El importador quita las pistas de los huesos que no se mueven.
		if not tracks.has(bone_name):
			tracks[bone_name] = clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(tracks[bone_name], NodePath("%s:%s" % [root, bone_name]))
		base[bone_name] = skeleton.get_bone_pose_rotation(skeleton.find_bone(bone_name))
	for step: int in STEPS + 1:
		var moment: float = float(step) / float(STEPS)
		for bone_name: StringName in moving:
			skeleton.set_bone_pose_rotation(skeleton.find_bone(bone_name), base[bone_name])
		_pose(skeleton, _sample(PATHS[craft], moment))
		for bone_name: StringName in moving:
			var pose: Quaternion = skeleton.get_bone_pose_rotation(skeleton.find_bone(bone_name))
			clip.rotation_track_insert_key(tracks[bone_name], moment * clip.length, pose)
	skeleton.reset_bone_poses()
	return clip


## Sitio de [param bone] en el espacio del esqueleto. Se encadena a mano porque,
## fuera del árbol, el esqueleto devuelve la postura de reposo.
static func bone_frame(skeleton: Skeleton3D, bone: int) -> Transform3D:
	var frame: Transform3D = Transform3D.IDENTITY
	while bone >= 0:
		var turn: Basis = Basis(skeleton.get_bone_pose_rotation(bone))
		frame = Transform3D(turn, skeleton.get_bone_pose_position(bone)) * frame
		bone = skeleton.get_bone_parent(bone)
	return frame


## Del espacio del esqueleto al de su modelo: el importador puede girarlo.
static func model_frame(skeleton: Skeleton3D) -> Transform3D:
	var frame: Transform3D = skeleton.transform
	var node: Node3D = skeleton.get_parent() as Node3D
	while node != null and node.get_parent() is Node3D and node.owner != null:
		frame = node.transform * frame
		node = node.get_parent() as Node3D
	return frame


static func _pose(skeleton: Skeleton3D, mark: Array) -> void:
	var to_bones: Transform3D = model_frame(skeleton).affine_inverse()
	var wrist: Vector3 = mark[0]
	var lean: float = mark[1]
	# El modelo mira a −Z: inclinarse adelante es girar en −X.
	_turn(
		skeleton,
		skeleton.find_bone("spine_01"),
		Quaternion((to_bones.basis * Vector3.RIGHT).normalized(), -lean)
	)
	for side: String in ["l", "r"]:
		var hand: int = skeleton.find_bone("hand_" + side)
		var out: float = 1.0 if side == "r" else -1.0
		var target: Vector3 = to_bones * Vector3(wrist.x * out, wrist.y, -wrist.z)
		for _i: int in ITERATIONS:
			for joint: String in ["lowerarm_", "upperarm_"]:
				_aim(skeleton, skeleton.find_bone(joint + side), hand, target)


## Gira [param bone] para que [param hand] apunte a [param target].
static func _aim(skeleton: Skeleton3D, bone: int, hand: int, target: Vector3) -> void:
	var pivot: Vector3 = bone_frame(skeleton, bone).origin
	var from: Vector3 = (bone_frame(skeleton, hand).origin - pivot).normalized()
	var to: Vector3 = (target - pivot).normalized()
	if from.cross(to).length() > 0.0001:
		_turn(skeleton, bone, Quaternion(from, to))


## Aplica [param turn], dado en el espacio del esqueleto, a un hueso.
static func _turn(skeleton: Skeleton3D, bone: int, turn: Quaternion) -> void:
	var parent: Transform3D = bone_frame(skeleton, skeleton.get_bone_parent(bone))
	var frame: Quaternion = parent.basis.get_rotation_quaternion()
	var pose: Quaternion = skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone, (frame.inverse() * turn * frame * pose).normalized())


static func _sample(path: Dictionary, moment: float) -> Array:
	var before: float = 0.0
	var after: float = 1.0
	for time: float in path:
		if time <= moment:
			before = time
		elif time < after:
			after = time
	if moment >= 1.0:
		return path[1.0]
	var weight: float = smoothstep(before, after, moment)
	var start: Array = path[before]
	var end: Array = path[after]
	var from: Vector3 = start[0]
	var to: Vector3 = end[0]
	var lean_from: float = start[1]
	var lean_to: float = end[1]
	return [from.lerp(to, weight), lerpf(lean_from, lean_to, weight)]
