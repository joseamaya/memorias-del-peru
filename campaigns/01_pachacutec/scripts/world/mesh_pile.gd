class_name MeshPile
extends RefCounted
## Une mallas en una sola con los datos que ya están en memoria.
##
## `SurfaceTool.append_from` y `surface_get_arrays` leen la malla de la gráfica y la
## hacen esperar: con cientos de piezas, la ciudad paraba el juego un segundo.

static var _model_arrays: Dictionary[String, Array] = {}

var _vertices: PackedVector3Array = PackedVector3Array()
var _normals: PackedVector3Array = PackedVector3Array()
var _colors: PackedColorArray = PackedColorArray()
var _uvs: PackedVector2Array = PackedVector2Array()
var _indices: PackedInt32Array = PackedInt32Array()


## Datos de la primera superficie de [param mesh]. Los modelos importados se leen
## una vez y se guardan; las figuras básicas no pasan por la gráfica.
static func arrays_of(mesh: Mesh) -> Array:
	var primitive: PrimitiveMesh = mesh as PrimitiveMesh
	if primitive != null:
		return primitive.get_mesh_arrays()
	var path: String = mesh.resource_path
	if path.is_empty():
		return mesh.surface_get_arrays(0)
	if not _model_arrays.has(path):
		_model_arrays[path] = mesh.surface_get_arrays(0)
	return _model_arrays[path]


## Añade una superficie. Todas las de un montón llevan los mismos atributos; si
## [param placed] escala, lo hace igual en los tres ejes.
func add(arrays: Array, placed: Transform3D = Transform3D.IDENTITY) -> void:
	var first: int = _vertices.size()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	_vertices.append_array(placed * points)
	_normals.append_array(Transform3D(placed.basis.orthonormalized(), Vector3.ZERO) * normals)
	if arrays[Mesh.ARRAY_COLOR] != null:
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		_colors.append_array(colors)
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		_uvs.append_array(uvs)
	if arrays[Mesh.ARRAY_INDEX] == null:
		_indices.append_array(PackedInt32Array(range(first, first + points.size())))
		return
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for index: int in order:
		_indices.append(first + index)


## Datos unidos, listos para [method ArrayMesh.add_surface_from_arrays].
func to_arrays() -> Array:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	if _colors.size() == _vertices.size():
		arrays[Mesh.ARRAY_COLOR] = _colors
	if _uvs.size() == _vertices.size():
		arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	return arrays


func to_mesh() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, to_arrays())
	return mesh
