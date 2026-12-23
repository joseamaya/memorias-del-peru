class_name NeighborhoodWalls
extends Node3D
## Pircas de los patios de un barrio: colisión, piedras de cerca y muro liso de
## lejos.
##
## Las piedras sueltas son lo más caro del barrio. A más de [constant NEAR] metros
## se cambian por el mismo muro con textura de piedra.

const CELL: float = 16.0
const NEAR: float = 34.0
## Cerca y lejos se pisan un poco para que nunca falten los dos.
const OVERLAP: float = 1.5
const GRAIN: float = 1.35
## Lineal, como el color de las piedras sueltas.
const FAR_TINT: Color = Color(0.20, 0.175, 0.14)

## Todos los muros en una malla, para la pieza lejana del barrio.
var whole: ArrayMesh = null
var far_pieces: Array[MeshInstance3D] = []


func build(layout: NeighborhoodLayout, ground: Callable) -> void:
	var cells: Dictionary[Vector2i, Array] = {}
	var fills: Dictionary[Vector2i, SurfaceTool] = {}
	var shade: SurfaceTool = SurfaceTool.new()
	shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for segment: PackedVector2Array in layout.wall_segments():
		var wall: Node3D = TerrainWall.build(
			self,
			segment[0],
			segment[1],
			NeighborhoodLayout.WALL_SIZE,
			CuscoBlockout.STONE,
			ground,
			[],
			"PircaPatio"
		)
		var piece: MeshInstance3D = wall.get_node("Mesh") as MeshInstance3D
		piece.visible = false
		var cell: Vector2i = Vector2i(((segment[0] + segment[1]) * 0.5 / CELL).round())
		if not cells.has(cell):
			cells[cell] = []
			fills[cell] = SurfaceTool.new()
			fills[cell].begin(Mesh.PRIMITIVE_TRIANGLES)
		cells[cell].append(segment)
		fills[cell].append_from(piece.mesh, 0, Transform3D.IDENTITY)
		shade.append_from(piece.mesh, 0, Transform3D.IDENTITY)
	whole = shade.commit()
	var shadow: MeshInstance3D = _piece("WallShadows", whole)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var near_material: ShaderMaterial = SurfaceMaterials.layer_material(
		SurfaceMaterials.Layer.PLASTER, DryStone.FILL_TINT
	)
	var far_material: ShaderMaterial = far_wall_material()
	for cell: Vector2i in cells:
		var lines: Array[PackedVector2Array] = []
		lines.assign(cells[cell])
		_add_cell(fills[cell].commit(), lines, ground, [near_material, far_material])


static func far_wall_material() -> ShaderMaterial:
	return SurfaceMaterials.layer_material(SurfaceMaterials.Layer.STONE, FAR_TINT)


func _add_cell(
	fill: ArrayMesh,
	lines: Array[PackedVector2Array],
	ground: Callable,
	materials: Array[ShaderMaterial]
) -> void:
	var near: MeshInstance3D = _piece("Fill", fill)
	near.material_override = materials[0]
	near.visibility_range_end = NEAR
	var far: MeshInstance3D = _piece("FarWall", fill)
	far.material_override = materials[1]
	far.visibility_range_begin = NEAR - OVERLAP
	far_pieces.append(far)
	var stones: DryStone = DryStone.new()
	stones.name = "Stones"
	add_child(stones)
	var cover: MultiMeshInstance3D = stones.cover_lines(
		lines, NeighborhoodLayout.WALL_SIZE, ground, fill.get_aabb().get_center(), GRAIN
	)
	cover.visibility_range_end = NEAR


func _piece(title: String, mesh: Mesh) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = title
	piece.set_meta(&"blockout_kind", BlockoutBatch.KIND)
	piece.mesh = mesh
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece, true)
	return piece
