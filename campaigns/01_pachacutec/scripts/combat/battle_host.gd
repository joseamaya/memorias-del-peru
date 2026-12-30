class_name BattleHost
extends Node
## Los chancas de la batalla: hace aparecer cada grupo y sabe quién queda.
##
## Si la entrada tiene su foso, los primeros del primer grupo caen dentro a la
## vista de todos y el resto pierde ánimo por verlos caer.

## Como mucho 8 a la vista, contando a los que aún corren.
const MAX_CHANCAS: int = 8
const PIT_VICTIMS: int = 2
const PIT_RADIUS: float = 2.2
const MORALE_RULES: MoraleRules = preload(
	"res://campaigns/01_pachacutec/data/batalla/chancas_moral.tres"
)

var _world: RegionWorld = null
var _paths: BattlePaths = null
var _director: EncounterDirector = null
var _obstacles: Array[CampLayout.Tent] = []
var _warriors: Array[ChancaWarrior] = []
var _morales: Array[GroupMorale] = []
var _spawned: int = 0


func setup(world: RegionWorld, paths: BattlePaths, obstacles: Array[CampLayout.Tent]) -> void:
	_world = world
	_paths = paths
	_obstacles = obstacles
	_director = EncounterDirector.new()
	_director.name = "Director"
	_director.max_attackers = 2
	_director.separation_distance = 1.5
	add_child(_director)


## Tiendas del campamento y fosos del arrabal: lo que rodea quien va recto.
static func all_obstacles() -> Array[CampLayout.Tent]:
	var result: Array[CampLayout.Tent] = CampLayout.tents(CarmencaBattle.CAMP)
	for entry: DefenseEntry in DefenseWorks.ENTRIES.entries:
		result.append(CampLayout.Tent.new(entry.get_pit_position(), PIT_RADIUS, 0.0, false))
	return result


func has_room(group: BattleGroup) -> bool:
	return _warriors.size() + group.count <= MAX_CHANCAS


## Hace aparecer el grupo. [param pit] es el foso que lo espera, o null.
func spawn(group: BattleGroup, pit: DefenseEntry = null) -> void:
	var members: Array[EnemyCombatant] = []
	for slot: int in group.count:
		var warrior: ChancaWarrior = _spawn_one(group, slot)
		if pit != null and slot < PIT_VICTIMS:
			warrior.march.doom(pit.get_pit_position())
		members.append(warrior.combatant)
	var morale: GroupMorale = GroupMorale.new()
	morale.rules = MORALE_RULES
	add_child(morale)
	morale.begin(members)
	_morales.append(morale)


## Los que siguen en la pelea, aunque aún esperen.
func count_fighting() -> int:
	return _warriors.filter(func(one: ChancaWarrior) -> bool: return one.is_fighting()).size()


## Los que ya van a por alguien.
func count_awake() -> int:
	return (
		_warriors
		. filter(
			func(one: ChancaWarrior) -> bool: return one.is_fighting() and not one.is_waiting()
		)
		. size()
	)


## ¿Ha huido alguien del último grupo?
func is_broken() -> bool:
	return not _morales.is_empty() and _morales[-1].is_broken()


func clear() -> void:
	for warrior: ChancaWarrior in _warriors:
		warrior.queue_free()
	_warriors.clear()
	for morale: GroupMorale in _morales:
		morale.queue_free()
	_morales.clear()


func _spawn_one(group: BattleGroup, slot: int) -> ChancaWarrior:
	var player: PlayerFPS = _world.get_player()
	var center: Vector3 = group.get_center()
	var spot: Vector3 = CarmencaSpawn.offset(
		center, slot, group.count, player.global_position, _obstacles
	)
	var point: Vector3 = _paths.on_ground(center + (spot - center) * group.spread)
	var warrior: ChancaWarrior = ChancaWarrior.new()
	_spawned += 1
	warrior.name = "Chanca_%d" % _spawned
	_world.add_child(warrior)
	warrior.setup(player, _world.get_player_combat(), point + Vector3.UP * 0.05)
	warrior.set_anchor(group.get_anchor(), slot, group.count)
	warrior.set_obstacles(_obstacles, slot)
	warrior.set_director(_director)
	var way_out: Callable = _paths.flee_back.bind(group) if group.flees_back else _paths.flee
	warrior.set_morale(MORALE_RULES.loss_per_damage, way_out)
	warrior.set_ground(_paths.on_ground)
	warrior.walk = BattleWalk.new(_paths.toward, slot)
	warrior.march = ChancaMarch.new(group.route, group.wake_radius)
	warrior.tree_exited.connect(_forget.bind(warrior))
	_warriors.append(warrior)
	return warrior


## Sale de la lista antes de liberarse: así nunca hay referencias muertas.
func _forget(warrior: ChancaWarrior) -> void:
	_warriors.erase(warrior)
