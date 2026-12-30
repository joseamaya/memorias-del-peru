class_name CarmencaBattle
extends Node
## La batalla de Carmenca, momento a momento (F4-3, M05).
##
## No simula un ejército: como mucho 8 chancas y 6 vecinos a la vez. Qué pasa en
## cada momento lo dice [BattlePlan]; aquí solo se encadenan. [BattleHost] lleva
## a los chancas y [BattleLine], a los vecinos. Perder repite el momento, no la
## batalla. Al acabar el último se fija `m01_victoria` y se cierra la misión.
##
## No se serializa: al cargar se vuelve a antes de empezar.

enum State {
	IDLE,
	FIGHT,
	BETWEEN,
	PAUSE,
	FINISHED,
}

const PLAN: BattlePlan = preload("res://campaigns/01_pachacutec/data/batalla/carmenca.tres")
## Centro del campamento: el mismo que [method CarmencaOverlook.camp_center].
const CAMP: Vector3 = Vector3(787.0, 0.0, 307.0)
## Se empieza con la honda: se los ve bajar de lejos.
const START_WEAPON_INDEX: int = 0
const MOMENT_DELAY: float = 5.0
const GROUP_DELAY: float = 4.0
## Lo que tardan en llamar desde la otra entrada al acabar la pausa.
const CALL_DELAY: float = 3.0
const DEFEAT_DELAY: float = 2.5
const MANTA_SCALE: float = 0.85
## Salud que se recobra al romper un grupo: la batalla es larga y no hay otra cura.
const BREATH: float = 50.0
const SUBTITLE_SECONDS: float = 6.0
const MISSION_FLAG: StringName = &"m05_etapa"
const VICTORY_FLAG: StringName = &"m01_victoria"
const MANTA_FLAG: StringName = &"s01_manta"

var _world: RegionWorld = null
var _plan: BattlePlan = PLAN
var _host: BattleHost = null
var _line: BattleLine = null
var _tasks: PauseTasks = null
var _pause: BattlePause = null
## Piedras al empezar el momento: caer las devuelve.
var _stones: int = 0
var _state: State = State.IDLE
var _moment: int = 0
## El momento en curso, ya elegida la entrada. Repetirlo no la cambia.
var _current: BattleMoment = null
var _group: int = 0
var _delay: float = 0.0
var _status: String = ""
var _was_fighting: bool = false
## Entradas donde se ha peleado, y si la pausa acabó con alguien sin levantar.
var _fought: Array[StringName] = []
var _left_wounded: bool = false


func setup(world: RegionWorld) -> void:
	_world = world
	var paths: BattlePaths = BattlePaths.new(world)
	var obstacles: Array[CampLayout.Tent] = BattleHost.all_obstacles()
	_host = BattleHost.new()
	_host.name = "Host"
	add_child(_host)
	_host.setup(world, paths, obstacles)
	_line = BattleLine.new()
	_line.name = "Line"
	add_child(_line)
	_line.setup(world, paths, obstacles)
	_line.shortened.connect(_subtitle.bind(&"PCH_BATALLA_HERIDO"))
	_tasks = PauseTasks.new()
	_tasks.name = "Tasks"
	add_child(_tasks)
	_tasks.setup(paths, _line)
	_tasks.task_done.connect(_subtitle)
	_tasks.finished.connect(_on_pause_finished)
	world.get_player_combat().died.connect(_on_player_died)
	# Una partida cargada después de ganar no vuelve a empezar la batalla.
	if _has_flag(VICTORY_FLAG):
		_state = State.FINISHED


func is_active() -> bool:
	return _state != State.IDLE and _state != State.FINISHED


func is_finished() -> bool:
	return _state == State.FINISHED


func get_state() -> int:
	return int(_state)


## Momento en curso, desde cero.
func get_moment_index() -> int:
	return _moment


func get_moment() -> BattleMoment:
	return _current if _current != null else _plan.moments[_moment]


## Grupos del momento que ya han salido.
func get_group_count() -> int:
	return _group


func get_enemy_count() -> int:
	return _host.count_fighting()


func get_ally_count() -> int:
	return _line.count()


func get_standing_allies() -> int:
	return _line.count_standing()


func get_tasks() -> PauseTasks:
	return _tasks


func get_line() -> BattleLine:
	return _line


## Arranca sin esperar a que el jugador llegue. Para pruebas y capturas, que
## pueden traer su propio plan y empezar en otro momento.
func force_start(plan: BattlePlan = PLAN, moment: int = 0) -> void:
	if _state == State.IDLE and not _has_flag(VICTORY_FLAG):
		_plan = plan
		_start(moment)


func _process(delta: float) -> void:
	match _state:
		State.IDLE:
			_check_trigger()
		State.FIGHT:
			_advance_moment(delta)
		State.BETWEEN:
			_delay -= delta
			if _delay <= 0.0:
				_begin_moment()
		State.PAUSE:
			_tasks.advance(delta)
			if _state == State.PAUSE:
				_set_status(tr(_pause.status_key) % [_tasks.get_done_count(), _pause.choices])


func _check_trigger() -> void:
	if not _has_flag(MISSION_FLAG) or _has_flag(VICTORY_FLAG):
		return
	if _plan.is_start(_world.get_player().global_position):
		_start(0)


func _start(moment: int) -> void:
	var combat: PlayerCombat = _world.get_player_combat()
	combat.set_armed(true)
	combat.select_weapon(START_WEAPON_INDEX)
	combat.set_damage_scale(MANTA_SCALE if _has_flag(MANTA_FLAG) else 1.0)
	_world.get_player_hud().show_hint(tr("PCH_BATALLA_ARMA"), 7.0)
	_line.set_sling_post(EveNight.slinger_post())
	_line.call_everyone()
	_stones = combat.loadout.ammo()
	_fought.clear()
	_left_wounded = false
	_choose(moment)
	_begin_moment()


