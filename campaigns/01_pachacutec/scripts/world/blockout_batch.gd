class_name BlockoutBatch
extends RefCounted
## Fusiona las piezas quietas de un blockout en pocas mallas por zona.
##
## Cada caja de [BlockoutKit] es una malla con su material: una orden de dibujo
## propia, y otra más por cada pase de sombra. Aquí se juntan por celdas, con el
## color en los vértices y un solo material. Las piezas originales se ocultan y no
## se borran: conservan colisión, nombre y metadatos para las pruebas y las
## herramientas de revisión.

## Lado de la celda. Mayor junta más; menor deja descartar lo que no se ve.
const CELL: float = 120.0
## Tipo de las mallas fusionadas: la auditoría de flotantes revisa las originales.
const KIND: String = "Lote"


## Fusiona lo que cuelga de [param root], salvo lo que está bajo alguno de los
## nodos de [param keep]. Devuelve cuántas piezas ha juntado.
static func merge(root: Node3D, keep: Array[Node] = []) -> int:
	var cells: Dictionary[Vector2i, SurfaceTool] = {}
	var merged: int = 0
	var inverse: Transform3D = root.global_transform.affine_inverse()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		if not _is_plain(piece) or _is_kept(piece, keep):
			continue
		var local: Transform3D = inverse * piece.global_transform
		var cell: Vector2i = Vector2i(
			floori(local.origin.x / CELL + 0.5), floori(local.origin.z / CELL + 0.5)
		)
		if not cells.has(cell):
			cells[cell] = SurfaceTool.new()
			cells[cell].begin(Mesh.PRIMITIVE_TRIANGLES)
		_append(cells[cell], piece, local)
		piece.visible = false
		merged += 1
	var material: StandardMaterial3D = BlockoutKit.material(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	for cell: Vector2i in cells:
		var batch: MeshInstance3D = MeshInstance3D.new()
		batch.name = "Batch_%d_%d" % [cell.x, cell.y]
		batch.set_meta(&"blockout_kind", KIND)
		batch.mesh = cells[cell].commit()
		batch.material_override = material
		root.add_child(batch)
	return merged


## Solo piezas de color liso que proyectan sombra: los suelos y el agua, que no
## la proyectan, siguen aparte.
static func _is_plain(piece: MeshInstance3D) -> bool:
	var material: StandardMaterial3D = piece.material_override as StandardMaterial3D
	return (
		piece.visible
		and piece.mesh != null
		and piece.mesh.get_surface_count() == 1
		and piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		and piece.visibility_range_end == 0.0
		and material != null
		and material.albedo_texture == null
		and material.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL
		and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		and material.cull_mode == BaseMaterial3D.CULL_BACK
		and not material.emission_enabled
	)


static func _is_kept(piece: Node, keep: Array[Node]) -> bool:
	for node: Node in keep:
		if node == piece or node.is_ancestor_of(piece):
			return true
	return false


static func _append(surface: SurfaceTool, piece: MeshInstance3D, local: Transform3D) -> void:
	var arrays: Array = piece.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var order: PackedInt32Array = PackedInt32Array(range(points.size()))
	if arrays[Mesh.ARRAY_INDEX] != null:
		order = arrays[Mesh.ARRAY_INDEX]
	var color: Color = (piece.material_override as StandardMaterial3D).albedo_color
	for index: int in order:
		surface.set_color(color)
		surface.set_normal((local.basis * normals[index]).normalized())
		surface.add_vertex(local * points[index])
