extends RefCounted
## Vecinos con modelo: los 28 tienen el suyo, una sola pieza por persona y un
## clip para cada gesto del horario.

const FOLDER: String = "res://campaigns/01_pachacutec/data/npcs"
const TOTAL: int = 28
const GESTURES: Array[StringName] = [&"idle", &"walk", &"converse", &"work", &"rest", &"guard"]
const MAX_TRIANGLES: int = 25000
## La memoria de vídeo se reparte entre los 20 aspectos.
const MAX_ATLAS: int = 1024


func test_every_npc_has_model_and_skin() -> bool:
	var everyone: Array[NpcDefinition] = _everyone()
	var ok: bool = everyone.size() == TOTAL
	for npc: NpcDefinition in everyone:
		var look: NpcLook = npc.look
		ok = ok and look != null and look.model != null and look.skin != null
		ok = ok and look.body_scale > 0.7 and look.body_scale < 1.0
	return ok


## El relieve se pinta sobre una malla concreta: con el de otra, las arrugas y los
## pliegues saldrían fuera de sitio.
func test_relief_belongs_to_its_model() -> bool:
	var ok: bool = true
	for npc: NpcDefinition in _everyone():
		var look: NpcLook = npc.look
		ok = ok and look.relief != null and look.roughness != null
		if not ok:
			return false
		var expected: String = look.model.resource_path.get_basename() + "_normal.webp"
		ok = ok and look.relief.resource_path == expected
		ok = ok and look.skin.get_width() <= MAX_ATLAS and look.relief.get_width() <= MAX_ATLAS
	return ok


func test_each_person_is_one_piece() -> bool:
	var ok: bool = true
	for npc: NpcDefinition in _everyone():
		var model: Node = npc.look.model.instantiate()
		var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
		ok = ok and meshes.size() == 1
		var mesh: ArrayMesh = (meshes[0] as MeshInstance3D).mesh as ArrayMesh
		ok = ok and mesh.get_surface_count() == 1
		ok = ok and mesh.surface_get_array_index_len(0) / 3.0 <= MAX_TRIANGLES
		model.free()
	return ok


## Los de tier 0 y 1 son personas concretas: nadie más lleva su aspecto.
func test_named_npcs_do_not_share_look() -> bool:
	var owners: Dictionary[NpcLook, int] = {}
	var everyone: Array[NpcDefinition] = _everyone()
	for npc: NpcDefinition in everyone:
		owners[npc.look] = owners.get(npc.look, 0) + 1
	for npc: NpcDefinition in everyone:
		if npc.tier < 2 and owners[npc.look] > 1:
			return false
	return true


func test_every_gesture_has_a_clip() -> bool:
	var model: Node = _definition("npc_madre").look.model.instantiate()
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D
	var library: AnimationLibrary = NpcClips.get_library(skeleton)
	var ok: bool = NpcClips.get_library(skeleton) == library
	for gesture: StringName in GESTURES:
		ok = ok and library.has_animation(gesture)
		ok = ok and library.get_animation(gesture).loop_mode == Animation.LOOP_LINEAR
		# Una pista que no encuentra su hueso dejaría el cuerpo en cruz.
		var path: NodePath = library.get_animation(gesture).track_get_path(0)
		ok = ok and model.has_node(NodePath(path.get_concatenated_names()))
	model.free()
	return ok


func test_actor_uses_model_or_blockout() -> bool:
	var dressed: NpcSimActor = NpcSimActor.new()
	dressed.setup(_definition("npc_madre"), null)
	var plain: NpcSimActor = NpcSimActor.new()
	var bare: NpcDefinition = _definition("npc_tejedora").duplicate() as NpcDefinition
	bare.look = null
	plain.setup(bare, null)
	var talk: NpcInteractable = dressed.get_node("Talk") as NpcInteractable
	var ok: bool = (
		dressed.get_node("Body") is NpcFigure
		and plain.get_node("Body") is MeshInstance3D
		and talk.highlight_target == dressed.get_node("Body")
	)
	dressed.free()
	plain.free()
	return ok


func _definition(npc: String) -> NpcDefinition:
	return load("%s/%s.tres" % [FOLDER, npc]) as NpcDefinition


func _everyone() -> Array[NpcDefinition]:
	var everyone: Array[NpcDefinition] = []
	for file: String in ResourceLoader.list_directory(FOLDER):
		if file.begins_with("npc_"):
			everyone.append(load("%s/%s" % [FOLDER, file]) as NpcDefinition)
	return everyone
