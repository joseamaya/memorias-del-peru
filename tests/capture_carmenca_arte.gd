extends Node
## Fotografía la muestra de 4.3.10a: un guerrero chanca, Cusi Yupanqui y una tienda.
##
##   godot --path . --resolution 1280x720 \
##       res://tests/scenes/capture_carmenca_arte.tscn -- --out=/carpeta
##
## La muestra no está en el juego: aquí se monta sobre el terreno, junto a un
## vecino ya aprobado, para compararla con la misma luz.

const WORLD_SCENE: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const MODELS: String = "res://campaigns/01_pachacutec/assets/models/pch_%s"
const DEFAULT_OUTPUT: String = "res://build/evidencia/carmenca_arte"
const OUT_ARG: String = "--out="
const SETTLE_FRAMES: int = 600
const WAIT_FRAMES: int = 24
const CENTER: Vector2 = Vector2(1200.0, 400.0)
## Hierba abierta delante de la casa, en coordenadas locales de S1.
const SPOT: Vector2 = Vector2(-97.0, -106.0)
const BODY_SCALE: float = 0.89
const STANCE: StringName = &"Sword_Idle"
const BLOW: StringName = &"Sword_Attack"

var _world: RegionWorld = null
var _camera: Camera3D = null
var _folder: String = ""
var _failed: bool = false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("capture_carmenca_arte")
	WorldStateService.instance().clear()
	_world = (load(WORLD_SCENE) as PackedScene).instantiate() as RegionWorld
	add_child(_world)
	for _i: int in SETTLE_FRAMES:
		await get_tree().process_frame
		if _world.get_population() != null and _world.get_population().is_built():
			break
	_world.get_player().process_mode = Node.PROCESS_MODE_DISABLED
	for layer: Node in _world.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.far = 6000.0
	add_child(_camera)
	_folder = ProjectSettings.globalize_path(_output())
	DirAccess.make_dir_recursive_absolute(_folder)
	var cycle: DayNightCycle = get_tree().get_first_node_in_group(&"day_night_cycle")
	cycle.set_process(false)
	_world.set_process(false)
	cycle.apply_minute(9.5 * 60.0)
	await _portraits()
	await _distances()
	await _stances()
	await _tent()
	print("CARMENCA_ARTE_FAIL" if _failed else "CARMENCA_ARTE_OK %s" % _folder)
	_world.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if _failed else 0)


func _portraits() -> void:
	for who: String in ["chanca", "cusi"]:
		var figure: NpcFigure = _place(who, 0.0)
		var feet: Vector3 = figure.global_position
		await _shoot("retrato_" + who, feet + Vector3(0.5, 1.5, 1.2), feet + Vector3.UP * 1.38)
		await _shoot("entero_" + who, feet + Vector3(-1.0, 1.4, 2.9), feet + Vector3.UP * 0.8)
		await _shoot("espalda_" + who, feet + Vector3(1.3, 1.5, -2.6), feet + Vector3.UP * 0.8)
		figure.free()


## Los mismos cuatro a tres distancias: ¿se sabe de lejos quién es chanca?
func _distances() -> void:
	var row: Array[NpcFigure] = [
		_place("vecino", -1.8),
		_place("chanca", -0.6),
		_place("cusi", 0.6),
		_place("agricultor", 1.8)
	]
	_arm(row[1])
	var feet: Vector3 = _ground(SPOT)
	for far: float in [5.0, 15.0]:
		await _shoot("a_%d_m" % int(far), feet + Vector3(0.6, 1.5, far), feet + Vector3.UP * 0.9)
	for figure: NpcFigure in row:
		figure.free()


## Dos posturas de los clips que ya tiene el proyecto, con porra y escudo.
func _stances() -> void:
	var guard: NpcFigure = _place("chanca", -0.9)
	_pose(guard, STANCE, 0.0)
	_arm(guard)
	var striker: NpcFigure = _place("chanca", 0.9)
	_pose(striker, BLOW, 0.32)
	_arm(striker)
	var feet: Vector3 = _ground(SPOT)
	await _shoot("posturas", feet + Vector3(0.9, 1.5, 3.4), feet + Vector3.UP * 0.9)
	guard.free()
	striker.free()


func _tent() -> void:
	var tent: MeshInstance3D = PropModel.open("pch_tent")
	add_child(tent)
	var at: Vector3 = _ground(SPOT)
	tent.global_position = at
	tent.rotation.y = PI
	var figure: NpcFigure = _place("chanca", 2.0)
	_arm(figure)
	await _shoot("tienda", at + Vector3(2.6, 1.6, 5.2), at + Vector3(0.4, 0.95, 0.0))
	await _shoot("tienda_lado", at + Vector3(-5.2, 1.6, -2.4), at + Vector3.UP * 0.9)
	figure.free()
	tent.free()


