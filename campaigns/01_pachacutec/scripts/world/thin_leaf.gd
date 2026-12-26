class_name ThinLeaf
extends RefCounted
## Matas de hoja fina que se repiten por miles.
##
## Los modelos traen cada hoja dos veces, con los triángulos del revés para verla
## por detrás. Aquí queda una sola cara, que `hoja_fina.gdshader` pinta por los
## dos lados.

const SHADER_PATH: String = "res://shared_assets/materials/hoja_fina.gdshader"


## Copia de [param source], una mata de hojas que nacen juntas y se abren, solo
## con las caras que miran al centro: las de fuera son las mismas, del revés.
## Conserva las versiones simplificadas que se dibujan de lejos.
static func single_sided(source: Mesh) -> ArrayMesh:
	var arrays: Array = source.surface_get_arrays(0)
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var far: Dictionary = {}
	var data: Dictionary = RenderingServer.mesh_get_surface(source.get_rid(), 0)
	var levels: Array = data.get("lods", [])
	for level: Dictionary in levels:
		var bytes: PackedByteArray = level["index_data"]
		far[level["edge_length"]] = _inward_faces(arrays, _indices(bytes))
	arrays[Mesh.ARRAY_INDEX] = _inward_faces(arrays, order)
	var result: ArrayMesh = ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], far)
	return result


static func material(bend: float) -> ShaderMaterial:
	var result: ShaderMaterial = SurfaceMaterials.vegetation_material(bend)
	result.shader = load(SHADER_PATH) as Shader
	return result


static func _inward_faces(arrays: Array, order: PackedInt32Array) -> PackedInt32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var kept: PackedInt32Array = PackedInt32Array()
	for first: int in range(0, order.size(), 3):
		var middle: Vector3 = Vector3.ZERO
		var facing: Vector3 = Vector3.ZERO
		for corner: int in 3:
			middle += points[order[first + corner]]
			facing += normals[order[first + corner]]
		if Vector2(middle.x, middle.z).dot(Vector2(facing.x, facing.z)) < 0.0:
			kept.append_array(order.slice(first, first + 3))
	return kept


## Una mata tiene pocos vértices: el motor guarda sus índices en 16 bits.
static func _indices(bytes: PackedByteArray) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for at: int in range(0, bytes.size(), 2):
		result.append(bytes.decode_u16(at))
	return result
