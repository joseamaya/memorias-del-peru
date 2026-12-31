class_name DailyErrands
extends Node3D
## Encargos del barrio (F4 4.2.10), cada uno una vez al día y sin prisa. Alguno solo
## está mientras hace falta ([member DailyErrand.needs]).
##
## Se abren al terminar M01 y nunca forman parte de una misión. Solo cabe una
## carga en las manos; se puede devolver a su sitio, y dormir no la quita. Lo que
## se lleva, el día de la última entrega y la cuenta viven en [WorldState].

const ERRANDS_PATH: String = "res://campaigns/01_pachacutec/data/encargos/s1_cusco.tres"
const SECTOR: StringName = &"s1_cusco"
const OPENS_WITH: StringName = &"m01_fin"
const MEMORY: StringName = &"mem_encargos"
const MEMORY_TITLE: StringName = &"PCH_MEM_ENCARGOS_TITULO"
const MEMORY_BODY: StringName = &"PCH_MEM_ENCARGOS_CUERPO"
const BADGE: StringName = &"N"
const SOURCE: StringName = &"PCH-052"
const NOTICE_SECONDS: float = 5.0
const VISIBLE_DISTANCE: float = 60.0
const BASKET_SIZE: Vector3 = Vector3(0.7, 0.35, 0.7)
const BASKET: String = PropModel.DIR + "pch_prop_basket.glb"
## Olla junto al fuego de la casa.
const MEAL_SPOT: Vector3 = Vector3(1.9, 0.0, 0.7)

var _world: RegionWorld = null
var _set: DailyErrandSet = null
var _sources: Dictionary[StringName, ErrandPoint] = {}
var _targets: Dictionary[StringName, ErrandPoint] = {}
var _loads: Dictionary[StringName, MeshInstance3D] = {}


## Debe llamarse después de restaurar la partida y las misiones.
func setup(world: RegionWorld) -> void:
	_world = world
	_set = load(ERRANDS_PATH) as DailyErrandSet
	var state: WorldStateService = WorldStateService.instance()
	if state == null or _set == null:
		push_error("No se pudieron preparar los encargos: %s" % ERRANDS_PATH)
		return
	state.flag_changed.connect(_on_flag_changed)
	world.get_streamer().sector_loaded.connect(_on_sector_loaded)
	WorldClockService.instance().day_changed.connect(_on_day_changed)
	if world.get_interiors() != null:
		world.get_interiors().entered.connect(_on_entered)
	_place()


func get_errands() -> Array[DailyErrand]:
	return _set.errands


## Extremo de un encargo, o `null` si todavía no se han abierto.
func get_point(id: StringName, delivery: bool) -> ErrandPoint:
	return _targets.get(id) if delivery else _sources.get(id)


func is_open(errand: DailyErrand) -> bool:
	if errand.needs == &"":
		return true
	var state: WorldStateService = WorldStateService.instance()
	var phase: int = maxi(WorldPhases.index_of(state.get_phase()), 0)
	return WorldPhases.conditions_for(phase, state).get(errand.needs, 0) > 0


func is_carrying(errand: DailyErrand) -> bool:
	return WorldStateService.instance().has_flag(errand.carry_flag())


func is_done_today(errand: DailyErrand) -> bool:
	return WorldStateService.instance().get_flag(errand.id) == _today()


func can_take(errand: DailyErrand) -> bool:
	for other: DailyErrand in _set.errands:
		if is_carrying(other):
			return false
	return not is_done_today(errand)


func take(errand: DailyErrand) -> void:
	WorldStateService.instance().set_flag(errand.carry_flag(), 1)
	_notice(tr(String(errand.carry_key)))


func put_back(errand: DailyErrand) -> void:
	WorldStateService.instance().set_flag(errand.carry_flag(), 0)


func deliver(errand: DailyErrand) -> void:
	var state: WorldStateService = WorldStateService.instance()
	var total: int = state.get_change(errand.id) + 1
	state.set_change(errand.id, total)
	state.set_flag(errand.id, _today())
	state.set_flag(errand.carry_flag(), 0)
	var text: String = tr(String(errand.thanks_key))
	if total > 1:
		text += " " + tr("PCH_ENCARGO_CUENTA") % total
	_notice(text)


