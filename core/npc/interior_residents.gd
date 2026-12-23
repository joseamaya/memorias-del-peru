class_name InteriorResidents
extends Node
## Pone dentro de una casa a los NPC que están en ella cuando entra el jugador.
##
## Fuera, el director deja de enseñarlos al llegar a su puerta. Dentro son otro
## cuerpo con la misma definición: conversan igual. Se van con la sala.

## Labor de quien trabaja dentro ([WorkSpot]); sin ella, el gesto genérico.
var work: WorkSpot = null

var _director: NpcDirector = null


func setup(interiors: InteriorController, director: NpcDirector) -> void:
	_director = director
	interiors.entered.connect(_on_entered)


func _on_entered(door: InteriorDoor, room: InteriorRoom) -> void:
	if door.anchor_id == &"":
		return
	var residents: Array[NpcDefinition] = _get_residents(door.anchor_id)
	for index: int in mini(residents.size(), InteriorRoom.RESIDENT_SPOTS.size()):
		var spot: Vector2 = InteriorRoom.RESIDENT_SPOTS[index]
		var actor: NpcSimActor = NpcSimActor.new()
		actor.setup(residents[index], null)
		actor.position = Vector3(spot.x, NpcDirector.BODY_OFFSET, spot.y)
		room.add_child(actor)
		if work != null and _director.posts.get_activity(actor.id) == &"work":
			_give_work(actor, room)
		actor.set_task(_director.posts.get_activity(actor.id), Vector3.ZERO)
		actor.set_lod(NpcSimActor.Lod.ANIMATED)


## El objeto va delante, hacia el centro de la sala, que es adonde mira.
func _give_work(actor: NpcSimActor, room: InteriorRoom) -> void:
	actor.set_spot(work)
	var prop: Node3D = work.build_prop()
	if prop == null:
		return
	var feet: Vector3 = actor.position - Vector3.UP * NpcDirector.BODY_OFFSET
	prop.position = feet + feet.direction_to(Vector3.ZERO) * work.at.distance_to(work.facing)
	room.add_child(prop)


## Quién está dentro de la casa cuya puerta es [param anchor_id].
func _get_residents(anchor_id: StringName) -> Array[NpcDefinition]:
	var result: Array[NpcDefinition] = []
	for definition: NpcDefinition in _director.get_definitions():
		if _director.get_anchor(definition.id) == anchor_id and _director.is_indoors(definition.id):
			result.append(definition)
	return result
