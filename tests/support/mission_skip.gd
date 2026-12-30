class_name MissionSkip
extends RefCounted
## Da por jugadas las misiones que un recorrido necesita pasar, bandera a
## bandera y en orden, como si las cumpliera el jugador.

const NEWS_FLAGS: Array[StringName] = [
	&"m02_noticia",
	&"m02_rumor_mercado",
	&"m02_rumor_plaza",
	&"m02_rumor_coricancha",
	&"m02_mirador",
]


## Termina M02. Por defecto se calla la noticia: no falta ningún vecino.
static func finish_news(told: int = WorldPhases.NEWS_CURACA_ONLY) -> void:
	var state: WorldStateService = WorldStateService.instance()
	for flag: StringName in NEWS_FLAGS:
		state.set_flag(flag, 1)
	state.set_flag(WorldPhases.NEWS_FLAG, told)


## Pasa la primera etapa de M03. Por defecto la hermana se queda.
static func decide_sister(choice: int = WorldPhases.SISTER_STAYS) -> void:
	WorldStateService.instance().set_flag(WorldPhases.SISTER_FLAG, choice)


## Pasa el discurso de M04: empieza la tarde de la víspera.
static func hear_speech() -> void:
	WorldStateService.instance().set_flag(EveNight.SPEECH_FLAG, 1)


## Termina M04: ya es el día de la batalla.
static func sleep_eve() -> void:
	hear_speech()
	EveNight.wake()
