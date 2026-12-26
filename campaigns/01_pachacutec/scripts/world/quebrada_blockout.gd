class_name QuebradaBlockout
extends Node3D
## S4 — Quebrada alta: andenes de papa, queñual, salto de agua, cueva, cantera,
## refugio de pastores y corral de altura. Los recursos no son todavía interactivos.
##
## Aquí están los puntos de interés, los andenes y la colisión del refugio; el
## aspecto y las rocas los pone [QuebradaArt].

const STONE: Color = Color(0.60, 0.56, 0.48)
const WALL: Color = Color(0.72, 0.66, 0.54)
const REFUGE: Vector2 = Vector2(20.0, 55.0)
const REFUGE_SIZE: Vector3 = Vector3(4.5, 2.2, 3.5)
## Es pequeña: más lejos da tiempo a vestirla por partes.
const DRESS_NEAR: float = 230.0
## Lo que no se cruza andando, para la navegación: x, z y radio.
const OBSTACLES: Array[Vector3] = [
	Vector3(12.0, -76.0, 22.0),
	Vector3(-113.0, -56.0, 20.0),
	Vector3(-82.0, 54.0, 12.0),
	Vector3(-66.0, 54.0, 12.0),
	Vector3(-50.0, 54.0, 12.0),
	Vector3(20.0, 55.0, 4.5),
	Vector3(20.0, 102.0, 8.2),
	Vector3(29.4, 102.3, 4.0),
]
const LABELS: Dictionary[String, Vector2] = {
	"POI-10 · Terrazas altas de papa": Vector2(-66.0, 55.0),
	"POI-11 · Bosque de queñua": Vector2(-20.0, -25.0),
	"POI-13 · Salto de agua": Vector2(10.0, -70.0),
	"POI-25 · Cueva con ofrendas": Vector2(-115.0, -55.0),
	"POI-14 · Cantera de piedra": Vector2(70.0, 35.0),
	"POI-32 · Corral de altura": QuebradaCorral.CENTER,
}

var _region: CampaignRegion = null
var _poi_labels: Array[Label3D] = []


func _ready() -> void:
	_region = get_tree().get_first_node_in_group(&"campaign_region") as CampaignRegion
	if _region == null:
		push_error("QuebradaBlockout: falta el terreno regional.")
		return
	for text: String in LABELS:
		var at: Vector2 = LABELS[text]
		_poi_labels.append(BlockoutKit.add_label(self, text, _label_at(at.x, at.y)))
	_build_refuge()
	var terraces: ContourTerraces = ContourTerraces.new()
	terraces.name = "ContourTerraces"
	add_child(terraces)
	terraces.build(_ground)
	var dressing: DressingQueue = DressingQueue.new()
	dressing.name = "Dressing"
	dressing.near = DRESS_NEAR
	add_child(dressing)
	QuebradaArt.dress(self, _ground, _region, terraces, dressing)
	dressing.start()


func get_poi_count() -> int:
	return _poi_labels.size()


func get_mesh_count() -> int:
	return find_children("*", "MeshInstance3D", true, false).size()


func get_collision_count() -> int:
	return find_children("*", "StaticBody3D", true, false).size()


## Cimiento y muros quedan ocultos: se ve el modelo.
func _build_refuge() -> void:
	var ground: float = _ground(REFUGE.x, REFUGE.y)
	BlockoutKit.add_plinth(self, _ground, REFUGE, REFUGE_SIZE, STONE)
	BlockoutKit.add_box(
		self,
		REFUGE_SIZE,
		Vector3(REFUGE.x, ground + 1.1, REFUGE.y),
		WALL,
		true,
		Basis.IDENTITY,
		"Refugio"
	)
	for mesh: Node in find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).visible = false


func _label_at(x: float, z: float) -> Vector3:
	return Vector3(x, _ground(x, z) + 4.0, z)


func _ground(x: float, z: float) -> float:
	if _region == null:
		return global_position.y
	# La del suelo que se ve y se pisa: `height_at` se aparta de ella en los cortes.
	var point: Vector3 = global_position + Vector3(x, 0.0, z)
	return TerrainNavmesh.height_at(_region.get_terrain(), point)
