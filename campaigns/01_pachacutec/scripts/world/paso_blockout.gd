class_name PasoBlockout
extends Node3D
## S5 — Paso: camino en zigzag, refugio de pirca, mirador sobre el valle y altar
## de altura.
##
## Aquí están los puntos de interés y la colisión del refugio; el aspecto, las
## rocas y la nieve los pone [PasoArt]. Sin clima ni combate.

const STONE: Color = Color(0.62, 0.58, 0.52)
## El refugio abre hacia el camino, que pasa al norte.
const REFUGE: Vector2 = Vector2(2.0, 12.0)
const REFUGE_SIZE: Vector3 = Vector3(6.0, 2.15, 4.6)
const REFUGE_OPENING: float = 3.2
const REFUGE_WALL: float = 0.6
## Ancho y largo de la rampa de la entrada.
const RAMP: Vector2 = Vector2(3.1, 1.3)
const EARTH: Color = Color(0.36, 0.29, 0.20)
const MIRADOR: Vector2 = Vector2(131.0, -118.0)
const ALTAR: Vector2 = Vector2(-80.0, 65.0)
## Lo que no se cruza andando, para la navegación: x, z y radio.
const OBSTACLES: Array[Vector3] = [Vector3(2.0, 12.0, 4.0), Vector3(-80.0, 66.4, 2.0)]
## Es pequeño: más lejos da tiempo a vestirlo por partes.
const DRESS_NEAR: float = 230.0
const LABELS: Dictionary[String, Vector2] = {
	"POI-24 · Refugio de pirca": REFUGE,
	"POI-23 · Mirador del paso": MIRADOR,
	"POI-30 · Altar de altura": ALTAR,
}

var _region: CampaignRegion = null
var _poi_labels: Array[Label3D] = []


func _ready() -> void:
	_region = get_tree().get_first_node_in_group(&"campaign_region") as CampaignRegion
	if _region == null:
		push_error("PasoBlockout: falta el terreno regional.")
		return
	for text: String in LABELS:
		var at: Vector2 = LABELS[text]
		var spot: Vector3 = Vector3(at.x, _ground(at.x, at.y) + 4.0, at.y)
		_poi_labels.append(BlockoutKit.add_label(self, text, spot))
	_build_refuge()
	var dressing: DressingQueue = DressingQueue.new()
	dressing.name = "Dressing"
	dressing.near = DRESS_NEAR
	add_child(dressing)
	PasoArt.dress(self, _ground, dressing)
	dressing.start()


func get_poi_count() -> int:
	return _poi_labels.size()


func get_mesh_count() -> int:
	return find_children("*", "MeshInstance3D", true, false).size()


func get_collision_count() -> int:
	return find_children("*", "StaticBody3D", true, false).size()


## Altura del piso, como la calcula [NeighborhoodArt] para el modelo.
func refuge_floor() -> float:
	var top: float = -INF
	for side: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var corner: Vector2 = REFUGE + side * Vector2(REFUGE_SIZE.x, REFUGE_SIZE.z) * 0.5
		top = maxf(top, _ground(corner.x, corner.y))
	return maxf(top, _ground(REFUGE.x, REFUGE.y)) + NeighborhoodArt.LIFT


## Muros y piso, ocultos: se ve el modelo.
func _build_refuge() -> void:
	var half: Vector2 = Vector2(REFUGE_SIZE.x, REFUGE_SIZE.z) * 0.5
	var thick: float = REFUGE_WALL
	var stub: float = (REFUGE_SIZE.x - REFUGE_OPENING) * 0.5
	BlockoutKit.add_plinth(self, _ground, REFUGE, REFUGE_SIZE, STONE)
	_wall(Vector2(0.0, half.y - thick * 0.5), Vector2(REFUGE_SIZE.x, thick))
	for side: float in [-1.0, 1.0]:
		_wall(Vector2(side * (half.x - thick * 0.5), 0.0), Vector2(thick, REFUGE_SIZE.z))
		var pier: float = side * (half.x - stub * 0.5)
		_wall(Vector2(pier, -half.y + thick * 0.5), Vector2(stub, thick))
	_box(Vector2.ZERO, Vector3(REFUGE_SIZE.x, 0.6, REFUGE_SIZE.z), -0.3, "Foundation")
	for mesh: Node in find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).visible = false
	_build_ramp()


## Tierra apisonada hasta el piso: el jugador no sube escalones.
func _build_ramp() -> void:
	var foot: Vector2 = REFUGE + Vector2(0.0, -REFUGE_SIZE.z * 0.5 - RAMP.y)
	var low: Vector3 = Vector3(foot.x, _ground(foot.x, foot.y) - 0.04, foot.y)
	var high: Vector3 = Vector3(REFUGE.x, refuge_floor(), foot.y + RAMP.y + 0.05)
	var along: Vector3 = low.direction_to(high)
	var tilt: Basis = Basis(Vector3.RIGHT, -asin(along.y))
	var size: Vector3 = Vector3(RAMP.x, 0.4, low.distance_to(high))
	var middle: Vector3 = (low + high) * 0.5 - tilt.y * size.y * 0.5
	var ramp: Node3D = BlockoutKit.add_box(self, size, middle, STONE, true, tilt, "Rampa")
	var mesh: MeshInstance3D = ramp.find_children("*", "MeshInstance3D", false, false)[0]
	mesh.material_override = SurfaceMaterials.layer_material(SurfaceMaterials.Layer.DIRT, EARTH)


func _wall(offset: Vector2, plan: Vector2) -> void:
	_box(offset, Vector3(plan.x, REFUGE_SIZE.y, plan.y), REFUGE_SIZE.y * 0.5, "Refugio")


func _box(offset: Vector2, size: Vector3, lift: float, title: String) -> void:
	var at: Vector2 = REFUGE + offset
	var spot: Vector3 = Vector3(at.x, refuge_floor() + lift, at.y)
	BlockoutKit.add_box(self, size, spot, STONE, true, Basis.IDENTITY, title)


func _ground(x: float, z: float) -> float:
	if _region == null:
		return global_position.y
	# La del suelo que se ve y se pisa: `height_at` se aparta de ella en los cortes.
	var point: Vector3 = global_position + Vector3(x, 0.0, z)
	return TerrainNavmesh.height_at(_region.get_terrain(), point)
