class_name NpcPosts
extends RefCounted
## Qué hace cada NPC ahora, dónde y con quién, según su horario.
##
## Quienes conversan en la misma ancla se emparejan en orden de alta: el resultado
## depende solo de la hora y la fase, así que no hay que guardarlo. Si son
## impares, el último se queda sin pareja.

const CONVERSE: StringName = &"converse"

## Puestos de oficio del sector, ya en el mundo.
var spots: Dictionary[StringName, WorkSpot] = {}
## Todos a la casa más cercana, sea la hora que sea.
var sheltered: bool = false

var _anchors: NpcAnchors = null
var _targets: Dictionary[StringName, StringName] = {}
var _activities: Dictionary[StringName, StringName] = {}
var _partners: Dictionary[StringName, StringName] = {}
var _taken: Dictionary[StringName, WorkSpot] = {}
## Con qué se calculó lo anterior: el director pregunta cada fotograma.
var _count: int = 0
var _minute: int = -1
var _conditions: Dictionary[StringName, int] = {}
var _absent: Dictionary[StringName, bool] = {}
var _was_sheltered: bool = false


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
		and sheltered == _was_sheltered
	):
		return
	_minute = minute
	_count = definitions.size()
	_conditions = conditions.duplicate()
	_absent = absent.duplicate()
	_was_sheltered = sheltered
	_partners.clear()
	_taken.clear()
	var waiting: Dictionary[StringName, StringName] = {}
	for definition: NpcDefinition in definitions:
		var id: StringName = definition.id
		var anchor: StringName = _anchors.resolve(
			definition.get_anchor(minute, conditions), definition.home_anchor
		)
		if sheltered and not definition.stays_out:
			_targets[id] = _anchors.nearest_door(anchor)
			_activities[id] = &"rest"
			continue
		_targets[id] = anchor
		_activities[id] = definition.get_activity(minute, conditions)
		var entry: ScheduleEntry = definition.get_entry(minute, conditions)
		if entry != null and spots.has(entry.spot_id):
			_taken[id] = spots[entry.spot_id]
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


## Puesto de oficio que ocupa, o `null`.
func get_spot(id: StringName) -> WorkSpot:
	return _taken.get(id)


## Lo que fija su sitio dentro del ancla: el puesto o la pareja; vacío, el anillo.
func get_mark(id: StringName) -> StringName:
	var spot: WorkSpot = get_spot(id)
	return spot.id if spot != null else get_partner(id)


## Sitio de un NPC en [param anchor_id]. De dos que conversan, el primero de
## [param order] guarda el suyo y el otro se le acerca.
func goal_for(id: StringName, anchor_id: StringName, order: Dictionary[StringName, int]) -> Vector3:
	var spot: WorkSpot = get_spot(id)
	if spot != null and spot.anchor_id == anchor_id:
		return _anchors.standing_at(spot.at, anchor_id)
	var partner: StringName = get_partner(id)
	if partner != &"" and order[partner] < order[id]:
		return _anchors.goal_beside(order[partner], anchor_id)
	return _anchors.goal_for(order[id], anchor_id)
