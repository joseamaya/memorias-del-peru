class_name ChancaBody
extends RefCounted
## Cuerpo de maqueta del guerrero chanca: una cápsula con un casco de tela.

const BODY_COLOR: Color = Color(0.55, 0.30, 0.22)
const HEAD_COLOR: Color = Color(0.72, 0.58, 0.38)


## Añade las mallas a [param parent] y devuelve la del cuerpo.
static func build(parent: Node3D, radius: float, height: float) -> MeshInstance3D:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	capsule.radial_segments = 8
	capsule.rings = 4
	var cap: CylinderMesh = CylinderMesh.new()
	cap.top_radius = 0.0
	cap.bottom_radius = 0.24
	cap.height = 0.26
	cap.radial_segments = 7
	_add(parent, &"Head", cap, HEAD_COLOR, height - 0.05)
	return _add(parent, &"Body", capsule, BODY_COLOR, height * 0.5)


static func _add(
	parent: Node3D, part: StringName, mesh: Mesh, color: Color, height: float
) -> MeshInstance3D:
	var cloth: StandardMaterial3D = StandardMaterial3D.new()
	cloth.albedo_color = color
	cloth.roughness = 0.95
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = cloth
	node.position = Vector3(0.0, height, 0.0)
	parent.add_child(node)
	return node
