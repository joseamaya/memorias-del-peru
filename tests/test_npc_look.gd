extends RefCounted
## Vecinos con modelo: datos completos, una sola pieza por persona y un clip
## para cada gesto del horario.

const DATA: String = "res://campaigns/01_pachacutec/data/npcs/%s.tres"
const DRESSED: Array[String] = ["npc_madre", "npc_hermana", "npc_vecino_pirca"]
const GESTURES: Array[StringName] = [&"idle", &"walk", &"converse", &"work", &"rest", &"guard"]
const MAX_TRIANGLES: int = 25000


func test_dressed_npcs_have_model_and_skin() -> bool:
	var ok: bool = true
	for npc: String in DRESSED:
		var look: NpcLook = _definition(npc).look
		ok = ok and look != null and look.model != null and look.skin != null
		ok = ok and look.body_scale > 0.8 and look.body_scale < 1.0
	return ok


func test_each_person_is_one_piece() -> bool:
	var ok: bool = true
	for npc: String in DRESSED:
		var model: Node = _definition(npc).look.model.instantiate()
		var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
		ok = ok and meshes.size() == 1
		var mesh: ArrayMesh = (meshes[0] as MeshInstance3D).mesh as ArrayMesh
		ok = ok and mesh.get_surface_count() == 1
		ok = ok and mesh.surface_get_array_index_len(0) / 3.0 <= MAX_TRIANGLES
		model.free()
	return ok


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
	plain.setup(_definition("npc_tejedora"), null)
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
	return load(DATA % npc) as NpcDefinition
