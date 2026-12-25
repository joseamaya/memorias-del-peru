class_name SurfaceMaterials
extends RefCounted
## Materiales con texturas de detalle (alcance §6.2): un solo
## shader triplanar sobre dos Texture2DArray de shared_assets. Los modelos
## eligen la capa por la clase de superficie que escribe el generador de
## Blender; el terreno, los muros y las cajas usan una capa fija.

## Capas del array, en el orden de shared_assets/textures (LICENSE.md).
enum Layer { STONE, PLASTER, THATCH, WOOD, FABRIC, GRASS, DIRT, ROCK, SOIL }

const SHADER_PATH: String = "res://shared_assets/materials/superficie_triplanar.gdshader"
const GROUND_SHADER_PATH: String = "res://shared_assets/materials/suelo_pisado.gdshader"
const SOLID_GROUND_SHADER_PATH: String = "res://shared_assets/materials/suelo_pisado_opaco.gdshader"
const WATER_SHADER_PATH: String = "res://shared_assets/materials/agua.gdshader"
## Ancho del borde roto: más adentro, la tierra tapa siempre del todo.
const PLAZA_RIM: float = 5.2
const DETAIL_PATH: String = "res://shared_assets/textures/superficies_detalle.webp"
const NORMAL_PATH: String = "res://shared_assets/textures/superficies_normal.webp"
## Repeticiones por metro de cada capa, en el orden de [enum Layer].
##
## Las capas de terreno y muro van finas a propósito: con una repetición cada
## 3 m el barro se leía como manchas de un metro y la piedra como blobs
## blancos. A escala de grano el patrón deja de verse y la variación de gran
## escala (macro) rompe la repetición.
const LAYER_SCALES: PackedFloat32Array = [1.6, 1.1, 1.2, 1.0, 3.0, 0.5, 1.2, 0.8, 1.4]
## Corrección de color por clase (alfa = intensidad), en el orden de [enum Layer].
## Atenúa los tintes de los modelos generados sin volver a exportarlos.
const LAYER_TINTS: Array[Color] = [
	Color(0.62, 0.60, 0.56, 0.35),
	Color(0.58, 0.54, 0.48, 0.5),
	Color(0.55, 0.44, 0.24, 0.3),
	Color(1.0, 1.0, 1.0, 0.0),
	Color(1.0, 1.0, 1.0, 0.0),
	Color(1.0, 1.0, 1.0, 0.0),
	Color(1.0, 1.0, 1.0, 0.0),
	Color(1.0, 1.0, 1.0, 0.0),
	Color(1.0, 1.0, 1.0, 0.0),
]

static var _model_material: ShaderMaterial = null


## Material compartido de los modelos generados: capa según la clase de
## superficie, color por vértice y proyección en coordenadas del objeto.
static func model_material() -> ShaderMaterial:
	if _model_material == null:
		_model_material = _base_material()
	return _model_material


## Material de la vegetación generada: como [method model_material], y además
## se mece con el viento. [param bend] es la flexión por metro² de altura.
static func vegetation_material(bend: float) -> ShaderMaterial:
	var material: ShaderMaterial = _base_material()
	material.set_shader_parameter("wind_bend", bend)
	return material


## Material de capa fija [param layer] con [param tint] lineal. Con
## [param use_vertex_color], el tinte multiplica el color por vértice.
static func layer_material(
	layer: Layer, tint: Color, use_vertex_color: bool = false
) -> ShaderMaterial:
	var material: ShaderMaterial = _base_material()
	material.set_shader_parameter("fixed_layer", int(layer))
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("use_vertex_color", use_vertex_color)
	material.set_shader_parameter("world_projection", true)
	return material


## Tierra pisada de una cinta de [param width] metros; su malla lleva en U la
## posición a lo ancho.
static func trail_material(width: float) -> ShaderMaterial:
	var material: ShaderMaterial = _array_material(GROUND_SHADER_PATH)
	material.set_shader_parameter("ribbon_width", width)
	material.set_shader_parameter("fade", clampf(width * 0.35, 0.4, 1.3))
	return material


