class_name EveNight
extends Node
## La víspera de Carmenca (M04): Cusi Yupanqui habla en la plaza y empieza la
## tarde, que da para tres fosos de cuatro; dormir empieza el día de la batalla.
##
## No guarda nada propio: la luz que queda sale de los fosos hechos. Una partida
## antigua con los cuatro los conserva.

const STAGE_FLAG: StringName = &"m04_etapa"
const DONE_FLAG: StringName = &"m04_fin"
const SPEECH_FLAG: StringName = &"m04_discurso"
const FARMER_FLAG: StringName = &"m04_agricultor"
const SLINGERS_FLAG: StringName = &"m04_honderos"
const SLEPT_FLAG: StringName = &"m04_dormir"
const FARMER: StringName = &"npc_agricultor"
const FARMER_TALK: StringName = &"m04_agricultor"
## Entrada a la que van los honderos según la bandera; sin decidir, el oeste.
const SLINGER_POSTS: Array[StringName] = [&"oeste", &"noroeste", &"noreste", &"oeste"]
## En qué momento está la víspera, para los horarios de los vecinos.
const NOT_EVE: int = 0
const BEFORE_SPEECH: int = 1
const AFTERNOON: int = 2
const BATTLE_DAY: int = 3
const PITS_WITH_LIGHT: int = 3
const PIT_MINUTES: int = 90
## Al acabar el discurso son al menos las dos.
const AFTERNOON_MINUTE: int = 14 * 60
## Cavar no pasa de esta hora: la noche llega sola, no de golpe.
const DUSK_MINUTE: int = 20 * 60
const HINT_SECONDS: float = 6.0

var _world: RegionWorld = null
var _session: CampaignSession = null
## Hasta cuándo vale el primer uso del lecho, en milisegundos.
var _asked_until: int = 0
var _speech_heard: bool = false


func setup(world: RegionWorld, session: CampaignSession) -> void:
	_world = world
	_session = session
	session.get_defense_works().dug.connect(_on_dug)
	session.get_defense_works().repaired.connect(_spend_on_pit.bind("PCH_S02_FOSO_HECHO"))
	session.get_defense_works().refused.connect(_hint.bind(&"PCH_M04_SIN_LUZ"))
	var state: WorldStateService = WorldStateService.instance()
	state.flag_changed.connect(_on_flag_changed)
	state.world_change_changed.connect(_on_works_changed)
	world.get_dialogue().finished.connect(_on_talk_finished)
	_on_works_changed(&"", 0)
	if world.get_population().is_built():
		_offer_farmer()
	else:
		world.get_population().built.connect(_offer_farmer)


static func is_eve() -> bool:
	var state: WorldStateService = WorldStateService.instance()
	return state != null and state.has_flag(STAGE_FLAG) and not state.has_flag(DONE_FLAG)


## Ya se oyó a Cusi Yupanqui y queda la tarde por delante.
static func is_afternoon() -> bool:
	return is_eve() and WorldStateService.instance().has_flag(SPEECH_FLAG)


## Momento de la víspera con las banderas de [param state].
static func moment(state: WorldStateService) -> int:
	if state.has_flag(CarmencaBattle.VICTORY_FLAG):
		return NOT_EVE
	if state.has_flag(DONE_FLAG):
		return BATTLE_DAY
	if not state.has_flag(STAGE_FLAG):
		return NOT_EVE
	return AFTERNOON if state.has_flag(SPEECH_FLAG) else BEFORE_SPEECH


## Entrada donde tiran los honderos.
static func slinger_post() -> StringName:
	var choice: int = WorldStateService.instance().get_flag(SLINGERS_FLAG)
	return SLINGER_POSTS[clampi(choice, 0, SLINGER_POSTS.size() - 1)]


static func has_light() -> bool:
	return DefenseWorks.count_built() < PITS_WITH_LIGHT


## Al despertar de la víspera empieza el día de la batalla. Se llama antes de
## guardar, para que la partida despierte ya en él.
static func wake() -> void:
	if is_afternoon():
		WorldStateService.instance().set_flag(SLEPT_FLAG, 1)


## Dormir la víspera no tiene vuelta atrás: el primer uso avisa y el segundo vale.
func confirm_rest() -> bool:
	if not is_afternoon() or Time.get_ticks_msec() < _asked_until:
		_asked_until = 0
		return true
	_asked_until = Time.get_ticks_msec() + int(HINT_SECONDS * 1000.0)
	_hint(&"PCH_M04_DORMIR")
	return false


func _on_flag_changed(key: StringName, value: int) -> void:
	if value == 0:
		return
	if key == SPEECH_FLAG:
		_speech_heard = _world.get_dialogue().is_active()
	_offer_farmer()


func _on_works_changed(_id: StringName, _value: int) -> void:
	_world.get_dialogue().register(EveRecount.GRAPH, EveRecount.build())


## Con el discurso se va la mañana: cada uno está ya en lo suyo.
func _on_talk_finished() -> void:
	if not _speech_heard:
		return
	_speech_heard = false
	_session.get_phases().refresh()
	var clock: WorldClockService = WorldClockService.instance()
	clock.set_time(clock.get_day(), float(maxi(clock.get_minute_of_day(), AFTERNOON_MINUTE)))
	_world.get_population().settle(clock)
	_session.get_overlay().show_passage(
		tr("PCH_M04_TARDE"), clock.get_day(), clock.get_minute_of_day()
	)


## Lo que dice esta tarde pasa por delante del maíz y del agua. Después de
## hablar, los otros encargos vuelven a mandar.
func _offer_farmer() -> void:
	if is_afternoon() and not WorldStateService.instance().has_flag(FARMER_FLAG):
		_world.get_population().set_dialogue(FARMER, FARMER_TALK)


func _on_dug() -> void:
	_spend_on_pit("PCH_M04_FOSO_HECHO" if has_light() else "PCH_M04_FOSO_ULTIMO")


## Tapar un foso lleva lo mismo la víspera que después de la batalla.
func _spend_on_pit(key: String) -> void:
	var clock: WorldClockService = WorldClockService.instance()
	var now: int = clock.get_minute_of_day()
	if now < DUSK_MINUTE:
		clock.set_time(clock.get_day(), float(mini(now + PIT_MINUTES, DUSK_MINUTE)))
		_world.get_population().settle(clock)
	_session.get_overlay().show_passage(tr(key), clock.get_day(), clock.get_minute_of_day())


func _hint(key: StringName) -> void:
	_world.get_player_hud().show_hint(tr(String(key)), HINT_SECONDS)
