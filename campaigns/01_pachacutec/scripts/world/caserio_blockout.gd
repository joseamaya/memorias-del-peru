class_name CaserioBlockout
extends Node3D
## S7 — Caserío del camino: cinco casas alrededor de un patio, con era, corral y
## huertos, en un rellano entre la llacta y la quebrada. No vive nadie todavía.
##
## El sitio y su forma son ficticios (GN). El trazado está en
## [constant CaserioArt.LAYOUT] y el aspecto lo pone [CaserioArt].

## Es pequeño: más lejos da tiempo a vestirlo por partes.
const DRESS_NEAR: float = 180.0
## Centro del patio.
const YARD: Vector2 = Vector2(-5.0, 4.0)

var _region: CampaignRegion = null


func _ready() -> void:
	_region = get_tree().get_first_node_in_group(&"campaign_region") as CampaignRegion
	if _region == null:
		push_error("CaserioBlockout: falta el terreno regional.")
		return
	var label: Vector3 = Vector3(YARD.x, _ground(YARD.x, YARD.y) + 4.0, YARD.y)
	BlockoutKit.add_label(self, "POI-33 · Caserío del camino", label)
	var dressing: DressingQueue = DressingQueue.new()
	dressing.name = "Dressing"
	dressing.near = DRESS_NEAR
	add_child(dressing)
	CaserioArt.dress(self, _ground, dressing)
	dressing.start()


func _ground(x: float, z: float) -> float:
	var point: Vector3 = global_position + Vector3(x, 0.0, z)
	return TerrainNavmesh.height_at(_region.get_terrain(), point)