## Tierra pisada de una plaza redonda con centro en el mundo [param center].
static func plaza_material(center: Vector2, radius: float) -> ShaderMaterial:
	var material: ShaderMaterial = _array_material(GROUND_SHADER_PATH)
	material.set_shader_parameter("disk", Vector3(center.x, center.y, radius))
	material.set_shader_parameter("fade", 2.6)
	return material


## Viste una plaza de triángulos sueltos: opaco el centro, que tapa el terreno y
## ahorra pintarlo, y transparente el borde roto.
static func cover_plaza(plaza: MeshInstance3D, center: Vector2, radius: float) -> void:
	var points: PackedVector3Array = plaza.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var middle: Vector3 = plaza.mesh.get_aabb().get_center()
	var parts: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for index: int in range(0, points.size(), 3):
		var reach: float = 0.0
		for corner: int in 3:
			var away: Vector3 = points[index + corner] - middle
			reach = maxf(reach, Vector2(away.x, away.z).length())
		parts[0 if reach < radius - PLAZA_RIM else 1].append_array(points.slice(index, index + 3))
	var rim: ShaderMaterial = plaza_material(center, radius)
	var solid: ShaderMaterial = rim.duplicate() as ShaderMaterial
	solid.shader = load(SOLID_GROUND_SHADER_PATH) as Shader
	var mesh: ArrayMesh = ArrayMesh.new()
	for part: int in 2:
		var normals: PackedVector3Array = PackedVector3Array()
		normals.resize(parts[part].size())
		normals.fill(Vector3.UP)
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = parts[part]
		arrays[Mesh.ARRAY_NORMAL] = normals
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(part, solid if part == 0 else rim)
	plaza.mesh = mesh
	plaza.material_override = null


static func water_material() -> ShaderMaterial:
	return _array_material(WATER_SHADER_PATH)


## Pone el material de superficie del proyecto en las mallas de los modelos
## generados por `pch_models.py` (una superficie con la clase en UV y sin
## material propio). Devuelve cuántas mallas cambió.
static func apply_to_model(root: Node) -> int:
	if root == null:
		return 0
	var changed: int = 0
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for node: Node in meshes:
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		var array_mesh: ArrayMesh = mesh_instance.mesh as ArrayMesh
		if array_mesh == null:
			continue
		if has_surface_class(array_mesh) and not _is_named(array_mesh.surface_get_material(0)):
			mesh_instance.material_override = model_material()
			changed += 1
	return changed


static func _is_named(material: Material) -> bool:
	return material != null and not material.resource_name.is_empty()


## Verdadero si la primera superficie de [param mesh] trae UV (la clase de
## superficie del generador).
static func has_surface_class(mesh: Mesh) -> bool:
	var array_mesh: ArrayMesh = mesh as ArrayMesh
	if array_mesh == null or array_mesh.get_surface_count() == 0:
		return false
	return (array_mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV) != 0


static func _array_material(path: String) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(path) as Shader
	material.set_shader_parameter("detail_array", load(DETAIL_PATH) as TextureLayered)
	material.set_shader_parameter("normal_array", load(NORMAL_PATH) as TextureLayered)
	return material


static func _base_material() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(SHADER_PATH) as Shader
	material.set_shader_parameter("detail_array", load(DETAIL_PATH) as TextureLayered)
	material.set_shader_parameter("normal_array", load(NORMAL_PATH) as TextureLayered)
	material.set_shader_parameter("layer_scale", LAYER_SCALES)
	material.set_shader_parameter("layer_tint", PackedColorArray(LAYER_TINTS))
	# Relieve sin exagerar: a media distancia separa una pared de una calcomanía;
	# de cerca, un exceso convierte la tierra apisonada en grava.
	material.set_shader_parameter("normal_strength", 0.75)
	material.set_shader_parameter("roughness_floor", 0.85)
	return material
