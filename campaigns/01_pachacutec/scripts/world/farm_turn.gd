class_name FarmTurn
extends Node
## El turno que queda libre (F4 4.3.9): quién riega la chacra del agricultor.
##
## Lo que dice y hace cada uno son datos que preguntan por la decisión y por si ya
## se habló con cada vecino. Aquí van el diario, el día en que se decidió y cuánto
## revive la chacra. Nadie la riega hasta que el jugador lo dice.

const ASKED_FLAG: StringName = &"s02_turno_pedido"
const MILLER_FLAG: StringName = &"s02_turno_molendera"
const WITNESS_FLAG: StringName = &"s02_turno_vecino"
const CHOICE_FLAG: StringName = &"s02_turno"
const DAY_FLAG: StringName = &"s02_turno_dia"
const UNDECIDED: int = 0
const MILLER: int = 1
const WITNESS: int = 2
const FALLOW: int = 3
## Parte de lo seco que queda según los días que lleva regándose.
const RECOVERY: Array[float] = [1.0, 0.5, 0.0]
const QUEST: StringName = &"s02_turno_encargo"
const QUEST_TITLE: StringName = &"PCH_S02_TURNO_TITULO"
const QUEST_BODY: StringName = &"PCH_S02_TURNO_CUERPO"
const MEMORY: StringName = &"s02_turno_mem"
## Título y cuerpo de cada decisión, en su orden.
const MEMORIES: Array[Array] = [
	[&"PCH_S02_TURNO_MEM_MOLENDERA_TITULO", &"PCH_S02_TURNO_MEM_MOLENDERA_CUERPO"],
	[&"PCH_S02_TURNO_MEM_VECINO_TITULO", &"PCH_S02_TURNO_MEM_VECINO_CUERPO"],
	[&"PCH_S02_TURNO_MEM_DESCANSO_TITULO", &"PCH_S02_TURNO_MEM_DESCANSO_CUERPO"],
]
const BADGE: StringName = &"N"
const SOURCE: StringName = &"PCH-067"

var _journal: Journal = null


## Debe llamarse después de restaurar la partida.
func setup(journal: Journal) -> void:
	_journal = journal
	WorldStateService.instance().flag_changed.connect(_on_flag_changed)
	_refresh()


static func choice(state: WorldStateService) -> int:
	return clampi(state.get_flag(CHOICE_FLAG), UNDECIDED, FALLOW)


## Chanan ya lo pidió y falta oír a quien guarda [param heard].
static func is_waiting(state: WorldStateService, heard: StringName) -> bool:
	return state.has_flag(ASKED_FLAG) and choice(state) == UNDECIDED and not state.has_flag(heard)


## Cuánto se ha secado la chacra hoy, de 0 a 1.
static func dryness(state: WorldStateService) -> float:
	var passed: int = Aftermath.days_since(state)
	var decided: int = state.get_flag(DAY_FLAG)
	var picked: int = choice(state)
	if decided <= 0 or picked == UNDECIDED or picked == FALLOW:
		return _dried(passed)
	var watered: int = maxi(WorldClockService.instance().get_day() - decided, 0)
	return _dried(passed - watered) * RECOVERY[mini(watered, RECOVERY.size() - 1)]


static func _dried(days: int) -> float:
	return Aftermath.DRYNESS[clampi(days, 0, Aftermath.DRYNESS.size() - 1)]


func _on_flag_changed(key: StringName, value: int) -> void:
	if value != 0 and (key == ASKED_FLAG or key == CHOICE_FLAG):
		_refresh()


func _refresh() -> void:
	var state: WorldStateService = WorldStateService.instance()
	var picked: int = choice(state)
	if picked != UNDECIDED and not state.has_flag(DAY_FLAG):
		state.set_flag(DAY_FLAG, WorldClockService.instance().get_day())
	if _journal == null:
		return
	if state.has_flag(ASKED_FLAG) or picked != UNDECIDED:
		_journal.add_quest(QUEST, QUEST_TITLE, QUEST_BODY)
	if picked != UNDECIDED:
		_journal.complete_quest(QUEST)
		var title: StringName = MEMORIES[picked - 1][0]
		var body: StringName = MEMORIES[picked - 1][1]
		_journal.add_memory(MEMORY, title, body, BADGE, SOURCE)
