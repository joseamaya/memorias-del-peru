class_name NpcPosts
extends RefCounted
## Qué hace cada NPC ahora, dónde y con quién, según su horario.
##
## Quienes conversan en la misma ancla se emparejan en orden de alta: el resultado
## depende solo de la hora y la fase, así que no hay que guardarlo. Si son
## impares, el último se queda sin pareja.

const CONVERSE: StringName = &"converse"

var _anchors: NpcAnchors = null
var _targets: Dictionary[StringName, StringName] = {}
var _activities: Dictionary[StringName, StringName] = {}
var _partners: Dictionary[StringName, StringName] = {}
## Con qué se calculó lo anterior: el director pregunta cada fotograma.
var _count: int = 0
var _minute: int = -1
var _conditions: Dictionary[StringName, int] = {}
var _absent: Dictionary[StringName, bool] = {}


func setup(anchors: NpcAnchors) -> void:
	_anchors = anchors


func update(
	definitions: Array[NpcDefinition],
	minute: int,
	conditions: Dictionary[StringName, int],
	absent: Dictionary[StringName, bool]
) -> void:
	if (
		minute == _minute
		and definitions.size() == _count
		and conditions == _conditions
		and absent == _absent
	):
		return
	_minute = minute
	_count = definitions.size()
	_conditions = conditions.duplicate()
	_absent = absent.duplicate()
	_partners.clear()
	var waiting: Dictionary[StringName, StringName] = {}
	for definition: NpcDefinition in definitions:
		var id: StringName = definition.id
		var anchor: StringName = _anchors.resolve(
			definition.get_anchor(minute, conditions), definition.home_anchor
		)
		_targets[id] = anchor
		_activities[id] = definition.get_activity(minute, conditions)
		if _activities[id] != CONVERSE or absent.has(id) or _anchors.is_indoor(anchor):
			continue
		if waiting.has(anchor):
			_partners[id] = waiting[anchor]
			_partners[waiting[anchor]] = id
			waiting.erase(anchor)
		else:
			waiting[anchor] = id


func get_anchor(id: StringName) -> StringName:
	return _targets.get(id, &"")


func get_activity(id: StringName) -> StringName:
	return _activities.get(id, &"idle")


## Con quién conversa, o vacío.
func get_partner(id: StringName) -> StringName:
	return _partners.get(id, &"")
