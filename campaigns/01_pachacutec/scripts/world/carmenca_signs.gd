class_name CarmencaSigns
extends Node
## Lo que se ve de Carmenca desde el arrabal antes y después de la batalla
## (F4 4.3.9): el polvo de los que bajan y la primera noche sin fuegos.
##
## Cada cosa se avisa una sola vez. Quien no esté allí a tiempo se la pierde: no se
## le guarda para otro día.

const DUST_FLAG: StringName = &"m05_bajada"
const DUST_LINE: StringName = &"PCH_M05_BAJADA_AVISO"
const NIGHT_FLAG: StringName = &"m05_noche"
const NIGHT_LINE: StringName = &"PCH_M05_NOCHE_AVISO"
const SECONDS: float = 6.0
## La loma que tapa el campamento, vista desde el arrabal.
const CREST: Vector2 = Vector2(880.0, 304.0)
const CREST_LIFT: float = 5.0

var _world: RegionWorld = null
var _dust: SlopeDust = null
var _last_minute: int = -1


func setup(world: RegionWorld) -> void:
	_world = world
	WorldStateService.instance().flag_changed.connect(_on_flag_changed)
	_refresh_dust()


func is_dust_up() -> bool:
	return _dust != null


func _process(_delta: float) -> void:
	if is_dust_up() and _is_fighting():
		_refresh_dust()
	var minute: int = WorldClockService.instance().get_minute_of_day()
	if minute == _last_minute:
		return
	_last_minute = minute
	if is_dust_up():
		_notice(DUST_FLAG, DUST_LINE)
	elif _is_first_night(minute):
		_notice(NIGHT_FLAG, NIGHT_LINE)


func _on_flag_changed(key: StringName, _value: int) -> void:
	if key == EveNight.DONE_FLAG or key == CarmencaBattle.VICTORY_FLAG:
		_refresh_dust()


## Hay polvo desde que se despierta hasta que empieza la batalla.
func _refresh_dust() -> void:
	var coming: bool = EveNight.moment(WorldStateService.instance()) == EveNight.BATTLE_DAY
	coming = coming and not _is_fighting()
	if coming == is_dust_up():
		return
	if not coming:
		_dust.queue_free()
		_dust = null
		return
	_dust = SlopeDust.new()
	_dust.name = "SlopeDust"
	add_child(_dust)
	var ground: float = _world.get_region().height_at(CREST.x, CREST.y)
	_dust.global_position = Vector3(CREST.x, ground + CREST_LIFT, CREST.y)


func _is_fighting() -> bool:
	var session: CampaignSession = _world.get_session()
	var battle: CarmencaBattle = session.get_battle() if session != null else null
	return battle != null and battle.is_active()


func _is_first_night(minute: int) -> bool:
	if Aftermath.moment(WorldStateService.instance()) != Aftermath.SAME_DAY:
		return false
	var is_evening: bool = minute > DayNightCycle.DAY_MINUTES / 2.0
	return is_evening and DayNightCycle.daylight_at(minute) < CampWatch.DARK_ENOUGH


func _notice(flag: StringName, line: StringName) -> void:
	var state: WorldStateService = WorldStateService.instance()
	if state.has_flag(flag) or not CampWatch.is_in_arrabal(_world):
		return
	var hud: PlayerHud = _world.get_player_hud()
	# En la cola saldría tarde: se espera a que no haya otro.
	if hud.is_showing_subtitle():
		return
	state.set_flag(flag, 1)
	hud.show_subtitle(tr(String(line)), SECONDS)
