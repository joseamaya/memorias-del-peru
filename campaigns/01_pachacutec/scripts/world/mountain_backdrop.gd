class_name MountainBackdrop
extends Node3D
## Sierra lejana alrededor de la región: solo se mira, no se pisa (PCH-061).
##
## Ocho piezas de malla sin colisión ni sombra. Empiezan donde acaba el terreno y
## se hunden un poco por dentro para que no se vea la junta.

const FOLDER: String = "res://campaigns/01_pachacutec/assets/terrain/"
const SHADER_PATH: String = "res://campaigns/01_pachacutec/assets/terrain/montanas_lejos.gdshader"
const HALF: float = 8192.0
const CELLS: int = 512
const UNIT: float = 1.0 / 8.0
const STEP: float = 64.0
## Bordes de las piezas; la del centro es la región y no se construye.
const CUTS: Array[float] = [-8128.0, -1984.0, 1984.0, 8128.0]
const SUNK_FROM: float = 2040.0
const SUNK: float = 45.0

var _codes: PackedByteArray = PackedByteArray()


func _ready() -> void:
	load_heights()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(SHADER_PATH) as Shader
	material.set_shader_parameter("tint_map", load(FOLDER + "montanas_lejos_color.webp"))
	material.set_shader_parameter("normal_map", load(FOLDER + "montanas_lejos_normal.webp"))
	material.set_shader_parameter("half_extent", HALF)
	for row: int in 3:
		for column: int in 3:
			if row != 1 or column != 1:
				_add_piece(column, row, material)


func load_heights() -> void:
	_codes = (load(FOLDER + "montanas_lejos.png") as Image).get_data()


## Altura de la sierra lejana en ese punto del mundo.
func height_at(x: float, z: float) -> float:
	var cell: float = HALF * 2.0 / CELLS
	var u: float = clampf((x + HALF) / cell - 0.5, 0.0, CELLS - 1.001)
	var v: float = clampf((z + HALF) / cell - 0.5, 0.0, CELLS - 1.001)
	var at: int = int(v) * CELLS + int(u)
	var share: float = u - int(u)
	var top: float = lerpf(_height(at), _height(at + 1), share)
	var bottom: float = lerpf(_height(at + CELLS), _height(at + CELLS + 1), share)
	return lerpf(top, bottom, v - int(v))


func _height(index: int) -> float:
	return float((_codes[index * 3] << 8) + _codes[index * 3 + 1]) * UNIT


func _add_piece(column: int, row: int, material: ShaderMaterial) -> void:
	var columns: int = roundi((CUTS[column + 1] - CUTS[column]) / STEP) + 1
	var rows: int = roundi((CUTS[row + 1] - CUTS[row]) / STEP) + 1
	var vertices: PackedVector3Array = PackedVector3Array()
	var indices: PackedInt32Array = PackedInt32Array()
	for j: int in rows:
		var z: float = CUTS[row] + j * STEP
		for i: int in columns:
			var x: float = CUTS[column] + i * STEP
			var y: float = height_at(x, z)
			if maxf(absf(x), absf(z)) < SUNK_FROM:
				y -= SUNK
			vertices.append(Vector3(x, y, z))
			if i > 0 and j > 0:
				var here: int = j * columns + i
				var above: int = here - columns
				indices.append_array([above - 1, above, here, above - 1, here, here - 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = "Sierra_%d_%d" % [column, row]
	piece.set_meta(&"blockout_kind", "Sierra")
	piece.mesh = mesh
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
