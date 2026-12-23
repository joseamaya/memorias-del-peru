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

## Todos los muros unidos, para la pieza lejana del barrio.
var whole: MeshPile = MeshPile.new()
var far_pieces: Array[MeshInstance3D] = []

var _ground: Callable = Callable()
var _cells: Dictionary[Vector2i, Array] = {}
var _fills: Dictionary[Vector2i, MeshPile] = {}
## Cerca y lejos.
var _materials: Array[ShaderMaterial] = []


## Deja en [param queue] los muros, tramo a tramo y después celda a celda.
func enqueue(layout: NeighborhoodLayout, ground: Callable, queue: DressingQueue) -> void:
	_ground = ground
	var cells: Array[Vector2i] = []
	for segment: PackedVector2Array in layout.wall_segments():
		var cell: Vector2i = _cell_of(segment)
		if not cell in cells:
			cells.append(cell)
		queue.add(_add_segment.bind(segment))
	queue.add(_add_shadow)
	for cell: Vector2i in cells:
		queue.add(_add_cell.bind(cell))


func _cell_of(segment: PackedVector2Array) -> Vector2i:
	return Vector2i(((segment[0] + segment[1]) * 0.5 / CELL).round())


## Colisión y datos de un tramo.
func _add_segment(segment: PackedVector2Array) -> void:
	var copies: Array[Array] = []
	var wall: Node3D = TerrainWall.build(
		self,
		segment[0],
		segment[1],
		NeighborhoodLayout.WALL_SIZE,
		CuscoBlockout.STONE,
		_ground,
		[],
		"PircaPatio",
		copies
	)
	(wall.get_node("Mesh") as MeshInstance3D).visible = false
	var cell: Vector2i = _cell_of(segment)
	if not _cells.has(cell):
		_cells[cell] = []
		_fills[cell] = MeshPile.new()
	_cells[cell].append(segment)
	_fills[cell].add(copies[0])
	whole.add(copies[0])


func _add_shadow() -> void:
	var shadow: MeshInstance3D = _piece("WallShadows", whole.to_mesh())
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_materials = [
		SurfaceMaterials.layer_material(SurfaceMaterials.Layer.PLASTER, DryStone.FILL_TINT),
		far_wall_material()
	]


static func far_wall_material() -> ShaderMaterial:
	return SurfaceMaterials.layer_material(SurfaceMaterials.Layer.STONE, FAR_TINT)


func _add_cell(cell: Vector2i) -> void:
	var fill: ArrayMesh = _fills[cell].to_mesh()
	var lines: Array[PackedVector2Array] = []
	lines.assign(_cells[cell])
	var near: MeshInstance3D = _piece("Fill", fill)
	near.material_override = _materials[0]
	near.visibility_range_end = NEAR
	var far: MeshInstance3D = _piece("FarWall", fill)
	far.material_override = _materials[1]
	far.visibility_range_begin = NEAR - OVERLAP
	far_pieces.append(far)
	var stones: DryStone = DryStone.new()
	stones.name = "Stones"
	add_child(stones)
	var cover: MultiMeshInstance3D = stones.cover_lines(
		lines, NeighborhoodLayout.WALL_SIZE, _ground, fill.get_aabb().get_center(), GRAIN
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
