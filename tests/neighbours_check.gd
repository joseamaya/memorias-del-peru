extends SceneTree
## Vecinos que trabajan y conversan (F4 4.2.5): parejas frente a frente, nadie
## dentro de otro, y un paseo de cinco minutos con frases espaciadas.

const SCENE_PATH: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const SETTLE_FRAMES: int = 600
## Radio de la cápsula por dos: menos sería un cuerpo dentro de otro.
const MIN_GAP: float = 0.7
const HOURS: Array[int] = [7, 10, 13, 16, 18, 22]
const STROLL_SECONDS: float = 300.0
const STROLL_STEP: float = 0.1
const WALK_SPEED: float = 2.6
const STROLL: Array[StringName] = [&"arrabal", &"arrabal_calle", &"mercado", &"plaza"]
const SEE_DISTANCE: float = 25.0

var _steps: CheckSteps = CheckSteps.new()
var _spoken: Array[StringName] = []
var _spoken_at: Array[float] = []
var _speakers: Array[StringName] = []
var _elapsed: float = 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveSandbox.use("neighbours_check")
	WorldStateService.instance().clear()
	CampaignStateService.instance().clear()
	WorldClockService.instance().set_time(1, 480)
	var world: RegionWorld = await _spawn()
	if world != null:
		for phase: StringName in [WorldPhases.PAZ, WorldPhases.NOTICIA, WorldPhases.GUERRA]:
			WorldPhases.advance_to(phase)
			for hour: int in HOURS:
				await _check_hour(world, phase, hour)
		# La misma noticia, con el barrio avisado (M02): el arrabal se llena.
		WorldStateService.instance().clear()
		WorldPhases.advance_to(WorldPhases.NOTICIA)
		WorldStateService.instance().set_flag(WorldPhases.NEWS_FLAG, WorldPhases.NEWS_EVERYONE)
		for hour: int in HOURS:
			await _check_hour(world, &"avisados", hour)
		WorldStateService.instance().clear()
		await _check_arrival(world)
		await _check_stroll(world)
		_check_silence(world)
		world.queue_free()
		await process_frame
	WorldStateService.instance().clear()
	var ok: bool = _steps.is_ok()
	_steps.report("NEIGHBOURS")
	quit(0 if ok else 1)


func _check_hour(world: RegionWorld, phase: StringName, hour: int) -> void:
	var director: NpcDirector = await _set_hour(world, hour)
	var outside: Array[StringName] = []
	for npc: NpcDefinition in director.get_definitions():
		if not director.is_indoors(npc.id):
			outside.append(npc.id)
	var crowded: String = ""
	var apart: String = ""
	for index: int in outside.size():
		var id: StringName = outside[index]
		var here: Vector3 = director.get_goal(id)
		for other: int in range(index + 1, outside.size()):
			if here.distance_to(director.get_goal(outside[other])) < MIN_GAP:
				crowded += "%s-%s " % [id, outside[other]]
		var partner: StringName = director.posts.get_partner(id)
		if partner != &"" and here.distance_to(director.get_goal(partner)) > 1.7:
			apart += "%s-%s " % [id, partner]
	_steps.check("%s %d h: nadie encima de otro %s" % [phase, hour, crowded], crowded == "")
	_steps.check("%s %d h: parejas juntas %s" % [phase, hour, apart], apart == "")


## Al cambiar de franja se llega andando; solo entonces se conversa, cara a cara.
func _check_arrival(world: RegionWorld) -> void:
	var director: NpcDirector = await _set_hour(world, 11)
	var goal: Vector3 = director.get_goal(&"npc_nino")
	world.get_player().global_position = goal + Vector3(6.0, 0.5, 0.0)
	# De las 11 a las 17: el muchacho vuelve a la calle y conversa allí.
	WorldClockService.instance().set_time(1, 1021)
	await process_frame
	await process_frame
	var actor: NpcSimActor = director.get_node_or_null("npc_nino") as NpcSimActor
	_steps.check("camina sin gesto de tarea", actor.get_shown_activity() != NpcPosts.CONVERSE)
	world.get_population().set_process(false)
	director.set_process(false)
	world.get_player().global_position = director.get_goal(&"npc_nino") + Vector3(5.0, 0.5, 0.0)
	for _i: int in 40:
		director.advance(5.0)
		director.update_lod()
	director.advance(0.4)
	var other: NpcSimActor = director.get_node_or_null("npc_vecino_08") as NpcSimActor
	_steps.check("llega y conversa", actor.get_shown_activity() == NpcPosts.CONVERSE)
	_steps.check("su pareja está", other != null)
	if other != null:
		var way: Vector3 = (other.position - actor.position).normalized()
		_steps.check("cara a cara", (-actor.basis.z).dot(Vector3(way.x, 0.0, way.z)) > 0.9)
	world.get_population().set_process(true)
	director.set_process(true)


