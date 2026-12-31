class_name NpcFigure
extends Node3D
## Cuerpo de un vecino con modelo: una malla, un material y sus gestos.

const BLEND: float = 0.35
## Grosor de la suela por debajo del pie del modelo.
const SOLE: float = 0.02
## Se simplifican antes con la distancia: a tres metros no se nota, y en un corro
## de dieciocho ahorra una quinta parte de los triángulos.
const LOD_BIAS: float = 0.35

## Hueso que lleva el objeto de cada gesto y su sitio en el espacio del modelo
## al empezar el gesto: con la mano derecha se mece la piedra, y el torso lleva la carga.
const HOLDS: Dictionary[StringName, Array] = {
	&"carry": ["spine_03", Vector3(0.0, 0.98, -0.36)],
	&"grind": ["hand_r", Vector3(0.0, 0.28, -0.47)],
}

static var _materials: Dictionary[Texture2D, StandardMaterial3D] = {}

var _player: AnimationPlayer = null
var _meshes: Array[MeshInstance3D] = []
var _skeleton: Skeleton3D = null
var _held: BoneAttachment3D = null
var _scale: float = 1.0


## Monta el modelo con los pies [param drop] metros por debajo del nodo.
func setup(look: NpcLook, drop: float) -> void:
	var model: Node3D = look.model.instantiate() as Node3D
	_scale = look.body_scale
	model.scale = Vector3.ONE * _scale
	model.position.y = SOLE * _scale - drop
	add_child(model)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.material_override = _material_for(look)
		mesh.lod_bias = LOD_BIAS
		_meshes.append(mesh)
	_skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	_player = AnimationPlayer.new()
	_player.name = "Animation"
	model.add_child(_player)
	_player.add_animation_library(&"", NpcClips.get_library(_skeleton))


## Reproduce [param gesture] desde [param phase] (0 a 1), para que dos vecinos
## no se muevan a la vez. Con [param moving] en falso, de lejos, queda la
## postura y no proyecta sombra.
func play(gesture: StringName, phase: float, moving: bool, walk_speed: float) -> void:
	for mesh: MeshInstance3D in _meshes:
		mesh.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if moving
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
	var speed: float = 1.0
	if gesture == NpcGestures.WALK:
		speed = walk_speed / (NpcClips.WALK_SPEED * _scale)
	elif gesture == NpcGestures.CARRY:
		speed = walk_speed / (NpcClips.CARRY_SPEED * _scale)
	var section: Vector2 = Vector2(0.0, _player.get_animation(gesture).length)
	if NpcClips.SECTIONS.has(gesture):
		section = NpcClips.SECTIONS[gesture]
	if _player.current_animation != gesture:
		_player.play_section(gesture, section.x, section.y, BLEND if moving else 0.0, speed)
		_player.seek(lerpf(section.x, section.y, phase), true)
	elif moving:
		_player.play_section(gesture, section.x, section.y, BLEND, speed)
	if not moving:
		_player.pause()


## Pone en sus manos lo de [param spot] para [param gesture]; nulo lo quita.
func hold(spot: WorkSpot, gesture: StringName) -> void:
	if _held != null:
		_held.queue_free()
		_held = null
	var thing: Node3D = spot.build_held() if spot != null and HOLDS.has(gesture) else null
	if thing == null:
		return
	_held = BoneAttachment3D.new()
	_skeleton.add_child(_held)
	_held.bone_name = HOLDS[gesture][0]
	var bone: int = _skeleton.find_bone(_held.bone_name)
	NpcClips.pose_at_start(_skeleton, _player.get_animation(gesture))
	var grip: Transform3D = (
		NpcCraftClips.model_frame(_skeleton) * NpcCraftClips.bone_frame(_skeleton, bone)
	)
	var place: Vector3 = HOLDS[gesture][1]
	thing.transform = grip.affine_inverse() * Transform3D(Basis.IDENTITY, place)
	_held.add_child(thing)


func stop() -> void:
	_player.stop(true)


static func _material_for(look: NpcLook) -> StandardMaterial3D:
	if _materials.has(look.skin):
		return _materials[look.skin]
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = look.skin
	material.roughness = 0.88
	material.metallic_specular = 0.25
	# La tela es una sola hoja: se ve también por dentro.
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if look.relief != null and look.roughness != null:
		material.normal_enabled = true
		material.normal_texture = look.relief
		material.roughness = 1.0
		material.roughness_texture = look.roughness
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		material.metallic_specular = 0.4
		# Los vértices traen la sombra de los huecos: axilas, cuello y bajo el manto.
		material.vertex_color_use_as_albedo = true
	_materials[look.skin] = material
	return material
