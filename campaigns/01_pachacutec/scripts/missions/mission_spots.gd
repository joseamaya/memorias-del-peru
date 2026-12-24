class_name MissionSpots
extends Node3D
## Coloca en el Cusco los puntos de encargo de las misiones.

## Se usó un punto antes de que nadie lo pidiera; lleva la clave de lo que dice.
signal looked_early(notice_key: StringName)


func build(catalog: MissionCatalog, blockout: CuscoBlockout, region: CampaignRegion) -> void:
	for mission: MissionDefinition in catalog.missions:
		for spot: MissionSpot in mission.spots:
			_add_spot(spot, blockout, region)


func _add_spot(data: MissionSpot, blockout: CuscoBlockout, region: CampaignRegion) -> void:
	var point: Vector3 = blockout.to_global(Vector3(data.position.x, 0.0, data.position.y))
	point.y = region.height_at(point.x, point.z)
	var root: Node3D = Node3D.new()
	root.name = "Spot_%s" % data.flag
	root.position = point
	add_child(root)
	var mesh: MeshInstance3D = (
		PropModel.fitted(data.model, data.size) if data.model != null else _box(data)
	)
	root.add_child(mesh)
	var spot: FlagInteractable = FlagInteractable.new()
	spot.name = "Interact"
	spot.flag = data.flag
	spot.requires_flag = data.requires_flag
	spot.text_key = data.text_key
	spot.early_text_key = data.early_text_key
	spot.looked_early.connect(looked_early.emit.bind(data.early_notice_key))
	spot.interact_size = data.size
	spot.highlight_target = mesh
	root.add_child(spot)


func _box(data: MissionSpot) -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = data.size
	mesh.mesh = box
	mesh.material_override = BlockoutKit.material(data.color)
	mesh.position = Vector3(0.0, data.size.y * 0.5, 0.0)
	return mesh
