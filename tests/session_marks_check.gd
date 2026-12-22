extends SceneTree
## Partida cronometrada (F4 4.2.12): con una sesión abierta, el registro anota el
## comienzo de la primera misión, las decisiones, los lugares y las pausas; sin
## ella no se escribe nada.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const LOG_DIR: String = "user://sesiones_test"
const CODE: String = "MARCAS"
const SETTLE_FRAMES: int = 600
const ERRANDS: Array[StringName] = [&"m01_agua", &"m01_lana", &"m01_maiz", &"m01_pirca"]
const EXPECTED: Array[String] = [
	"\tflag\tm01_etapa=1",
	"\tflag\tm01_fin=1",
	"\tflag\tm02_etapa=1",
	"\tphase\tnoticia",
	"\tpoi\tpoi_22",
	"\tpause",
	"\tresume",
	"\tsession_end",
]

var _steps: CheckSteps = CheckSteps.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("session_marks_check")
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var service: SessionLogService = SessionLogService.instance()
	_steps.check("sesión abierta", service.start(CODE, LOG_DIR))
	var path: String = service.get_log_path()
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	for _i: int in SETTLE_FRAMES:
		await process_frame
		if world.get_population() != null and world.get_population().is_built():
			break
	for flag: StringName in ERRANDS:
		WorldStateService.instance().set_flag(flag, 1)
	await process_frame
	world.get_discovery().discover(&"poi_22")
	paused = true
	await process_frame
	paused = false
	await process_frame
	service.finish("prueba")
	_check_log(FileAccess.get_file_as_string(path))
	world.queue_free()
	await process_frame
	await process_frame
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_DIR))
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("MARKS")
	quit(0 if ok else 1)


## Las marcas están y en el orden en que pasaron.
func _check_log(text: String) -> void:
	var cursor: int = 0
	for mark: String in EXPECTED:
		var at: int = text.find(mark, cursor)
		_steps.check("marca %s" % mark.strip_edges().replace("\t", " "), at >= 0)
		cursor = maxi(at, cursor)
