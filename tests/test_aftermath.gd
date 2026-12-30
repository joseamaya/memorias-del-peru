extends RefCounted
## Lo que deja la batalla de Carmenca (F4 4.3.8): cuántos heridos, hasta cuándo y
## qué fosos quedan hundidos.

const PITS: Dictionary[StringName, StringName] = {
	&"oeste": &"defensa_1",
	&"sur": &"defensa_2",
	&"noroeste": &"defensa_3",
	&"noreste": &"defensa_4",
}
const WON_ON: int = 3


## Uno siempre, uno por cada entrada sin foso donde no se peleó y uno si en la
## pausa quedó alguien sin levantar. El foso de donde se peleó no cuenta.
func test_wounded_count() -> bool:
	var ok: bool = _count([], false) == 3 and _count([], true) == 4
	ok = ok and _count([&"sur"], false) == 2 and _count([&"sur", &"noroeste"], false) == 1
	ok = ok and _count([&"sur", &"noroeste"], true) == 2
	return ok and _count([&"oeste", &"noreste"], false) == 3


func test_wounded_stay_three_days() -> bool:
	var state: WorldStateService = WorldStateService.instance()
	_count([], true)
	var ok: bool = Aftermath.wounded(state) == 0
	state.set_flag(CarmencaBattle.VICTORY_FLAG, 1)
	state.set_flag(Aftermath.DAY_FLAG, WON_ON)
	for passed: int in 5:
		WorldClockService.instance().set_time(WON_ON + passed, 600.0)
		ok = ok and Aftermath.wounded(state) == (4 if passed < Aftermath.WOUNDED_DAYS else 0)
	# Una partida ganada antes de que se contaran tiene uno.
	WorldClockService.instance().set_time(WON_ON, 600.0)
	state.set_flag(Aftermath.WOUNDED_FLAG, 0)
	ok = ok and Aftermath.wounded(state) == 1
	state.clear()
	WorldClockService.instance().set_time(1, 600.0)
	return ok


## Solo se hunde lo que se cavó y donde se peleó.
func test_fought_pits_sink() -> bool:
	_count([&"oeste", &"sur"], false)
	var state: WorldStateService = WorldStateService.instance()
	var ok: bool = state.get_change(&"defensa_1") == DefenseWorks.SUNK
	ok = ok and state.get_change(&"defensa_2") == 1
	ok = ok and not state.has_change(&"defensa_3") and not state.has_change(&"defensa_4")
	state.clear()
	return ok


## Heridos con los fosos [param pits] hechos y peleando en el oeste y el noreste.
func _count(pits: Array[StringName], left: bool) -> int:
	var state: WorldStateService = WorldStateService.instance()
	state.clear()
	for id: StringName in pits:
		state.set_change(PITS[id], 1)
	Aftermath.leave_marks([&"oeste", &"noreste"], left)
	return state.get_flag(Aftermath.WOUNDED_FLAG)
