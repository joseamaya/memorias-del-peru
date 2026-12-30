class_name CityPopulation
extends Node3D
## Población de S1 — Cusco: lleva los vecinos de los datos al mundo.
##
## Quién vive en la ciudad, dónde y con qué horario está en
## `data/populations/s1_cusco.tres` y `data/npcs/`; aquí no hay contenido. El
## director de Core hace el resto: horarios, rutas por navmesh y LOD.

## La población terminó de registrarse: la sesión puede aplicar la instantánea
## de los NPC de una partida cargada.
signal built

const POPULATION_PATH: String = "res://campaigns/01_pachacutec/data/populations/s1_cusco.tres"
const BARKS_PATH: String = "res://campaigns/01_pachacutec/data/barks/s1_cusco.tres"

var _world: RegionWorld = null
var _streamer: SectorStreamer = null
var _director: NpcDirector = null
var _definitions: Array[NpcDefinition] = []
var _barks: NpcBarks = null
var _built: bool = false
var _talk_day: int = 0
var _talk_conditions: Dictionary[StringName, int] = {}
## Quien tiene ahora una conversación de misión y no la del día.
var _mission_talk: Dictionary[StringName, bool] = {}


func setup(world: RegionWorld, streamer: SectorStreamer, player: PlayerFPS) -> void:
	_world = world
	_streamer = streamer
	_director = NpcDirector.new()
	_director.name = "NpcDirector"
	add_child(_director)
	_director.set_target(player)


func _process(_delta: float) -> void:
	if not _built:
		_try_build()
		return
	if _director == null:
		return
	var clock: WorldClockService = WorldClockService.instance()
	if clock == null:
		return
	_director.posts.sheltered = _is_battle()
	sync_clock(clock)
	_refresh_talks(clock)


## Hora y jornada: de las dos dependen el sitio de cada vecino y lo que dice.
func sync_clock(clock: WorldClockService) -> void:
	var turn: int = WorldPhases.turn_of(clock.get_day())
	_director.world_conditions[WorldPhases.DAY_KEY] = turn
	if _world.get_dialogue() != null:
		_world.get_dialogue().turn = turn
	_director.set_time(clock.get_minute_of_day())


## Tras un salto de hora, cada vecino aparece ya en su sitio.
func settle(clock: WorldClockService) -> void:
	sync_clock(clock)
	_director.teleport_to_goal()
	_director.update_lod()


func get_director() -> NpcDirector:
	return _director


func get_barks() -> NpcBarks:
	return _barks


func is_built() -> bool:
	return _built


## Grafo de diálogo actual de un NPC con nombre, para pruebas y depuración.
func get_dialogue_id(id: StringName) -> StringName:
	for definition: NpcDefinition in _definitions:
		if definition.id == id:
			return definition.dialogue_id
	return &""


## Cambia el diálogo de un NPC. La misión lo usa al avanzar de etapa.
##
## A quien conversa según el día, la misión le manda mientras dure: pasar la noche
## no le quita la conversación. Vacío se la devuelve a su rutina.
func set_dialogue(id: StringName, dialogue_id: StringName) -> void:
	for definition: NpcDefinition in _definitions:
		if definition.id != id:
			continue
		definition.dialogue_id = dialogue_id
		if not definition.talks.is_empty():
			_mission_talk[id] = dialogue_id != &""
			_apply_talk(definition)
		return


## Quién falta para siempre con [param conditions]. Sale de los datos: vale también
## antes de construir la población.
static func get_gone(conditions: Dictionary[StringName, int]) -> Array[StringName]:
	var result: Array[StringName] = []
	for definition: NpcDefinition in (load(POPULATION_PATH) as PopulationDefinition).npcs:
		if definition.is_gone(conditions):
			result.append(definition.id)
	return result


func get_definition_count() -> int:
	return _definitions.size()


