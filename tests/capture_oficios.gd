extends Node
## Fotografía los puestos de oficio del Cusco: tejer, moler y acarrear, cada uno en
## varios instantes, con el mundo tal como se juega. Dice las llamadas de dibujo.
##
##   godot --path . --disable-vsync --fixed-fps 30 --resolution 960x720 \
##       res://tests/scenes/capture_oficios.tscn -- --out=/carpeta

const WORLD_SCENE: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const DEFAULT_OUTPUT: String = "res://build/evidencia/oficios"
const MODEL_NPC: String = "res://campaigns/01_pachacutec/data/npcs/npc_vecino_03.tres"
const OUT_ARG: String = "--out="
## Con esta opción guarda fotogramas seguidos, para montar un vídeo.
const MOVIE_ARG: String = "--seguido"
## Con esta, una foto de cada puesto con un vecino puesto en él.
const ALL_ARG: String = "--todos"
const MOVIE_FRAMES: Dictionary[int, int] = {1: 130, 3: 110, 4: 420}
const SETTLE_FRAMES: int = 600
const MINUTE: int = 570
## Quién, desde dónde se mira (respecto a su puesto) y fotogramas entre fotos.
const SHOTS: Array[Array] = [
	["npc_tejedora", Vector3(2.0, 0.55, 0.9), 27],
	["npc_tejedora", Vector3(-1.0, 0.7, 2.6), 27],
	["npc_molendera", Vector3(1.9, 0.6, -0.7), 11],
	["npc_molendera", Vector3(0.7, 0.7, -2.4), 11],
	["npc_vecino_02", Vector3(3.4, 0.9, 6.4), 24],
]
const PHOTOS: Dictionary[String, int] = {"npc_vecino_02": 12}

var _world: RegionWorld = null
var _director: NpcDirector = null
var _camera: Camera3D = null
var _folder: String = ""
var _failed: bool = false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("capture_oficios")
	WorldStateService.instance().clear()
	_world = (load(WORLD_SCENE) as PackedScene).instantiate() as RegionWorld
	add_child(_world)
	for _i: int in SETTLE_FRAMES:
		await get_tree().process_frame
		if _world.get_population() != null and _world.get_population().is_built():
			break
	_director = _world.get_population().get_director()
	WorldClockService.instance().set_time(1, MINUTE)
	_world.set_process(false)
	_world.get_player().process_mode = Node.PROCESS_MODE_DISABLED
	for layer: Node in _world.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	for label: Node in _world.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
	_camera = Camera3D.new()
	_camera.fov = 45.0
	_camera.far = 6000.0
	add_child(_camera)
	_folder = ProjectSettings.globalize_path(_output())
	DirAccess.make_dir_recursive_absolute(_folder)
	if OS.get_cmdline_user_args().has(ALL_ARG):
		await _shoot_all()
	else:
		for index: int in SHOTS.size():
			await _shoot(index)
	print("OFICIOS_CAPTURE_FAIL" if _failed else "OFICIOS_CAPTURE_OK %s" % _folder)
	_world.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if _failed else 0)


## Un vecino de prueba por puesto: no depende de la hora ni de la jornada.
func _shoot_all() -> void:
	_director.set_process(false)
	_world.get_population().set_process(false)
	for spot: WorkSpot in _director.posts.spots.values():
		var actor: NpcSimActor = NpcSimActor.new()
		actor.setup(load(MODEL_NPC) as NpcDefinition, NpcMover.new(_height))
		add_child(actor)
		var way: Vector2 = spot.at.direction_to(spot.haul_to if spot.hauls else spot.facing)
		var place: Vector2 = spot.at + way * 2.4 if spot.hauls else spot.at
		actor.position = _body_at(spot.at)
		var look: Vector2 = place + way * 0.5
		var eye: Vector2 = look + way.orthogonal() * (4.2 if spot.hauls else 2.0) + way * 1.1
		_world.get_player().global_position = _body_at(eye) + Vector3.UP
		_camera.global_position = _body_at(eye) + Vector3.UP * 0.6
		_camera.look_at(_body_at(look) - Vector3.UP * 0.4)
		actor.set_spot(spot)
		actor.set_task(&"work", Vector3(spot.facing.x, 0.0, spot.facing.y))
		actor.set_lod(NpcSimActor.Lod.ANIMATED)
		for _i: int in 165 if spot.hauls else 40:
			actor.advance(1.0 / 30.0)
			await get_tree().process_frame
		_camera.make_current()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		_failed = image.save_jpg("%s/todos_%s.jpg" % [_folder, spot.id]) != OK or _failed
		actor.queue_free()


func _height(x: float, z: float) -> float:
	return _world.get_region().height_at(x, z)


func _body_at(point: Vector2) -> Vector3:
	return Vector3(point.x, _height(point.x, point.y) + NpcDirector.BODY_OFFSET, point.y)


func _shoot(index: int) -> void:
	var who: String = SHOTS[index][0]
	var eye: Vector3 = SHOTS[index][1]
	var gap: int = SHOTS[index][2]
	var photos: int = PHOTOS.get(who, 4)
	if OS.get_cmdline_user_args().has(MOVIE_ARG):
		photos = MOVIE_FRAMES.get(index, 0)
		gap = 1
		if photos == 0:
			return
	await get_tree().process_frame
	var goal: Vector3 = _director.get_goal(StringName(who))
	_world.get_player().global_position = goal + eye + Vector3(0.0, 0.5, 0.0)
	_director.teleport_to_goal()
	_camera.global_position = goal + eye
	var target: Vector3 = goal + Vector3(3.6, 0.4, 0.0) if who == "npc_vecino_02" else goal
	_camera.look_at(target - Vector3(0.0, 0.35, 0.0))
	for _i: int in 45:
		await get_tree().process_frame
	_camera.make_current()
	for photo: int in photos:
		for _i: int in gap:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		_failed = image.save_jpg("%s/%d_%03d.jpg" % [_folder, index, photo]) != OK or _failed

	var calls: int = RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
	)
	print("OFICIOS %s llamadas=%d" % [who, calls])


func _output() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(OUT_ARG):
			return argument.substr(OUT_ARG.length())
	return DEFAULT_OUTPUT
