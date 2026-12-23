class_name NpcFigure
extends Node3D
## Cuerpo de un vecino con modelo: una malla, un material y sus gestos.

const BLEND: float = 0.35
## Grosor de la suela por debajo del pie del modelo.
const SOLE: float = 0.02

static var _materials: Dictionary[Texture2D, StandardMaterial3D] = {}

var _player: AnimationPlayer = null
var _meshes: Array[MeshInstance3D] = []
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
		mesh.material_override = _material_for(look.skin)
		_meshes.append(mesh)
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D
	_player = AnimationPlayer.new()
	_player.name = "Animation"
	model.add_child(_player)
	_player.add_animation_library(&"", NpcClips.get_library(skeleton))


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


func stop() -> void:
	_player.stop(true)


static func _material_for(skin: Texture2D) -> StandardMaterial3D:
	if not _materials.has(skin):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_texture = skin
		material.roughness = 0.88
		material.metallic_specular = 0.25
		# La tela es una sola hoja: se ve también por dentro.
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[skin] = material
	return _materials[skin]
