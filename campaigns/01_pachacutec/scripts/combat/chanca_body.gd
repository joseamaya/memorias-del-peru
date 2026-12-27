class_name ChancaBody
extends RefCounted
## Cuerpo de maqueta y porra del guerrero chanca: una cápsula con casco de tela.

const CLUB_DAMAGE_MIN: float = 9.0
const CLUB_DAMAGE_MAX: float = 15.0
const CLUB_COOLDOWN: float = 1.15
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


static func club(reach: float) -> CombatWeapon:
	var weapon: CombatWeapon = CombatWeapon.new()
	weapon.kind = CombatWeapon.Kind.CLUB
	weapon.damage_min = CLUB_DAMAGE_MIN
	weapon.damage_max = CLUB_DAMAGE_MAX
	weapon.range_min = 0.7
	weapon.range_max = reach
	weapon.charge_full_seconds = 0.6
	weapon.stamina_cost = 0.0
	weapon.cooldown_seconds = CLUB_COOLDOWN
	weapon.windup_seconds = 0.28
	weapon.active_seconds = 0.12
	weapon.recovery_seconds = 0.35
	return weapon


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
