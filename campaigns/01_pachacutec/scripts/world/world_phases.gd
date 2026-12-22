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


## Índice de la fase, o -1 si el nombre no está en la lista.
static func index_of(phase: StringName) -> int:
	return ORDER.find(phase)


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