## Hoy se llevó algo a casa: alguien ha cocinado.
func has_meal() -> bool:
	for errand: DailyErrand in _set.errands:
		if errand.is_for_home and is_done_today(errand):
			return true
	return false


func _today() -> int:
	return maxi(WorldClockService.instance().get_day(), 1)


func _on_sector_loaded(id: StringName, _node: Node3D) -> void:
	if id == SECTOR:
		_place()


func _on_flag_changed(key: StringName, _value: int) -> void:
	if key == OPENS_WITH or key == Aftermath.DAY_FLAG:
		_place()
	_show_loads()


func _on_day_changed(_day: int) -> void:
	_place()
	_show_loads()


func _place() -> void:
	if not WorldStateService.instance().has_flag(OPENS_WITH):
		return
	var city: Node3D = _world.get_streamer().get_loaded_node(SECTOR)
	if city == null:
		return
	for errand: DailyErrand in _set.errands:
		if _sources.has(errand.id) == is_open(errand):
			continue
		if _sources.has(errand.id):
			_remove(errand)
			continue
		_sources[errand.id] = _add_point(errand, false, city)
		_targets[errand.id] = _add_point(errand, true, city)
	var journal: Journal = _world.get_journal()
	if journal != null:
		journal.add_memory(MEMORY, MEMORY_TITLE, MEMORY_BODY, BADGE, SOURCE)
	_show_loads()


## El encargo se acaba. Si se llevaba encima, las manos quedan libres.
func _remove(errand: DailyErrand) -> void:
	_sources[errand.id].queue_free()
	_targets[errand.id].queue_free()
	_sources.erase(errand.id)
	_targets.erase(errand.id)
	_loads.erase(errand.id)
	if is_carrying(errand):
		put_back(errand)


func _add_point(errand: DailyErrand, delivery: bool, city: Node3D) -> ErrandPoint:
	var point: ErrandPoint = ErrandPoint.new()
	point.name = "%s_%s" % [errand.id, "destino" if delivery else "origen"]
	add_child(point)
	point.setup(errand, delivery, self)
	var local: Vector2 = errand.to if delivery else errand.from
	var at: Vector3 = city.to_global(Vector3(local.x, 0.0, local.y))
	at.y = _world.get_region().height_at(at.x, at.z)
	point.global_position = at
	var mesh: MeshInstance3D = null
	if delivery:
		mesh = PropModel.fitted(load(BASKET) as PackedScene, BASKET_SIZE)
	elif errand.model != null:
		mesh = PropModel.fitted(errand.model, errand.size)
	else:
		mesh = _box(errand.size, errand.color)
	mesh.visibility_range_end = VISIBLE_DISTANCE
	point.add_child(mesh)
	point.highlight_target = mesh
	if not delivery:
		_loads[errand.id] = mesh
	return point


## La carga se ve en su sitio mientras se pueda coger hoy.
func _show_loads() -> void:
	for errand: DailyErrand in _set.errands:
		if _loads.has(errand.id):
			_loads[errand.id].visible = not is_carrying(errand) and not is_done_today(errand)


func _on_entered(door: InteriorDoor, room: InteriorRoom) -> void:
	if not door.player_home or not has_meal():
		return
	var pot: MeshInstance3D = PropModel.open("pch_prop_pot")
	pot.name = "Meal"
	pot.position = MEAL_SPOT
	room.add_child(pot)
	_notice(tr("PCH_ENCARGO_COMIDA"))


## Caja de blockout apoyada en el suelo.
func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = box
	mesh.material_override = BlockoutKit.material(color)
	mesh.position = Vector3.UP * size.y * 0.5
	return mesh


func _notice(text: String) -> void:
	var hud: PlayerHud = _world.get_player_hud()
	if hud != null:
		hud.show_hint(text, NOTICE_SECONDS)