func _choose(index: int) -> void:
	_moment = index
	_current = _plan.moments[index].weakest(_has_pit)
	if _current.entry != &"":
		_fought.append(_current.entry)


func _begin_moment() -> void:
	_group = 0
	_delay = 0.0
	_state = State.FIGHT
	_was_fighting = false
	_world.get_player_combat().revive()
	_world.get_player_combat().loadout.set_ammo(_stones)
	_line.take_post(get_moment())
	_subtitle(get_moment().start_key)
	_advance_moment(0.0)


## Saca al grupo siguiente cuando toca y mira si el momento ha acabado.
func _advance_moment(delta: float) -> void:
	var moment: BattleMoment = get_moment()
	if _group < moment.groups.size():
		var group: BattleGroup = moment.groups[_group]
		if group.early or _group == 0 or _host.count_fighting() == 0:
			_delay -= delta
			if _delay <= 0.0 and _host.has_room(group):
				_host.spawn(group, _pit_for(moment))
				_group += 1
				_delay = GROUP_DELAY
				if _group == 2 and moment.fall_back != Vector2.ZERO:
					_line.fall_back(moment)
					_subtitle(moment.fall_back_key)
	_refresh_status()
	var is_quiet: bool = _host.count_awake() == 0
	if is_quiet and _was_fighting:
		_world.get_player_combat().character.heal(BREATH)
	_was_fighting = not is_quiet
	if moment.goal_radius > 0.0:
		if is_quiet and moment.is_goal(_world.get_player().global_position):
			_end_moment()
	elif _group == moment.groups.size() and _host.count_fighting() == 0:
		_end_moment()


## El foso de la entrada, si está hecho. Solo sorprende al primer grupo.
func _pit_for(moment: BattleMoment) -> DefenseEntry:
	if _group > 0:
		return null
	return DefenseWorks.ENTRIES.find(moment.entry) if _has_pit(moment.entry) else null


func _has_pit(id: StringName) -> bool:
	var entry: DefenseEntry = DefenseWorks.ENTRIES.find(id)
	return entry != null and WorldStateService.instance().has_change(entry.work_id)


func _end_moment() -> void:
	var end_key: StringName = get_moment().end_key
	if _moment + 1 >= _plan.moments.size():
		_victory()
		return
	_stones = _world.get_player_combat().loadout.ammo()
	_pause = get_moment().pause
	_choose(_moment + 1)
	if _pause != null:
		_state = State.PAUSE
		_tasks.open(_pause)
		_subtitle(_pause.start_key)
		return
	_subtitle(end_key)
	_tasks.clear()
	_line.call_everyone()
	_state = State.BETWEEN
	_delay = MOMENT_DELAY


## Llaman desde la otra entrada. Lo hecho en la pausa vale aunque se repita.
func _on_pause_finished() -> void:
	var has_stones: bool = _tasks.has_done(PauseTasks.Task.STONES)
	_left_wounded = not _line.get_wounded().is_empty()
	_line.call_after_pause(_pause, _tasks.has_done(PauseTasks.Task.WALL), has_stones)
	if has_stones:
		_stones = maxi(_stones, _pause.stones)
	_state = State.BETWEEN
	_delay = CALL_DELAY
	_set_status("")


func _victory() -> void:
	_state = State.FINISHED
	_tasks.clear()
	Aftermath.leave_marks(_fought, _left_wounded)
	WorldStateService.instance().set_flag(VICTORY_FLAG, 1)
	_subtitle(get_moment().end_key)
	var combat: PlayerCombat = _world.get_player_combat()
	combat.set_armed(false)
	combat.set_damage_scale(1.0)
	# La salud no se regenera: sin esto, quien gana con poca vida recorre el
	# resto de la región con la viñeta roja de herido.
	combat.revive()
	_host.clear()
	_line.clear()
	_set_status("")


func _on_player_died() -> void:
	if not is_active():
		return
	if _state == State.PAUSE:
		_tasks.close()
	_host.clear()
	# Los vecinos se rehacen: se quedaban donde cayó el jugador.
	_line.clear()
	_state = State.BETWEEN
	_delay = DEFEAT_DELAY
	_subtitle(&"PCH_BATALLA_DERROTA")
	var combat: PlayerCombat = _world.get_player_combat()
	combat.revive()
	combat.set_armed(true)
	var at: Vector2 = get_moment().respawn
	var look: Vector2 = get_moment().facing - at
	var height: float = _world.get_region().height_at(at.x, at.y)
	_world.place_player(Vector3(at.x, height + 0.2, at.y), atan2(-look.x, -look.y))
	_set_status("")


func _refresh_status() -> void:
	var awake: int = _host.count_awake()
	if awake > 0:
		_set_status(tr("PCH_BATALLA_ESTADO") % [awake, _line.count_standing()])
	elif get_moment().status_key != &"":
		_set_status(tr(String(get_moment().status_key)))
	else:
		_set_status("")


func _set_status(text: String) -> void:
	if text != _status:
		_status = text
		_world.get_player_hud().set_status(text)


## Un aviso de la batalla no espera a los atrasados.
func _subtitle(key: StringName) -> void:
	if key == &"":
		return
	var hud: PlayerHud = _world.get_player_hud()
	hud.clear_subtitle()
	hud.show_subtitle(tr(String(key)), SUBTITLE_SECONDS)


func _has_flag(flag: StringName) -> bool:
	var state: WorldStateService = WorldStateService.instance()
	return state != null and state.has_flag(flag)
