class_name FootstepFloors
extends Node
## Sonidos de paso del jugador: tierra por defecto y piedra donde el cuerpo que
## pisa lo declara. El agua la pone [RiverWading].

const STONE: StringName = &"stone"
const EARTH_SOUNDS: Array[AudioStream] = [
	preload("res://shared_assets/audio/pasos_tierra_01.wav"),
	preload("res://shared_assets/audio/pasos_tierra_02.wav"),
	preload("res://shared_assets/audio/pasos_tierra_03.wav"),
]
const STONE_SOUNDS: Array[AudioStream] = [
	preload("res://shared_assets/audio/pasos_piedra_01.wav"),
	preload("res://shared_assets/audio/pasos_piedra_02.wav"),
	preload("res://shared_assets/audio/pasos_piedra_03.wav"),
]


## El jugador se crea en el _ready() del mundo, después que este nodo.
func _physics_process(_delta: float) -> void:
	var player: PlayerFPS = get_tree().get_first_node_in_group(&"player") as PlayerFPS
	if player == null:
		return
	player.footstep_streams = EARTH_SOUNDS
	var stone: FootstepSet = FootstepSet.new()
	stone.surface = STONE
	stone.streams = STONE_SOUNDS
	player.footstep_sets.append(stone)
	set_physics_process(false)


## Declara de piedra los cuerpos de [param root], él incluido.
static func mark_stone(root: Node) -> void:
	if root is StaticBody3D:
		root.set_meta(PlayerFPS.FOOTSTEP_SURFACE_META, STONE)
	for child: Node in root.get_children():
		mark_stone(child)
