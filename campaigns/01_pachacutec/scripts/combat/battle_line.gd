class_name BattleLine
extends Node
## Los vecinos de la batalla: salen, sostienen su puesto, caen heridos y vuelven.

signal shortened

const COUNT: int = AlliedFormation.SLOT_COUNT
const RULES: LineRules = preload("res://campaigns/01_pachacutec/data/batalla/vecinos_linea.tres")

var _world: RegionWorld = null
var _paths: BattlePaths = null
var _obstacles: Array[CampLayout.Tent] = []
var _allies: Array[AlliedWarrior] = []


func setup(world: RegionWorld, paths: BattlePaths, obstacles: Array[CampLayout.Tent]) -> void:
	_world = world
	_paths = paths
	_obstacles = obstacles


func count() -> int:
	return _allies.size()


## Vecinos que siguen en la línea.
func count_standing() -> int:
	return _allies.filter(func(ally: AlliedWarrior) -> bool: return ally.is_standing()).size()


## Los reparte según el momento: en su puesto o con el jugador. Los que ya
## están van andando y los heridos vuelven curados; los que faltan aparecen.
func take_post(moment: BattleMoment) -> void:
	_paths.refuge_center = Vector3(moment.refuge.x, 0.0, moment.refuge.y)
	if _allies.is_empty():
		_spawn(moment)
	for ally: AlliedWarrior in _allies:
		ally.recover()
		if moment.hold_radius > 0.0:
			_hold(ally, moment, moment.line)
		else:
			ally.release()


## La entrada cede: los que siguen en pie se rehacen más adentro.
func fall_back(moment: BattleMoment) -> void:
	for ally: AlliedWarrior in _allies:
		_hold(ally, moment, moment.fall_back)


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
		ally.setup(player, _paths.on_ground(spots[slot]) + Vector3.UP * 0.05, slot)
		ally.set_obstacles(_obstacles)
		ally.set_line(RULES, _paths.refuge)
		ally.walk = BattleWalk.new(_paths.toward, slot)
		ally.wounded.connect(func(_ally: AlliedWarrior) -> void: shortened.emit())
		_allies.append(ally)


func _hold(ally: AlliedWarrior, moment: BattleMoment, at: Vector2) -> void:
	ally.hold(_ground(at), _forward(moment, at), moment.hold_radius)


func _ground(at: Vector2) -> Vector3:
	return _paths.on_ground(Vector3(at.x, 0.0, at.y))


func _forward(moment: BattleMoment, from: Vector2) -> Vector3:
	var to: Vector2 = (moment.facing - from).normalized()
	return Vector3(to.x, 0.0, to.y)
