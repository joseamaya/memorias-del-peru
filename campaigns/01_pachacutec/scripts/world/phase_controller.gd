class_name PhaseController
extends Node
## Lleva la fase del mundo a la región: vecinos, rutinas, objetos y lugares que
## se pueden descubrir. No recarga ningún sector.
##
## Los datos de cada sector están en `data/sector_phases/`. Un sector sin archivo
## no cambia con la fase.

const PHASES_DIR: String = "res://campaigns/01_pachacutec/data/sector_phases"
const PROPS_NODE: String = "PhaseProps"
## Más lejos no se dibujan: son bultos pequeños y desde la plaza no se distinguen.
const PROP_VISIBLE_DISTANCE: float = 80.0

var _world: RegionWorld = null
var _population: CityPopulation = null
var _session: CampaignSession = null
var _sets: Array[SectorPhaseSet] = []
var _index: int = 0
var _conditions: Dictionary[StringName, int] = {}
var _autosave_armed: bool = false
var _autosave_pending: bool = false
var _refresh_pending: bool = false


func setup(world: RegionWorld, population: CityPopulation, session: CampaignSession) -> void:
	_world = world
	_population = population
	_session = session
	for file_name: String in ResourceLoader.list_directory(PHASES_DIR):
		if file_name.ends_with(".tres"):
			var phase_set: SectorPhaseSet = load(PHASES_DIR.path_join(file_name)) as SectorPhaseSet
			if phase_set != null:
				_sets.append(phase_set)
	world.get_streamer().sector_loaded.connect(_on_sector_loaded)
	var state: WorldStateService = WorldStateService.instance()
	if state == null:
		return
	state.phase_changed.connect(_on_phase_changed)
	state.flag_changed.connect(_on_flag_changed)
	_apply(state.get_phase())


## Desde aquí, cada cambio de fase guarda la partida. Se llama al terminar de
## restaurar: cargar una ranura manual no debe pisar la automática.
func arm_autosave() -> void:
	_autosave_armed = true


func is_autosave_pending() -> bool:
	return _autosave_pending


## Índice de la fase aplicada.
func get_phase_index() -> int:
	return _index


## Objetos de fase visibles en un sector cargado.
func get_prop_count(sector: StringName) -> int:
	var node: Node3D = _world.get_streamer().get_loaded_node(sector)
	var props: Node = node.get_node_or_null(PROPS_NODE) if node != null else null
	return props.get_child_count() if props != null else 0


## Aplica ya las decisiones pendientes, sin esperar al siguiente fotograma.
func refresh() -> void:
	_apply(WorldPhases.ORDER[_index])


## Pide aplicarlas en cuanto nadie converse ni esté en una sala.
func request_refresh() -> void:
	_refresh_pending = true


## El cambio suele llegar en mitad de una conversación. Se guarda cuando termina,
## con la misma regla que el guardado manual.
func _process(_delta: float) -> void:
	if _refresh_pending and not _world.get_dialogue().is_active():
		if not _world.get_interiors().is_inside():
			_apply(WorldPhases.ORDER[_index])
	if _autosave_pending and _session.get_save_block_reason() == &"":
		_autosave_pending = false
		_session.save_auto()


func _on_phase_changed(phase: StringName) -> void:
	var previous: int = _index
	_apply(phase)
	# Solo al avanzar: empezar otra partida borra el estado y vuelve a la paz, y
	# eso no debe pisar la partida guardada.
	_autosave_pending = _autosave_armed and _index > previous


## Las decisiones cambian quién está en la calle, dentro de la misma fase. Nadie
## desaparece delante del jugador: espera a que termine de hablar y salga de casa.
func _on_flag_changed(key: StringName, value: int) -> void:
	if value != 0 and WorldPhases.DECISION_FLAGS.has(key):
		_refresh_pending = true
		_autosave_pending = _autosave_armed


func _apply(phase: StringName) -> void:
	var index: int = WorldPhases.index_of(phase)
	if index < 0:
		push_error("Fase del mundo desconocida: «%s»" % phase)
		return
	_index = index
	var discovery: DiscoveryService = _world.get_discovery()
	if discovery != null:
		discovery.world_stage = index
	var state: WorldStateService = WorldStateService.instance()
	if state != null:
		_conditions = WorldPhases.conditions_for(index, state)
	_refresh_pending = false
	var absent: Array[StringName] = CityPopulation.get_gone(_conditions)
	for phase_set: SectorPhaseSet in _sets:
		var entry: SectorPhaseEntry = phase_set.get_entry(phase)
		if entry != null:
			absent.append_array(entry.get_absent(_conditions))
		_rebuild_props(phase_set, _world.get_streamer().get_loaded_node(phase_set.sector))
	var director: NpcDirector = _population.get_director() if _population != null else null
	if director != null:
		director.world_conditions.merge(_conditions, true)
		director.set_absent(absent)


func _on_sector_loaded(id: StringName, node: Node3D) -> void:
	for phase_set: SectorPhaseSet in _sets:
		if phase_set.sector == id:
			_rebuild_props(phase_set, node)


func _rebuild_props(phase_set: SectorPhaseSet, sector: Node3D) -> void:
	if sector == null:
		return
	var previous: Node = sector.get_node_or_null(PROPS_NODE)
	if previous != null:
		sector.remove_child(previous)
		previous.queue_free()
	var entry: SectorPhaseEntry = phase_set.get_entry(WorldPhases.ORDER[_index])
	if entry == null or entry.props.is_empty():
		return
	var root: Node3D = Node3D.new()
	root.name = PROPS_NODE
	sector.add_child(root)
	for prop: PhaseProp in entry.props:
		if prop.matches(_conditions):
			_add_prop(prop, root)


func _add_prop(prop: PhaseProp, root: Node3D) -> void:
	if prop.scene != null:
		_add_model(prop, root)
		return
	var box: BoxMesh = BoxMesh.new()
	box.size = prop.size
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = String(prop.id)
	mesh.mesh = box
	mesh.material_override = BlockoutKit.material(prop.color)
	mesh.visibility_range_end = PROP_VISIBLE_DISTANCE
	root.add_child(mesh)
	var point: Vector3 = root.to_global(Vector3(prop.position.x, 0.0, prop.position.y))
	point.y = _world.get_region().height_at(point.x, point.z) + prop.size.y * 0.5
	mesh.global_position = point
	mesh.rotation_degrees.y = prop.yaw_degrees


func _add_model(prop: PhaseProp, root: Node3D) -> void:
	var piece: MeshInstance3D = PropModel.fitted(prop.scene, prop.size)
	piece.name = String(prop.id)
	piece.visibility_range_end = PROP_VISIBLE_DISTANCE
	root.add_child(piece)
	var point: Vector3 = root.to_global(Vector3(prop.position.x, 0.0, prop.position.y))
	point.y = _world.get_region().height_at(point.x, point.z) - PropModel.SINK
	piece.global_position = point
	piece.rotation_degrees.y = prop.yaw_degrees
