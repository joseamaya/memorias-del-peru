class_name MissionController
extends Node
## Misiones principales de la campaña 01, una detrás de otra.
##
## Lee `data/missions/catalogo.tres` y avanza cuando las banderas de
## [WorldState] que pide la etapa están puestas. Qué pide, qué dice cada vecino,
## qué fase abre y dónde están los encargos son datos. El diario se reconstruye
## desde las banderas, así que no se serializa aparte.

const CATALOG_PATH: String = "res://campaigns/01_pachacutec/data/missions/catalogo.tres"
const SUBTITLE_SECONDS: float = 6.0
## Escenas que una etapa puede empezar.
const EVENT_DEPARTURE: StringName = &"partida"
const EVENTS: Array[StringName] = [EVENT_DEPARTURE]

var _world: RegionWorld = null
var _population: CityPopulation = null
var _catalog: MissionCatalog = null
var _mission: MissionDefinition = null
var _stage: int = 0
var _spots: MissionSpots = null
var _departure: DepartureColumn = null
var _guide: MissionGuide = null


## Prepara las misiones. Debe llamarse con el mundo y la población ya creados.
func setup(world: RegionWorld, population: CityPopulation) -> void:
	_world = world
	_population = population
	_catalog = load(CATALOG_PATH) as MissionCatalog
	var world_state: WorldStateService = WorldStateService.instance()
	if world_state == null or _catalog == null or _catalog.missions.is_empty():
		push_error("No se pudieron preparar las misiones: %s" % CATALOG_PATH)
		return
	_guide = MissionGuide.new()
	_guide.name = "Guide"
	add_child(_guide)
	_guide.setup(world)
	world_state.flag_changed.connect(_on_flag_changed)
	if population != null:
		if population.is_built():
			_place_spots()
		else:
			# La población puede construirse después de `_restore()`: al cargar
			# una partida avanzada los vecinos todavía no existen y su cambio de
			# conversación se perdería. Se reintenta al construirla.
			population.built.connect(_on_population_built)
	_restore(world_state)


## Misión en curso, o la última si ya se terminaron todas.
func get_mission() -> MissionDefinition:
	return _mission


func get_mission_id() -> StringName:
	return _mission.id if _mission != null else &""


## Etapa de la misión en curso (1 = primera).
func get_stage() -> int:
	return _stage


func has_departure() -> bool:
	return _departure != null and is_instance_valid(_departure)


func get_spots() -> Node3D:
	return _spots


func get_guide() -> MissionGuide:
	return _guide


## Retoma la misión donde se guardó. Una partida nueva empieza en la primera.
func _restore(state: WorldStateService) -> void:
	var current: int = _find_current(state)
	for index: int in current:
		var past: MissionDefinition = _catalog.missions[index]
		# Una misión añadida después de guardar cuenta como hecha si la partida
		# ya va por una posterior. Sin haberla jugado no deja diario.
		var played: bool = state.has_flag(past.stage_flag())
		state.set_flag(past.done_flag(), 1)
		if played:
			_restore_journal(past, past.get_stage_count(), state)
	_mission = _catalog.missions[current]
	_stage = mini(state.get_flag(_mission.stage_flag()), _mission.get_stage_count())
	if state.has_flag(_mission.done_flag()):
		# Terminada antes de tener las etapas de ahora: está en la última.
		_stage = _mission.get_stage_count()
	if _stage < 1:
		_enter_stage(1, false)
		return
	_restore_journal(_mission, _stage, state)
	_follow(_mission.get_stage(_stage))
	_apply_dialogues()
	_advance_phase()


## La misión más avanzada que se empezó; si ya terminó, la siguiente.
func _find_current(state: WorldStateService) -> int:
	for index: int in range(_catalog.missions.size() - 1, -1, -1):
		var mission: MissionDefinition = _catalog.missions[index]
		if state.has_flag(mission.done_flag()):
			return mini(index + 1, _catalog.missions.size() - 1)
		if state.has_flag(mission.stage_flag()):
			return index
	return 0


func _restore_journal(mission: MissionDefinition, last: int, state: WorldStateService) -> void:
	var journal: Journal = _world.get_journal()
	if journal == null:
		return
	for index: int in range(1, last + 1):
		var stage: MissionStage = mission.get_stage(index)
		journal.add_quest(mission.journal_id(stage), stage.title_key, stage.body_key)
		# La etapa actual también puede estar cumplida: al cargar después de
		# ganar Carmenca su entrada no debe volver a aparecer abierta.
		if index < last or state.has_flag(mission.done_flag()):
			journal.complete_quest(mission.journal_id(stage))


