class_name BattleLine
extends Node
## Los vecinos de la batalla: salen, sostienen su puesto, caen heridos y vuelven.

signal shortened

const COUNT: int = AlliedFormation.SLOT_COUNT
## Los honderos que se reparten la víspera (M04).
const SLINGERS: int = 2
const RULES: LineRules = preload("res://campaigns/01_pachacutec/data/batalla/vecinos_linea.tres")

var _world: RegionWorld = null
var _paths: BattlePaths = null
var _obstacles: Array[CampLayout.Tent] = []
var _allies: Array[AlliedWarrior] = []
## Quién va al momento en curso, por hueco de la línea. Se conserva al repetirlo.
var _going: Array[int] = []
var _guards: Array[int] = []
var _slingers: int = 0
## Entrada donde la víspera se puso a los honderos: allí tiran desde el principio.
var _sling_post: StringName = &""
var _guard_post: Vector2 = Vector2.ZERO


func setup(world: RegionWorld, paths: BattlePaths, obstacles: Array[CampLayout.Tent]) -> void:
	_world = world
	_paths = paths
	_obstacles = obstacles


func count() -> int:
	return _allies.size()


## Vecinos que siguen en la línea. Los que guardan otra entrada no cuentan.
func count_standing() -> int:
	var total: int = 0
	for slot: int in _allies.size():
		if _allies[slot].is_standing() and not _guards.has(slot):
			total += 1
	return total


func count_guards() -> int:
	return _guards.size()


func count_slingers() -> int:
	return _allies.filter(func(ally: AlliedWarrior) -> bool: return ally.sling != null).size()


func get_wounded() -> Array[AlliedWarrior]:
	return _allies.filter(func(ally: AlliedWarrior) -> bool: return not ally.is_standing())


func set_sling_post(entry: StringName) -> void:
	_sling_post = entry


## Todos a la vez: así empiezan la batalla y la cuesta.
func call_everyone() -> void:
	_going.assign(range(COUNT))
	_guards.clear()
	_slingers = 0


## Lo que se hizo en la pausa decide quién va al momento siguiente. Los heridos
## que nadie levantó no van, salvo que quedaran menos del mínimo.
func call_after_pause(pause: BattlePause, is_walled: bool, has_stones: bool) -> void:
	_going.clear()
	_guards.clear()
	_guard_post = pause.guard_post
	_slingers = pause.slingers if has_stones else 0
	var wounded: Array[int] = []
	for slot: int in _allies.size():
		if _allies[slot].is_standing():
			_going.append(slot)
		else:
			wounded.append(slot)
	while _going.size() < pause.min_allies and not wounded.is_empty():
		_going.append(wounded.pop_front())
	if is_walled:
		return
	while _guards.size() < pause.guards and _going.size() > pause.min_allies:
		_guards.append(_going.pop_back())


## Los reparte según el momento: en su puesto o con el jugador. Los que ya
## están van andando y los heridos vuelven curados; los que faltan aparecen.
func take_post(moment: BattleMoment) -> void:
	_paths.refuge_center = Vector3(moment.refuge.x, 0.0, moment.refuge.y)
	if _allies.is_empty():
		_spawn(moment)
	var throwers: int = _slingers + (SLINGERS if moment.entry == _sling_post else 0)
	for slot: int in _allies.size():
		var ally: AlliedWarrior = _allies[slot]
		ally.sling = null
		if _guards.has(slot):
			ally.recover()
			ally.hold(_ground(_guard_post), Vector3.LEFT, moment.hold_radius)
			continue
		if not _going.has(slot):
			continue
		ally.recover()
		if _going.find(slot) < throwers:
			ally.sling = AllySling.new(RULES, slot)
		if moment.hold_radius > 0.0:
			_hold(ally, moment, moment.line)
		else:
			ally.release()


## La entrada cede: los que siguen en pie se rehacen más adentro.
func fall_back(moment: BattleMoment) -> void:
	for slot: int in _allies.size():
		if _going.has(slot):
			_hold(_allies[slot], moment, moment.fall_back)


func clear() -> void:
	for ally: AlliedWarrior in _allies:
		ally.queue_free()
	_allies.clear()


func _spawn(moment: BattleMoment) -> void:
	var player: PlayerFPS = _world.get_player()
	var center: Vector3 = player.global_position
	var forward: Vector3 = -player.global_transform.basis.z
	if moment.hold_radius > 0.0:
		center = _ground(moment.line)
		forward = _forward(moment, moment.line)
	var spots: Array[Vector3] = AlliedFormation.follow_spots(center, forward, _obstacles)
	for slot: int in COUNT:
		var ally: AlliedWarrior = AlliedWarrior.new()
		ally.name = "Aliado_%d" % slot
		_world.add_child(ally)
		var spot: Vector3 = spots[slot]
		if _guards.has(slot):
			spot = _ground(_guard_post) + Vector3(0.0, 0.0, 1.5 * _guards.find(slot))
		ally.setup(player, _paths.on_ground(spot) + Vector3.UP * 0.05, slot)
		ally.set_obstacles(_obstacles)
		ally.set_line(RULES, _paths.refuge)
		ally.walk = BattleWalk.new(_paths.toward, slot)
		ally.wounded.connect(func(_ally: AlliedWarrior) -> void: shortened.emit())
		_allies.append(ally)
		if not _going.has(slot) and not _guards.has(slot):
			ally.rest(_paths.on_ground(BattlePaths.refuge_spot(_paths.refuge_center, slot)))


func _hold(ally: AlliedWarrior, moment: BattleMoment, at: Vector2) -> void:
	ally.hold(_ground(at), _forward(moment, at), moment.hold_radius)


func _ground(at: Vector2) -> Vector3:
	return _paths.on_ground(Vector3(at.x, 0.0, at.y))


func _forward(moment: BattleMoment, from: Vector2) -> Vector3:
	var to: Vector2 = (moment.facing - from).normalized()
	return Vector3(to.x, 0.0, to.y)