func _place(who: String, side: float) -> NpcFigure:
	var look: NpcLook = NpcLook.new()
	look.model = load((MODELS % who) + ".glb") as PackedScene
	look.skin = load((MODELS % who) + ".webp") as Texture2D
	look.relief = load((MODELS % who) + "_normal.webp") as Texture2D
	look.roughness = load(MODELS % "rugosidad.webp") as Texture2D
	look.body_scale = BODY_SCALE
	var figure: NpcFigure = NpcFigure.new()
	add_child(figure)
	figure.setup(look, 0.0)
	figure.global_position = _ground(SPOT + Vector2(side, 0.0))
	figure.rotation.y = PI
	figure.play(&"idle", 0.0, true, 0.0)
	return figure


## Deja a [param figure] quieta en el segundo [param second] de un clip de combate.
func _pose(figure: NpcFigure, clip_name: StringName, second: float) -> void:
	figure.stop()
	var source: Node = (load(NpcClips.UAL1) as PackedScene).instantiate()
	var player: AnimationPlayer = (
		source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	)
	var origin: Skeleton3D = source.find_child("Skeleton3D", true, false) as Skeleton3D
	var skeleton: Skeleton3D = _skeleton(figure)
	var clip: Animation = player.get_animation(clip_name)
	var ratio: float = _hip(skeleton) / _hip(origin)
	for track: int in clip.get_track_count():
		var bone: int = skeleton.find_bone(clip.track_get_path(track).get_concatenated_subnames())
		if bone < 0:
			continue
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			var turn: Quaternion = clip.rotation_track_interpolate(track, second)
			skeleton.set_bone_pose_rotation(bone, turn)
		elif clip.track_get_type(track) == Animation.TYPE_POSITION_3D:
			var shift: Vector3 = clip.position_track_interpolate(track, second) * ratio
			skeleton.set_bone_pose_position(bone, shift)
	source.free()


## Porra en la derecha y escudo en el antebrazo izquierdo.
func _arm(figure: NpcFigure) -> void:
	_attach(figure, "pch_prop_club", "hand_r", "index_01_r", "pinky_01_r", 0.0)
	_attach(figure, "pch_prop_shield", "hand_l", "index_01_l", "pinky_01_l", 0.06)


## Un objeto que se agarra: su eje largo sale del puño por el lado del índice.
func _attach(
	figure: NpcFigure, prop: String, bone: String, thumb_side: String, far_side: String, out: float
) -> void:
	var skeleton: Skeleton3D = _skeleton(figure)
	var hand: Transform3D = _frame(skeleton, bone)
	var first: Vector3 = _frame(skeleton, thumb_side).origin
	var last: Vector3 = _frame(skeleton, far_side).origin
	var up: Vector3 = (first - last).normalized()
	var reach: Vector3 = ((first + last) * 0.5 - hand.origin).normalized()
	var palm: Vector3 = up.cross(reach).normalized()
	if bone.ends_with("_l"):
		palm = -palm
	var grip: Vector3 = (first + last) * 0.5 + palm * 0.03
	var basis: Basis = Basis(-reach.cross(up).normalized(), up, Vector3.ZERO)
	basis.z = basis.x.cross(basis.y)
	if out > 0.0:
		# El escudo mira hacia fuera, por el dorso de la mano.
		basis = Basis(up.cross(palm).normalized(), up, palm)
		grip = hand.origin - palm * out
	var holder: BoneAttachment3D = BoneAttachment3D.new()
	skeleton.add_child(holder)
	holder.bone_name = bone
	var piece: MeshInstance3D = PropModel.open(prop)
	holder.add_child(piece)
	piece.transform = hand.affine_inverse() * Transform3D(basis, grip)


func _frame(skeleton: Skeleton3D, bone: String) -> Transform3D:
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone))


func _hip(skeleton: Skeleton3D) -> float:
	return skeleton.get_bone_rest(skeleton.find_bone("pelvis")).origin.length()


func _skeleton(figure: NpcFigure) -> Skeleton3D:
	return figure.find_child("Skeleton3D", true, false) as Skeleton3D


func _shoot(title: String, eye: Vector3, target: Vector3) -> void:
	_world.get_player().global_position = eye + Vector3(0.0, -1.4, 3.0)
	_camera.global_position = eye
	_camera.look_at(target)
	_camera.make_current()
	for _i: int in WAIT_FRAMES:
		await get_tree().process_frame
	# Los vecinos hablan mientras tanto: sus frases no salen en la foto.
	for label: Node in _world.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	_failed = image.save_png("%s/%s.png" % [_folder, title]) != OK or _failed


func _ground(spot: Vector2) -> Vector3:
	var x: float = CENTER.x + spot.x
	var z: float = CENTER.y + spot.y
	return Vector3(x, _world.get_region().height_at(x, z), z)


func _output() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(OUT_ARG):
			return argument.substr(OUT_ARG.length())
	return DEFAULT_OUTPUT
