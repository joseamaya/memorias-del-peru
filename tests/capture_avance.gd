extends Node
## Graba los planos del avance corto, fotograma a fotograma (docs/avance_corto.md).
##
##   godot --path . --disable-vsync --fixed-fps 30 --resolution 320x180 \
##       res://tests/scenes/capture_avance.tscn -- --out=/carpeta --tam=1080x1920
##
## `--solo=1,4a` graba solo esos planos y `--prueba` guarda tres fotogramas de
## cada uno. El tamaño lo da `--tam`, no la ventana: el mundo vive en un
## SubViewport, así que cabe un vertical de 1920 en cualquier pantalla.

const WORLD_SCENE: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const DEFAULT_OUTPUT: String = "res://build/avance/planos"
const CENTER: Vector2 = Vector2(1200.0, 400.0)
const FPS: int = 30
const SETTLE_FRAMES: int = 24
const WARM_FRAMES: int = 5
## El vertical necesita más ángulo para que quepa lo mismo a lo ancho.
const TALL_FOV: float = 1.3
const WALL: StringName = &"pirca_norte"
const MOTHER_DIALOGUE: StringName = &"m03_madre"
## Cada plano: segundos, día, hora, fase, cámara al empezar y al acabar (X y Z
## locales de S1, altura sobre el suelo), adónde mira y ángulo.
const SHOTS: Dictionary[String, Array] = {
	"1":
	[
		3.0,
		1,
		8.5,
		&"paz",
		Vector3(59.0, 1.3, -38.9),
		Vector3(58.6, 1.3, -39.5),
		Vector3(56.6, 0.75, -42.6),
		42.0
	],
	"2":
	[
		3.0,
		1,
		7.4,
		&"paz",
		Vector3(-154.0, 5.0, 124.0),
		Vector3(-151.0, 4.6, 121.0),
		Vector3(-62.0, 1.0, 58.0),
		48.0
	],
	"3":
	[
		3.0,
		1,
		8.5,
		&"paz",
		Vector3(-89.9, 1.6, -138.0),
		Vector3(-89.7, 1.6, -138.4),
		Vector3(-88.2, 0.45, -142.0),
		58.0
	],
	"4a":
	[
		1.4,
		1,
		8.5,
		&"paz",
		Vector3(-107.4, 1.4, -102.2),
		Vector3(-107.7, 1.4, -102.6),
		Vector3(-110.6, 0.9, -107.1),
		40.0
	],
	"4b":
	[
		1.4,
		1,
		8.5,
		&"paz",
		Vector3(-72.8, 1.4, 53.2),
		Vector3(-72.5, 1.4, 53.6),
		Vector3(-69.7, 0.9, 57.3),
		40.0
	],
	"4c":
	[
		1.4,
		1,
		8.5,
		&"paz",
		Vector3(-52.0, 1.5, 55.0),
		Vector3(-53.0, 1.5, 55.4),
		Vector3(-70.0, 1.0, 60.0),
		34.0
	],
	"5":
	[
		3.0,
		2,
		16.5,
		&"noticia",
		Vector3(1.5, 1.45, 13.1),
		Vector3(1.1, 1.45, 12.6),
		Vector3(-1.6, 1.05, 9.7),
		42.0
	],
	"6":
	[
		4.0,
		2,
		17.65,
		&"noticia",
		Vector3(-109.0, 1.7, -92.2),
		Vector3(-110.5, 1.7, -92.3),
		Vector3(-413.0, 6.0, -117.0),
		36.0
	],
	"7":
	[
		3.0,
		1,
		16.5,
		&"guerra",
		Vector3(4.0, 1.7, 14.0),
		Vector3(3.7, 1.7, 16.0),
		Vector3(0.0, 4.5, 80.0),
		40.0
	],
	"8":
	[
		5.0,
		2,
		11.0,
		&"guerra",
		Vector3(-113.6, 1.6, -86.9),
		Vector3(-113.4, 1.6, -86.6),
		Vector3(-111.8, 1.15, -84.0),
		30.0
	],
	"9":
	[
		3.0,
		1,
		16.6,
		&"guerra",
		Vector3(-98.0, 1.6, -109.0),
		Vector3(-96.4, 1.6, -110.4),
		Vector3(-88.0, 1.3, -118.0),
		48.0
	],
	"10":
	[
		5.0,
		1,
		16.6,
		&"guerra",
		Vector3(-154.0, 5.0, 124.0),
		Vector3(-154.0, 6.5, 124.0),
		Vector3(-60.0, 3.0, 40.0),
		50.0
	],
}

var _size: Vector2i = Vector2i(1080, 1920)
var _folder: String = DEFAULT_OUTPUT
var _only: PackedStringArray = PackedStringArray()
var _sketch: bool = false
var _view: SubViewport = null
var _world: RegionWorld = null
var _camera: Camera3D = null
var _layers: Array[CanvasLayer] = []
var _failed: bool = false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# Sin foco, el jugador no captura el ratón de quien esté usando el equipo.
	get_window().unfocusable = true
	_read_arguments()
	DirAccess.make_dir_recursive_absolute(_folder)
	# Que Godot no importe miles de fotogramas la próxima vez que se abra.
	FileAccess.open(_folder.path_join(".gdignore"), FileAccess.WRITE)
	SaveSandbox.use("capture_avance_%s" % "_".join(_only))
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	await _open_world()
	for id: String in SHOTS:
		if _only.is_empty() or _only.has(id):
			await _record(id)
	print("AVANCE_CAPTURE_FAIL" if _failed else "AVANCE_CAPTURE_OK %s" % _folder)
	_view.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if _failed else 0)


