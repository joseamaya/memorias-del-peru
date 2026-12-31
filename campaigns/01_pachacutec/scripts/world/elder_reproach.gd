class_name ElderReproach
extends Node
## Lo que no dijiste (F4 4.3.9): el anciano del ayllu pide cuentas por la noticia
## de M02, con Chanan y su nieto delante.
##
## Se contara o se callara, hay algo que preguntar. Lo que dicen y dónde están son
## datos que miran la respuesta y [method ElderReproach.whereabouts]; aquí solo va
## la Memoria. Una partida sin decisión en M02 no tiene nada que reprochar.

const ANSWER_FLAG: StringName = &"s02_reproche"
const UNANSWERED: int = 0
## Respuestas de quien calló.
const SORRY: int = 1
const SPARED: int = 2
const BLAMED: int = 3
## Respuestas de quien lo contó a todos.
const RIGHT: int = 4
const UNSURE: int = 5
const REGRET: int = 6
## Dónde están el anciano y el muchacho: en su rutina, esperando a Yauri, juntos en
## el arrabal, ahí mismo pero pendientes del camino, o los dos en el ayllu.
const ROUTINE: int = 0
const WAITING: int = 1
const TOGETHER: int = 2
const WATCHING: int = 3
const AWAY: int = 4
const PLACES: Array[int] = [WAITING, TOGETHER, TOGETHER, AWAY, TOGETHER, TOGETHER, WATCHING]
const MEMORY: StringName = &"s02_reproche_mem"
const SILENT_TITLE: StringName = &"PCH_S02_REPROCHE_MEM_CALLADO_TITULO"
const SILENT_BODY: StringName = &"PCH_S02_REPROCHE_MEM_CALLADO_CUERPO"
const TOLD_TITLE: StringName = &"PCH_S02_REPROCHE_MEM_CONTADO_TITULO"
const TOLD_BODY: StringName = &"PCH_S02_REPROCHE_MEM_CONTADO_CUERPO"
const BADGE: StringName = &"N"
const SOURCE: StringName = &"PCH-047"

var _journal: Journal = null


## Debe llamarse después de restaurar la partida.
func setup(journal: Journal) -> void:
	_journal = journal
	WorldStateService.instance().flag_changed.connect(_on_flag_changed)
	_remember()


static func answer(state: WorldStateService) -> int:
	return clampi(state.get_flag(ANSWER_FLAG), UNANSWERED, REGRET)


static func whereabouts(state: WorldStateService) -> int:
	if Aftermath.moment(state) != Aftermath.LATER or not state.has_flag(Aftermath.COUNT_FLAG):
		return ROUTINE
	if not state.has_flag(WorldPhases.NEWS_FLAG):
		return ROUTINE
	return PLACES[answer(state)]


func _on_flag_changed(key: StringName, value: int) -> void:
	if value != 0 and key == ANSWER_FLAG:
		_remember()


func _remember() -> void:
	var given: int = answer(WorldStateService.instance())
	if given == UNANSWERED or _journal == null:
		return
	if given <= BLAMED:
		_journal.add_memory(MEMORY, SILENT_TITLE, SILENT_BODY, BADGE, SOURCE)
	else:
		_journal.add_memory(MEMORY, TOLD_TITLE, TOLD_BODY, BADGE, SOURCE)