func _on_population_built() -> void:
	_place_spots()
	_apply_dialogues()


func _enter_stage(index: int, live: bool) -> void:
	var stage: MissionStage = _mission.get_stage(index)
	if stage == null:
		return
	_stage = index
	var world_state: WorldStateService = WorldStateService.instance()
	if world_state != null:
		world_state.set_flag(_mission.stage_flag(), index)
	var journal: Journal = _world.get_journal()
	if journal != null:
		journal.add_quest(_mission.journal_id(stage), stage.title_key, stage.body_key)
	_follow(stage)
	_advance_phase()
	_set_dialogues(stage)
	if not live:
		return
	if stage.event == EVENT_DEPARTURE:
		_start_departure()
	if stage.notice_key != &"":
		_show_subtitle(stage.notice_key)


func _on_flag_changed(key: StringName, value: int) -> void:
	if value == 0 or _mission == null or _stage < 1:
		return
	var stage: MissionStage = _mission.get_stage(_stage)
	if stage == null or not stage.required_flags.has(key):
		return
	var world_state: WorldStateService = WorldStateService.instance()
	if world_state == null or not stage.is_complete(world_state.get_flags()):
		return
	var journal: Journal = _world.get_journal()
	if journal != null:
		journal.complete_quest(_mission.journal_id(stage))
	if _stage < _mission.get_stage_count():
		_enter_stage(_stage + 1, true)
		return
	world_state.set_flag(_mission.done_flag(), 1)
	var next: int = _catalog.index_of(_mission.id) + 1
	if next < _catalog.missions.size():
		_mission = _catalog.missions[next]
		_enter_stage(1, true)


func _advance_phase() -> void:
	var stage: MissionStage = _mission.get_stage(_stage)
	if stage != null and stage.phase != &"":
		WorldPhases.advance_to(stage.phase)


## Deja a cada vecino con la última conversación que le tocó, desde el principio
## de la campaña hasta la etapa actual.
func _apply_dialogues() -> void:
	if _population == null or _mission == null:
		return
	var current: int = _catalog.index_of(_mission.id)
	for index: int in current + 1:
		var mission: MissionDefinition = _catalog.missions[index]
		var last: int = _stage if index == current else mission.get_stage_count()
		for stage_index: int in range(1, last + 1):
			_set_dialogues(mission.get_stage(stage_index))


func _set_dialogues(stage: MissionStage) -> void:
	if _population == null:
		return
	for npc: StringName in stage.dialogues:
		_population.set_dialogue(npc, stage.dialogues[npc])


func _start_departure() -> void:
	if has_departure():
		return
	var blockout: CuscoBlockout = _get_blockout()
	if blockout == null:
		return
	var region: CampaignRegion = _world.get_region()
	var start: Vector3 = blockout.to_global(Vector3(-2.0, 0.0, 4.0))
	start.y = region.height_at(start.x, start.z)
	_departure = DepartureColumn.new()
	_departure.name = "DepartureColumn"
	add_child(_departure)
	_departure.setup(start, Vector3(-1.0, 0.0, -0.15), region)


func _follow(stage: MissionStage) -> void:
	_guide.follow(stage, _mission.journal_id(stage))


## Mirar un encargo antes de tiempo dice quién lo va a necesitar.
func _on_looked_early(notice_key: StringName) -> void:
	var hud: PlayerHud = _world.get_player_hud()
	if hud != null and notice_key != &"":
		hud.show_hint(tr(String(notice_key)), MissionGuide.NOTICE_SECONDS)


func _show_subtitle(key: StringName) -> void:
	var hud: PlayerHud = _world.get_player_hud()
	if hud != null:
		hud.show_subtitle(tr(String(key)), SUBTITLE_SECONDS)


## Coloca los puntos de encargo. Se llama cuando el sector está cargado.
func _place_spots() -> void:
	var blockout: CuscoBlockout = _get_blockout()
	if blockout == null or _spots != null:
		return
	_spots = MissionSpots.new()
	_spots.name = "MissionSpots"
	add_child(_spots)
	_spots.looked_early.connect(_on_looked_early)
	_spots.build(_catalog, blockout, _world.get_region())


func _get_blockout() -> CuscoBlockout:
	if _world == null:
		return null
	return _world.get_streamer().get_loaded_node(&"s1_cusco") as CuscoBlockout
