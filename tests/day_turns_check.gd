extends SceneTree
## Jornadas de los vecinos: cada día se reparten de otra manera y dicen otras
## cosas, en cada fase, también quien pide un encargo; nadie acaba encima de otro,
## en un muro ni en el agua, y al despertar cada uno está ya en su sitio de hoy.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const WAIT_FRAMES: int = 6000
const HOURS: Array[int] = [8, 13, 18]
const MIN_GAP: float = 0.7
const WATER_HALF: float = 0.45
## Medio ancho del río regional más un paso de margen.
const RIVER_HALF: float = CampaignRegion.RIVER_WIDTH * 0.5 + 0.5
## Vecinos que de un día al siguiente cambian de sitio o de tarea, como mínimo.
const MIN_CHANGED: int = 10

var _steps: CheckSteps = CheckSteps.new()
var _world: RegionWorld = null
var _director: NpcDirector = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("day_turns_check")
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	WorldClockService.instance().set_time(1, 480)
	_world = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(_world)
	for _i: int in WAIT_FRAMES:
		await process_frame
		if _world.get_population() != null and _world.get_population().is_built():
			break
	_director = _world.get_population().get_director()
	for phase: StringName in [WorldPhases.PAZ, WorldPhases.NOTICIA, WorldPhases.GUERRA]:
		WorldPhases.advance_to(phase)
		await _check_phase(phase)
	_check_hauls()
	await _check_talks()
	await _check_wake()
	_world.queue_free()
	await process_frame
	WorldStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("DAY_TURNS")
	quit(0 if ok else 1)


func _check_phase(phase: StringName) -> void:
	var before: Dictionary[StringName, String] = {}
	var said: Array[StringName] = []
	var today: Dictionary[StringName, String] = {}
	for day: int in range(1, WorldPhases.DAY_TURNS + 2):
		today = {}
		for hour: int in HOURS:
			WorldClockService.instance().set_time(day, hour * 60)
			for _i: int in 3:
				await process_frame
			_check_places("%s día %d, %d h" % [phase, day, hour])
			for npc: NpcDefinition in _director.get_definitions():
				var place: String = (
					"%s/%s " % [_director.get_anchor(npc.id), _director.posts.get_activity(npc.id)]
				)
				today[npc.id] = today.get(npc.id, "") + place
		var lines: Array[StringName] = _lines()
		if not before.is_empty():
			var changed: int = 0
			for id: StringName in today:
				changed += 1 if today[id] != before[id] else 0
			print("JORNADA %s día %d: cambian %d de %d" % [phase, day, changed, today.size()])
			_steps.check("%s día %d: el barrio cambia" % [phase, day], changed >= MIN_CHANGED)
			_steps.check("%s día %d: otras frases" % [phase, day], lines != said)
		before = today
		said = lines


func _lines() -> Array[StringName]:
	var catalog: BarkCatalog = _world.get_population().get_barks().catalog
	var result: Array[StringName] = []
	for activity: StringName in [&"work", &"converse"]:
		result.append_array(catalog.find_set(activity, _director.world_conditions).lines)
	return result


func _check_places(title: String) -> void:
	var problems: String = ""
	var goals: Dictionary[StringName, Vector3] = {}
	var space: PhysicsDirectSpaceState3D = _world.get_world_3d().direct_space_state
	var origin: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
	var gates: Array[Vector2] = CuscoCanal.crossings()
	for npc: NpcDefinition in _director.get_definitions():
		if _director.is_indoors(npc.id):
			continue
		var goal: Vector3 = _director.get_goal(npc.id)
		for other: StringName in goals:
			if goal.distance_to(goals[other]) < MIN_GAP:
				problems += "%s sobre %s; " % [npc.id, other]
		goals[npc.id] = goal
		var flat: Vector2 = Vector2(goal.x - origin.x, goal.z - origin.z)
		if CuscoCanal.is_wet(flat, WATER_HALF, gates):
			problems += "%s en el agua; " % npc.id
		if absf(goal.z - _world.get_region().get_river_z(goal.x)) < RIVER_HALF:
			problems += "%s en el río; " % npc.id
		var query: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
		query.position = goal
		query.collision_mask = 1
		if not space.intersect_point(query, 1).is_empty():
			problems += "%s dentro de algo; " % npc.id
	_steps.check("%s: sitios libres %s" % [title, problems], problems == "")


## Entre los dos extremos de un acarreo no hay muros ni agua.
func _check_hauls() -> void:
	var space: PhysicsDirectSpaceState3D = _world.get_world_3d().direct_space_state
	var region: CampaignRegion = _world.get_region()
	var origin: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
	var problems: String = ""
	for spot: WorkSpot in _director.posts.spots.values():
		for share: int in 11 if spot.hauls else 1:
			var flat: Vector2 = spot.at.lerp(spot.haul_to, float(share) * 0.1)
			var query: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
			var height: float = region.height_at(flat.x, flat.y)
			query.position = Vector3(flat.x, height + 0.6, flat.y)
			query.collision_mask = 1
			var wet: bool = CuscoCanal.is_wet(
				flat - Vector2(origin.x, origin.z), WATER_HALF, CuscoCanal.crossings()
			)
			if wet or not space.intersect_point(query, 1).is_empty():
				problems += "%s al %d0 %%; " % [spot.id, share]
	_steps.check("puestos y acarreos despejados %s" % problems, problems == "")


## Con lo mismo pendiente, quien tiene un encargo lo pide cada día de otra manera.
func _check_talks() -> void:
	var dialogue: DialoguePresenter = _world.get_dialogue()
	for id: StringName in [&"m01_molendera", &"m01_agricultor", &"m02_curaca_dudas"]:
		var heard: Array[StringName] = []
		for day: int in range(1, WorldPhases.DAY_TURNS + 1):
			WorldClockService.instance().set_time(day, 480)
			for _i: int in 3:
				await process_frame
			_steps.check("%s día %d: conversa" % [id, day], dialogue.start(id))
			var line: StringName = dialogue.runner.get_current_text_key()
			_steps.check("%s día %d: otra frase" % [id, day], not heard.has(line))
			heard.append(line)
			# La última opción siempre es la de marcharse.
			while dialogue.is_active():
				var options: int = dialogue.runner.get_visible_choices().size()
				if options > 0:
					dialogue.runner.choose(options - 1)
				else:
					dialogue.runner.advance()
			await process_frame


## Dormir recoloca a todos en su sitio de hoy, no en el de ayer.
func _check_wake() -> void:
	WorldClockService.instance().set_time(1, 1300)
	for _i: int in 3:
		await process_frame
	_world.get_session().rest_until_morning()
	var wrong: String = ""
	for npc: NpcDefinition in _director.get_definitions():
		var at: Vector3 = _director.get_npc_position(npc.id)
		wrong += "" if at.distance_to(_director.get_goal(npc.id)) < 0.1 else "%s " % npc.id
	_steps.check("al despertar es otro día", WorldClockService.instance().get_day() == 2)
	var turn: int = _director.world_conditions[WorldPhases.DAY_KEY]
	_steps.check("con la jornada de hoy", turn == WorldPhases.turn_of(2))
	_steps.check("cada uno en su sitio %s" % wrong, wrong == "")
