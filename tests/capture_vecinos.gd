extends Node
## Fotografía a los vecinos en el arrabal: retrato a distancia de conversación,
## cuerpo entero, sus gestos y el elenco completo.
##
##   godot --path . --resolution 1280x720 \
##       res://tests/scenes/capture_vecinos.tscn -- --out=/carpeta

const WORLD_SCENE: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const DATA: String = "res://campaigns/01_pachacutec/data/npcs/%s.tres"
const NPCS: Array[String] = [
	"npc_curaca",
	"npc_tejedora",
	"npc_molendera",
	"npc_vecina_pirca",
	"npc_madre",
	"npc_hermana",
	"npc_vecino_pirca",
	"npc_agricultor",
	"npc_mensajero",
	"npc_principal",
	"npc_anciano",
	"npc_nino",
]
## Vecinos sin nombre, uno por aspecto.
const STREET: Array[String] = [
	"npc_vecino_01",
	"npc_vecino_02",
	"npc_vecino_03",
	"npc_vecino_04",
	"npc_vecino_05",
	"npc_vecino_06",
	"npc_vecino_07",
	"npc_vecino_08",
]
const GESTURES: Array[StringName] = [&"idle", &"converse", &"work", &"rest", &"walk"]
const DEFAULT_OUTPUT: String = "res://build/evidencia/vecinos"
const OUT_ARG: String = "--out="
const CENTER: Vector2 = Vector2(1200.0, 400.0)
const SETTLE_FRAMES: int = 600
## Hierba abierta delante de la casa, en coordenadas locales de S1.
const SPOT: Vector2 = Vector2(-97.0, -106.0)
const GAP: float = 1.3
const PER_ROW: int = 4

var _world: RegionWorld = null
var _camera: Camera3D = null
var _folder: String = ""
var _failed: bool = false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("capture_vecinos")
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
	for label: Node in _world.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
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
	for start: int in range(0, NPCS.size(), PER_ROW):
		await _group("elenco_%d" % start, NPCS.slice(start, start + PER_ROW), &"idle")
	for start: int in range(0, STREET.size(), PER_ROW):
		await _group("calle_%d" % start, STREET.slice(start, start + PER_ROW), &"idle")
	for gesture: StringName in GESTURES:
		for start: int in range(0, NPCS.size(), PER_ROW):
			var who: Array[String] = NPCS.slice(start, start + PER_ROW)
			await _group("gesto_%s_%d" % [gesture, start], who, gesture)
	print("VECINOS_CAPTURE_FAIL" if _failed else "VECINOS_CAPTURE_OK %s" % _folder)
	_world.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if _failed else 0)


func _portraits() -> void:
	for npc: String in NPCS:
		var actor: NpcSimActor = _place(npc, 0.0, &"converse")
		var feet: Vector3 = actor.position - Vector3.UP * NpcDirector.BODY_OFFSET
		await _shoot("retrato_" + npc, feet + Vector3(0.55, 1.5, 1.35), feet + Vector3.UP * 1.36)
		await _shoot("entero_" + npc, feet + Vector3(-1.0, 1.4, 2.9), feet + Vector3.UP * 0.8)
		await _shoot("espalda_" + npc, feet + Vector3(1.3, 1.5, -2.6), feet + Vector3.UP * 0.8)
		actor.free()


func _group(title: String, who: Array[String], gesture: StringName) -> void:
	var actors: Array[NpcSimActor] = []
	for index: int in who.size():
		actors.append(_place(who[index], GAP * (index - (who.size() - 1) * 0.5), gesture))
	var feet: Vector3 = _ground(SPOT)
	await _shoot(title, feet + Vector3(0.8, 1.5, 4.4), feet + Vector3.UP * 0.75)
	for actor: NpcSimActor in actors:
		actor.free()


func _place(npc: String, side: float, gesture: StringName) -> NpcSimActor:
	var actor: NpcSimActor = NpcSimActor.new()
	actor.setup(load(DATA % npc) as NpcDefinition, NpcMover.new())
	add_child(actor)
	actor.position = _ground(SPOT + Vector2(side, 0.0)) + Vector3.UP * NpcDirector.BODY_OFFSET
	actor.set_lod(NpcSimActor.Lod.ANIMATED)
	if gesture == &"walk":
		var from: Vector3 = actor.position
		actor.mover.set_path(PackedVector3Array([from + Vector3(0.0, 0.0, 40.0)]))
		actor.advance(0.01)
		actor.position = from
	else:
		actor.set_task(gesture, actor.position + Vector3.BACK * 4.0)
	return actor


func _shoot(title: String, eye: Vector3, target: Vector3) -> void:
	_world.get_player().global_position = eye + Vector3(0.0, -1.4, 3.0)
	_camera.global_position = eye
	_camera.look_at(target)
	_camera.make_current()
	for _i: int in 24:
		await get_tree().process_frame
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
