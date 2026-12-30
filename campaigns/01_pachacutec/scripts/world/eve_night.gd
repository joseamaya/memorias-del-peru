class_name EveNight
extends Node
## La víspera de Carmenca (M04): la tarde da para tres fosos de cuatro, cada uno
## se lleva su rato, y dormir empieza el día de la batalla.
##
## No guarda nada propio: la luz que queda sale de los fosos hechos. Una partida
## antigua con los cuatro los conserva.

const STAGE_FLAG: StringName = &"m04_etapa"
const DONE_FLAG: StringName = &"m04_fin"
const SLEPT_FLAG: StringName = &"m04_dormir"
const PITS_WITH_LIGHT: int = 3
const PIT_MINUTES: int = 90
## Cavar no pasa de esta hora: la noche llega sola, no de golpe.
const DUSK_MINUTE: int = 20 * 60
const HINT_SECONDS: float = 6.0

var _world: RegionWorld = null
var _session: CampaignSession = null
## Hasta cuándo vale el primer uso del lecho, en milisegundos.
var _asked_until: int = 0


func setup(world: RegionWorld, session: CampaignSession) -> void:
	_world = world
	_session = session
	session.get_defense_works().dug.connect(_on_dug)
	session.get_defense_works().refused.connect(_hint.bind(&"PCH_M04_SIN_LUZ"))


static func is_eve() -> bool:
	var state: WorldStateService = WorldStateService.instance()
	return state != null and state.has_flag(STAGE_FLAG) and not state.has_flag(DONE_FLAG)


static func has_light() -> bool:
	return DefenseWorks.count_built() < PITS_WITH_LIGHT


## Al despertar de la víspera empieza el día de la batalla. Se llama antes de
## guardar, para que la partida despierte ya en él.
static func wake() -> void:
	if is_eve():
		WorldStateService.instance().set_flag(SLEPT_FLAG, 1)


## Dormir la víspera no tiene vuelta atrás: el primer uso avisa y el segundo vale.
func confirm_rest() -> bool:
	if not is_eve() or Time.get_ticks_msec() < _asked_until:
		_asked_until = 0
		return true
	_asked_until = Time.get_ticks_msec() + int(HINT_SECONDS * 1000.0)
	_hint(&"PCH_M04_DORMIR")
	return false


func _on_dug() -> void:
	var clock: WorldClockService = WorldClockService.instance()
	var now: int = clock.get_minute_of_day()
	if now < DUSK_MINUTE:
		clock.set_time(clock.get_day(), float(mini(now + PIT_MINUTES, DUSK_MINUTE)))
		_world.get_population().settle(clock)
	var key: String = "PCH_M04_FOSO_HECHO" if has_light() else "PCH_M04_FOSO_ULTIMO"
	_session.get_overlay().show_passage(tr(key), clock.get_day(), clock.get_minute_of_day())


func _hint(key: StringName) -> void:
	_world.get_player_hud().show_hint(tr(String(key)), HINT_SECONDS)
