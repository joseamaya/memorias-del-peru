class_name WorldPhases
extends RefCounted
## Las cinco fases del mundo de la campaña 01 (D8), en orden y como lista cerrada.
##
## El código usa estas constantes, no textos sueltos: un nombre mal escrito no
## compila. En los datos, los horarios de los NPC y los POI usan el índice.

const PAZ: StringName = &"paz"
const NOTICIA: StringName = &"noticia"
const GUERRA: StringName = &"guerra"
const POSGUERRA: StringName = &"posguerra"
const OBRA: StringName = &"obra"
const ORDER: Array[StringName] = [PAZ, NOTICIA, GUERRA, POSGUERRA, OBRA]
## Clave con la que un horario pide una fase: `conditions = { fase: 1 }`.
const CONDITION_KEY: StringName = &"fase"
## Clave con la que los datos preguntan a quién se contó la noticia (M02), y la
## bandera que lo guarda. 0 = sin decidir o partida anterior a M02.
const NEWS_KEY: StringName = &"aviso"
const NEWS_FLAG: StringName = &"m02_aviso"
const NEWS_EVERYONE: int = 1
const NEWS_CURACA_ONLY: int = 2
## Qué fue de la hermana (M03). 0 = sin decidir o partida anterior: está en casa.
const SISTER_KEY: StringName = &"hermana"
const SISTER_FLAG: StringName = &"m03_hermana"
const SISTER_GONE: int = 1
const SISTER_STAYS: int = 2
## 1 cuando ya se fueron los que se iban: tras decidir lo de la hermana y en
## todas las fases siguientes.
const LEFT_KEY: StringName = &"partida"
## De qué lado quedó la pirca entre las dos casas (S01). 0 = sin levantar.
const WALL_KEY: StringName = &"pirca"
const WALL_FLAG: StringName = &"s01_pirca"
const WALL_WEST: int = 1
const WALL_EAST: int = 2
## Qué fue del maíz del almacén (S01). 0 = sin decidir: al partir se lo llevan.
const STORE_KEY: StringName = &"almacen"
const STORE_FLAG: StringName = &"s01_deposito"
const STORE_EMPTY: int = 1
const STORE_HALF: int = 2
const STORE_FULL: int = 3
## Qué jornada toca: los vecinos alternan [constant DAY_TURNS] días distintos. La
## primera, 0, es la de la rutina sin condición.
const DAY_KEY: StringName = &"jornada"
const DAY_TURNS: int = 3
## En qué momento está la víspera de Carmenca ([method EveNight.moment]) y a qué
## entrada se mandó a los honderos.
const EVE_KEY: StringName = &"vispera"
const SLINGERS_KEY: StringName = &"honderos"
## Qué pasó con el agua (S01): 0 sin decidir, 1 molienda, 2 chacra, 3 turnos.
const WATER_KEY: StringName = &"agua"
const WATER_FLAGS: Array[StringName] = [
	&"s01_agua_molienda", &"s01_agua_chacra", &"s01_agua_turnos"
]
## Cuánto hace de Carmenca ([method Aftermath.moment]) y si Chanan ya contó a los
## suyos.
const AFTER_KEY: StringName = &"despues"
const COUNT_KEY: StringName = &"cuenta"
## Vecinos heridos que se ven hoy, de 0 a 4 ([method Aftermath.wounded]).
const WOUNDED_KEY: StringName = &"heridos"
## Quién riega la chacra del agricultor ([method FarmTurn.choice]), y si Chanan ya
## mandó preguntar a cada vecino y todavía no se le ha oído.
const TURN_KEY: StringName = &"turno"
const ASK_MILLER_KEY: StringName = &"turno_molendera"
const ASK_WITNESS_KEY: StringName = &"turno_vecino"
## Qué se le contestó al anciano ([method ElderReproach.answer]) y dónde están él y
## su nieto ([method ElderReproach.whereabouts]).
const REPROACH_KEY: StringName = &"reproche"
const ELDER_KEY: StringName = &"abuelo"
## Decisiones que cambian la calle o lo que se cuenta en ella.
const DECISION_FLAGS: Array[StringName] = [
	NEWS_FLAG,
	SISTER_FLAG,
	WALL_FLAG,
	STORE_FLAG,
	EveNight.SPEECH_FLAG,
	EveNight.SLINGERS_FLAG,
	EveNight.DONE_FLAG,
	CarmencaBattle.VICTORY_FLAG,
	Aftermath.COUNT_FLAG,
	FarmTurn.ASKED_FLAG,
	FarmTurn.MILLER_FLAG,
	FarmTurn.WITNESS_FLAG,
	FarmTurn.CHOICE_FLAG,
	ElderReproach.ANSWER_FLAG,
]


## Índice de la fase, o -1 si el nombre no está en la lista.
static func index_of(phase: StringName) -> int:
	return ORDER.find(phase)


## Lo que los datos pueden preguntar sobre el mundo en la fase [param index].
static func conditions_for(index: int, state: WorldStateService) -> Dictionary[StringName, int]:
	var sister: int = state.get_flag(SISTER_FLAG)
	var left: bool = sister != 0 or index >= index_of(GUERRA)
	return {
		CONDITION_KEY: index,
		NEWS_KEY: state.get_flag(NEWS_FLAG),
		SISTER_KEY: sister,
		LEFT_KEY: 1 if left else 0,
		WALL_KEY: state.get_flag(WALL_FLAG),
		STORE_KEY: state.get_flag(STORE_FLAG),
		EVE_KEY: EveNight.moment(state),
		SLINGERS_KEY: state.get_flag(EveNight.SLINGERS_FLAG),
		WATER_KEY: water_choice(state),
		AFTER_KEY: Aftermath.moment(state),
		COUNT_KEY: state.get_flag(Aftermath.COUNT_FLAG),
		WOUNDED_KEY: Aftermath.wounded(state),
		TURN_KEY: FarmTurn.choice(state),
		REPROACH_KEY: ElderReproach.answer(state),
		ELDER_KEY: ElderReproach.whereabouts(state),
		ASK_MILLER_KEY: 1 if FarmTurn.is_waiting(state, FarmTurn.MILLER_FLAG) else 0,
		ASK_WITNESS_KEY: 1 if FarmTurn.is_waiting(state, FarmTurn.WITNESS_FLAG) else 0,
	}


static func water_choice(state: WorldStateService) -> int:
	for index: int in WATER_FLAGS.size():
		if state.has_flag(WATER_FLAGS[index]):
			return index + 1
	return 0


## Jornada que corresponde al día [param day] (el primero es 1).
static func turn_of(day: int) -> int:
	return maxi(day - 1, 0) % DAY_TURNS


## Lleva el mundo a [param phase]. La historia no retrocede: pedir una fase ya
## superada no hace nada, así que restaurar una misión antigua no deshace nada.
static func advance_to(phase: StringName) -> bool:
	var index: int = index_of(phase)
	if index < 0:
		push_error("Fase del mundo desconocida: «%s»" % phase)
		return false
	var state: WorldStateService = WorldStateService.instance()
	if state == null or index <= index_of(state.get_phase()):
		return false
	state.set_phase(phase)
	return true