func get_named_count() -> int:
	var count: int = 0
	for definition: NpcDefinition in _definitions:
		if definition.name_key != &"":
			count += 1
	return count


## Cambia la conversación de quien habla según el día y la fase. Solo al cambiar
## uno de los dos, para no pisar lo que ponga una misión.
func _refresh_talks(clock: WorldClockService) -> void:
	var conditions: Dictionary[StringName, int] = _director.world_conditions
	if clock == null or (clock.get_day() == _talk_day and conditions == _talk_conditions):
		return
	_talk_day = clock.get_day()
	_talk_conditions = conditions.duplicate()
	for definition: NpcDefinition in _definitions:
		_apply_talk(definition)


func _apply_talk(definition: NpcDefinition) -> void:
	if not _mission_talk.get(definition.id, false):
		definition.dialogue_id = definition.get_talk(maxi(_talk_day, 1), _talk_conditions)


func _build_barks() -> void:
	_barks = NpcBarks.new()
	_barks.name = "Barks"
	_barks.is_muted = _is_busy
	add_child(_barks)
	_barks.setup(_director, load(BARKS_PATH) as BarkCatalog)


## Nadie comenta nada mientras el jugador conversa, combate o está en una sala.
func _is_busy() -> bool:
	if _world.get_dialogue() != null and _world.get_dialogue().is_active():
		return true
	if _world.get_interiors() != null and _world.get_interiors().is_inside():
		return true
	return _is_battle()


## Mientras se pelea, quien no pelea se queda en casa.
func _is_battle() -> bool:
	var session: CampaignSession = _world.get_session()
	return session != null and session.get_battle() != null and session.get_battle().is_active()


func _try_build() -> void:
	var blockout: CuscoBlockout = _streamer.get_loaded_node(&"s1_cusco") as CuscoBlockout
	if blockout == null or _world == null:
		return
	var population: PopulationDefinition = load(POPULATION_PATH) as PopulationDefinition
	if population == null:
		push_error("No se pudo cargar la población del Cusco: %s" % POPULATION_PATH)
		set_process(false)
		return
	var anchors: Dictionary[StringName, Vector3] = {}
	var region: CampaignRegion = _world.get_region()
	for id: StringName in population.anchors:
		var local: Vector2 = population.anchors[id]
		var world_point: Vector3 = blockout.to_global(Vector3(local.x, 0.0, local.y))
		world_point.y = region.height_at(world_point.x, world_point.z)
		anchors[id] = world_point
	var to_world: Callable = func(local: Vector2) -> Vector2:
		var point: Vector3 = blockout.to_global(Vector3(local.x, 0.0, local.y))
		return Vector2(point.x, point.z)
	for spot: WorkSpot in population.spots:
		var place: WorkSpot = spot.placed(to_world)
		place.finish = SurfaceMaterials.apply_to_model
		_director.posts.spots[spot.id] = place
	_definitions = population.instantiate_npcs()
	# Las anclas son puntos del suelo; el director desplaza a cada NPC por el
	# anillo y necesita la altura del terreno en el punto desplazado.
	var center: Vector3 = CampaignRegion.SECTORS[&"s1_cusco"]
	var passes: Array[Vector3] = CuscoRiver.fords()
	_director.set_ground_sampler(
		func(x: float, z: float) -> float:
			var lift: float = CuscoRiver.lift_at(Vector2(x - center.x, z - center.z), passes)
			return region.height_at(x, z) + lift
	)
	_built = _director.register(_definitions, anchors, population.indoor_anchors)
	if not _built:
		return
	# La primera colocación usa la hora del reloj: al cargar una partida de
	# noche, los NPC no deben aparecer en su casa de día antes de corregirse.
	var clock: WorldClockService = WorldClockService.instance()
	if clock != null:
		sync_clock(clock)
	_refresh_talks(clock)
	_director.teleport_to_goal()
	_director.update_lod()
	_build_barks()
	built.emit()