func _read_arguments() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_folder = argument.trim_prefix("--out=")
		elif argument.begins_with("--solo="):
			_only = argument.trim_prefix("--solo=").split(",")
		elif argument.begins_with("--tam="):
			var parts: PackedStringArray = argument.trim_prefix("--tam=").split("x")
			_size = Vector2i(parts[0].to_int(), parts[1].to_int())
		elif argument == "--prueba":
			_sketch = true
	_folder = ProjectSettings.globalize_path(_folder)


func _open_world() -> void:
	_view = SubViewport.new()
	_view.size = _size
	_view.own_world_3d = true
	# Mientras carga y se coloca, no se dibuja: solo cuestan los fotogramas buenos.
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.msaa_3d = Viewport.MSAA_4X
	_view.size_2d_override = Vector2i(1080, 1920) if _is_tall() else Vector2i(1920, 1080)
	_view.size_2d_override_stretch = true
	add_child(_view)
	_world = (load(WORLD_SCENE) as PackedScene).instantiate() as RegionWorld
	_view.add_child(_world)
	while _world.get_population() == null or not _world.get_population().is_built():
		await get_tree().process_frame
	_world.get_player().process_mode = Node.PROCESS_MODE_DISABLED
	WorldClockService.instance().set_paused(true)
	_camera = Camera3D.new()
	_camera.far = 6000.0
	_view.add_child(_camera)
	for node: Node in _world.find_children("*", "CanvasLayer", true, false):
		_layers.append(node as CanvasLayer)


func _is_tall() -> bool:
	return _size.y > _size.x


func _record(id: String) -> void:
	var shot: Array = SHOTS[id]
	var seconds: float = shot[0]
	var day: int = shot[1]
	var hour: float = shot[2]
	var phase: StringName = shot[3]
	var from: Vector3 = shot[4]
	var to: Vector3 = shot[5]
	var aim: Vector3 = shot[6]
	var fov: float = shot[7]
	_camera.fov = fov * (TALL_FOV if _is_tall() else 1.0)
	WorldPhases.advance_to(phase)
	WorldClockService.instance().set_time(day, hour * 60.0)
	# El mundo sigue al jugador: lo lleva al sitio y carga su sector.
	_world.set_process(true)
	_world.get_player().global_position = _at(from) - Vector3(0.0, from.y - 0.2, 0.0)
	for _i: int in SETTLE_FRAMES:
		await get_tree().process_frame
	_world.get_population().get_director().teleport_to_goal()
	_world.set_process(false)
	_world.get_population().get_barks().process_mode = Node.PROCESS_MODE_DISABLED
	for node: Node in _world.find_children("*", "Label3D", true, false):
		(node as Label3D).visible = false
	_prepare(id)
	for step: int in SETTLE_FRAMES:
		if step == SETTLE_FRAMES - WARM_FRAMES:
			_pose(id)
			_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_frame_camera(from, aim)
		await get_tree().process_frame
	var total: int = roundi(seconds * FPS)
	for index: int in total:
		if _sketch and index not in [0, total / 2, total - 1]:
			_act(id, index)
			continue
		var progress: float = float(index) / float(total - 1)
		_act(id, index)
		_frame_camera(from.lerp(to, smoothstep(0.0, 1.0, progress)), aim)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image: Image = _view.get_texture().get_image()
		var path: String = "%s/plano_%s_%04d.jpg" % [_folder, id, index]
		_failed = image.save_jpg(path, 0.94) != OK or _failed
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_finish(id)
	print("AVANCE_PLANO ", id, " ", total)


func _frame_camera(from: Vector3, aim: Vector3) -> void:
	_camera.global_position = _at(from)
	_camera.look_at(_at(aim))
	_camera.make_current()


## Solo la conversación enseña la interfaz del juego.
func _prepare(id: String) -> void:
	var hud: PlayerHud = _world.get_player_hud()
	for layer: CanvasLayer in _layers:
		layer.visible = id == "8" and layer.is_ancestor_of(hud)
	if id == "3":
		WorldStateService.instance().set_change(WALL, 0)
	elif id == "8":
		hud.hint_label.visible = false
		_world.get_dialogue().start(MOTHER_DIALOGUE)
		_world.get_dialogue().runner.advance()


## Quien da la noticia, de pie y hablando, no en su faena de la plaza.
func _pose(id: String) -> void:
	if id != "5":
		return
	_world.get_population().get_director().set_process(false)
	for node: Node in _world.find_children("*", "NpcSimActor", true, false):
		var actor: NpcSimActor = node as NpcSimActor
		if actor.id == &"npc_mensajero":
			actor.set_task(&"converse", _camera.global_position)


## Lo que pasa durante el plano: la pirca sube una hilada por segundo.
func _act(id: String, index: int) -> void:
	if id == "3" and index in [18, 42, 66]:
		var point: WallRepairPoint = _find_wall_point()
		if point != null:
			point.interact(_world.get_player())


func _finish(id: String) -> void:
	_world.get_population().get_director().set_process(true)
	if id == "8":
		_world.get_dialogue().runner.choose(2)


func _find_wall_point() -> WallRepairPoint:
	for node: Node in _world.find_children("*", "WallRepairs", true, false):
		return (node as WallRepairs).get_point(WALL)
	return null


func _at(spot: Vector3) -> Vector3:
	var x: float = CENTER.x + spot.x
	var z: float = CENTER.y + spot.z
	return Vector3(x, _world.get_region().height_at(x, z) + spot.y, z)
