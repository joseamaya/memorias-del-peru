class_name CampStandard
extends Node3D
## Estandarte del campamento chanca, de maqueta.

const HEIGHT: float = 4.2


func _ready() -> void:
	var cylinder: CylinderMesh = CylinderMesh.new()
	cylinder.top_radius = 0.06
	cylinder.bottom_radius = 0.08
	cylinder.height = HEIGHT
	cylinder.radial_segments = 7
	_add(&"Pole", cylinder, Color(0.32, 0.22, 0.13), Vector3(0.0, HEIGHT * 0.5, 0.0))
	var flag: BoxMesh = BoxMesh.new()
	flag.size = Vector3(1.3, 0.85, 0.05)
	_add(&"Cloth", flag, Color(0.58, 0.18, 0.14), Vector3(0.75, HEIGHT - 0.6, 0.0))


func _add(part: StringName, mesh: Mesh, color: Color, at: Vector3) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = BlockoutKit.material(color)
	node.position = at
	add_child(node)
