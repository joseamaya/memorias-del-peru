class_name FarmTool
extends Interactable
## La chaquitaclla del agricultor, clavada en su surco después de Carmenca (N).
##
## Mirarla dice lo que Yauri recuerda de la conversación de la víspera.

signal looked_at(line: StringName)

## Desde el centro del Cusco: dentro del cerco, a un paso de la entrada.
const PLACE: Vector2 = Vector2(-122.9, -48.4)
const SECONDS: float = 6.0
const MODEL: String = "pch_prop_chaquitaclla"
const TEXT: StringName = &"PCH_M05_HERRAMIENTA"
## Según [constant EveNight.FARMER_FLAG]; 0 = no se habló con él.
const LINES: Array[StringName] = [
	&"PCH_M05_HERRAMIENTA_0",
	&"PCH_M05_HERRAMIENTA_1",
	&"PCH_M05_HERRAMIENTA_2",
	&"PCH_M05_HERRAMIENTA_3",
]
const INTERACT_LAYER: int = 4
const REACH: Vector3 = Vector3(0.9, 1.7, 0.9)
const VISIBLE_TO: float = 60.0


func _ready() -> void:
	hand_action = &"none"
	var piece: MeshInstance3D = PropModel.open(MODEL)
	piece.name = "Model"
	piece.visibility_range_end = VISIBLE_TO
	add_child(piece)
	highlight_target = piece
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = INTERACT_LAYER
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = REACH
	shape.shape = box
	body.add_child(shape)
	body.position.y = REACH.y * 0.5
	add_child(body)


func interact(_interactor: Node3D) -> void:
	looked_at.emit(get_line())


func get_interaction_text() -> String:
	return tr(String(TEXT))


static func get_line() -> StringName:
	var said: int = WorldStateService.instance().get_flag(EveNight.FARMER_FLAG)
	return LINES[clampi(said, 0, LINES.size() - 1)]