## Cinco minutos andando por el arrabal, el mercado y la plaza.
func _check_stroll(world: RegionWorld) -> void:
	var director: NpcDirector = await _set_hour(world, 9)
	var barks: NpcBarks = world.get_population().get_barks()
	barks.spoken.connect(_on_spoken)
	for node: Node in [world.get_population(), director, barks]:
		node.set_process(false)
	var points: Array[Vector3] = []
	for npc: StringName in [&"npc_vecino_07", &"npc_vecino_14", &"npc_molendera", &"npc_anciano"]:
		points.append(director.get_goal(npc) + Vector3(3.0, 0.0, 0.0))
	var walker: Node3D = Node3D.new()
	root.add_child(walker)
	walker.global_position = points[0]
	director.set_target(walker)
	var seen: Dictionary[StringName, int] = {&"work": 0, &"converse": 0}
	var goal: int = 0
	while _elapsed < STROLL_SECONDS:
		walker.global_position = walker.global_position.move_toward(
			points[goal], WALK_SPEED * STROLL_STEP
		)
		if walker.global_position.distance_to(points[goal]) < 0.1 and _wait_at(goal):
			goal = (goal + 1) % points.size()
		director.advance(STROLL_STEP, STROLL_STEP)
		director.update_lod()
		barks.advance(STROLL_STEP)
		_elapsed += STROLL_STEP
		_look_around(director, walker.global_position, seen)
	director.set_target(world.get_player())
	walker.queue_free()
	for node: Node in [world.get_population(), director, barks]:
		node.set_process(true)
	_steps.check("se ve trabajar", seen[&"work"] >= 3)
	_steps.check("se ve conversar", seen[&"converse"] >= 4)
	_check_spoken()


func _check_spoken() -> void:
	print("PASEO frases=", _spoken.size(), " ", _spoken)
	_steps.check("se oye algo", _spoken.size() >= 6)
	_steps.check("sin atropellarse", _spoken.size() <= 40)
	var repeated: bool = false
	var hurried: bool = false
	for index: int in range(1, _spoken.size()):
		repeated = repeated or _spoken[index] == _spoken[index - 1]
		var is_reply: bool = String(_spoken[index]) == String(_spoken[index - 1]) + "_R"
		var gap: float = _spoken_at[index] - _spoken_at[index - 1]
		hurried = hurried or (not is_reply and gap < NpcBarks.MIN_SILENCE)
	_steps.check("ninguna frase seguida", not repeated)
	_steps.check("silencio entre frases", not hurried)
	var replied: bool = false
	for line: StringName in _spoken:
		replied = replied or String(line).ends_with("_R")
	_steps.check("alguien contesta", replied)
	_steps.check("hablan varios", _count_unique(_speakers) >= 3)


func _check_silence(world: RegionWorld) -> void:
	var barks: NpcBarks = world.get_population().get_barks()
	var city: CuscoBlockout = world.get_streamer().get_loaded_node(&"s1_cusco") as CuscoBlockout
	world.get_interiors().enter(city.get_interior_doors()[0])
	var before: int = _spoken.size()
	barks.advance(60.0)
	barks.advance(60.0)
	_steps.check("nadie habla mientras está en casa", _spoken.size() == before)
	_steps.check("sin frase en pantalla", not barks.is_speaking())
	world.get_interiors().exit()


func _on_spoken(id: StringName, line: StringName) -> void:
	_spoken.append(line)
	_spoken_at.append(_elapsed)
	_speakers.append(id)


## Se para un rato en cada sitio, como quien mira.
func _wait_at(goal: int) -> bool:
	return fmod(_elapsed, STROLL_SECONDS / float(STROLL.size())) < STROLL_STEP or goal < 0


func _look_around(director: NpcDirector, eye: Vector3, seen: Dictionary[StringName, int]) -> void:
	for child: Node in director.get_children():
		var actor: NpcSimActor = child as NpcSimActor
		if actor == null or not actor.is_animated() or actor.has_meta(&"visto"):
			continue
		if actor.global_position.distance_to(eye) > SEE_DISTANCE:
			continue
		var activity: StringName = actor.get_shown_activity()
		if activity == &"work" or activity == NpcPosts.CONVERSE:
			actor.set_meta(&"visto", true)
			seen[activity] += 1


func _count_unique(ids: Array[StringName]) -> int:
	var unique: Dictionary[StringName, bool] = {}
	for id: StringName in ids:
		unique[id] = true
	return unique.size()


func _set_hour(world: RegionWorld, hour: int) -> NpcDirector:
	var director: NpcDirector = world.get_population().get_director()
	WorldClockService.instance().set_time(1, hour * 60)
	for _i: int in 3:
		await process_frame
	director.teleport_to_goal()
	director.update_lod()
	return director


func _spawn() -> RegionWorld:
	var world: RegionWorld = (load(SCENE_PATH) as PackedScene).instantiate() as RegionWorld
	root.add_child(world)
	for _i: int in SETTLE_FRAMES:
		await process_frame
		if world.get_population() != null and world.get_population().is_built():
			# Las rutas necesitan el navmesh sincronizado.
			for _j: int in 60:
				await process_frame
			return world
	_steps.check("mundo listo", false)
	return null
