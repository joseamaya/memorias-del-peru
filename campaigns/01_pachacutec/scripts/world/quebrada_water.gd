class_name QuebradaWater
extends Node3D
## Arroyo de la quebrada: brota entre rocas, salta a una poza y baja al río.
## Lugar ficticio (GN).

const SHADER: Shader = preload("res://shared_assets/materials/agua_viva.gdshader")
const SOUND: AudioStream = preload("res://shared_assets/audio/agua_arroyo.wav")
## Donde brota y por dónde va hasta el borde del salto.
const UPPER: Array[Vector2] = [
	Vector2(17.0, -30.0),
	Vector2(14.5, -38.0),
	Vector2(15.5, -47.0),
	Vector2(13.0, -55.0),
	Vector2(12.6, -61.0)
]
## El salto, en dos caídas: z y altura sobre la poza.
const FALL: Array[Vector2] = [
	Vector2(-61.0, 12.6),
	Vector2(-62.4, 12.3),
	Vector2(-63.3, 11.2),
	Vector2(-63.9, 9.4),
	Vector2(-64.3, 6.7),
	Vector2(-65.4, 6.2),
	Vector2(-66.6, 5.9),
	Vector2(-67.3, 4.8),
	Vector2(-67.8, 2.8),
	Vector2(-68.1, -0.1),
]
const FALL_X: float = 12.6
const POOL: Vector2 = Vector2(12.4, -73.0)
const POOL_RADIUS: float = 4.6
const OUTLET: Vector2 = Vector2(14.0, -78.5)
const STREAM_WIDTH: float = 1.8
const BED_WIDTH: float = 3.4
const FALL_WIDTH: float = 2.3
const DOWNHILL_STEP: float = 3.0
const RIVER_NEAR: float = 16.0
const VISIBLE_TO: float = 420.0

var _ground: Callable = Callable()
var _region: CampaignRegion = null


## [param ground] es la altura del suelo tal como se dibuja: el agua va pegada a él.
func enqueue(ground: Callable, region: CampaignRegion, queue: DressingQueue) -> void:
	_ground = ground
	_region = region
	queue.add(_build_streams)
	queue.add(_build_fall)
	queue.add(_build_pool)
	queue.add(_build_mist)


func pool_level() -> float:
	return _height(POOL) + 0.28


## Cauce de abajo: sigue la pendiente hasta el río.
func lower_course() -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array([OUTLET])
	var heading: Vector2 = Vector2(0.0, -1.0)
	for _i: int in 90:
		var at: Vector2 = result[result.size() - 1]
		var world: Vector2 = at + Vector2(global_position.x, global_position.z)
		var river: float = _region.get_river_z(world.x) - global_position.z
		if at.y - river < RIVER_NEAR:
			# Junto al río el suelo es casi llano: el último tramo va derecho.
			result.append(Vector2(at.x + 2.0, river + _region.get_river_width() * 0.3))
			break
		var fall: Vector2 = Vector2(
			_height(at - Vector2(4.0, 0.0)) - _height(at + Vector2(4.0, 0.0)),
			_height(at - Vector2(0.0, 4.0)) - _height(at + Vector2(0.0, 4.0))
		)
		heading = (heading * 0.75 + fall.normalized() * 0.25).normalized()
		# Un arroyo no baja a escuadra: serpentea un poco.
		var bend: float = 0.16 * sin(float(result.size()) * 0.7)
		result.append(at + heading.rotated(bend) * DOWNHILL_STEP)
	return result


func _build_streams() -> void:
	for course: PackedVector2Array in [PackedVector2Array(UPPER), lower_course()]:
		var points: PackedVector3Array = PackedVector3Array()
		for at: Vector2 in course:
			points.append(Vector3(at.x, 0.0, at.y))
		var bed: MeshInstance3D = _piece("StreamBed", _ribbon(points, BED_WIDTH, 0.12, 0.0))
		bed.material_override = SurfaceMaterials.trail_material(BED_WIDTH)
		_piece("Stream", _ribbon(points, STREAM_WIDTH, 0.2, 0.1)).material_override = _water(
			STREAM_WIDTH
		)


func _build_fall() -> void:
	var points: PackedVector3Array = PackedVector3Array()
	for step: Vector2 in FALL:
		points.append(Vector3(FALL_X, pool_level() + step.y, step.x))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run: float = 0.0
	for index: int in points.size():
		if index > 0:
			run += points[index].distance_to(points[index - 1])
		var wide: float = lerpf(STREAM_WIDTH, FALL_WIDTH, minf(float(index) / 4.0, 1.0)) * 0.5
		for side: float in [-1.0, 1.0]:
			tool.set_color(Color(0.45 if index < 2 else 1.0, 0.0, 0.0))
			tool.set_uv(Vector2(side * 0.5 + 0.5, run))
			tool.add_vertex(points[index] + Vector3(side * wide, 0.0, 0.0))
	for index: int in range(points.size() - 1):
		var at: int = index * 2
		for corner: int in [at, at + 1, at + 2, at + 1, at + 3, at + 2]:
			tool.add_index(corner)
	tool.generate_normals()
	var fall: MeshInstance3D = _piece("Fall", tool.commit())
	fall.set_meta(&"blockout_kind", "Salto")
	fall.material_override = _water(FALL_WIDTH)


func _build_pool() -> void:
	var level: float = pool_level()
	var flat: Callable = func(_x: float, _z: float) -> float: return level
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, BlockoutKit.disk_arrays(POOL_RADIUS, 0.0, flat, 40, 2, POOL)
	)
	_piece("Pool", mesh).material_override = SurfaceMaterials.water_material()


## Rocío al pie del salto, y su sonido.
func _build_mist() -> void:
	var at: Vector3 = Vector3(FALL_X, pool_level() + 0.3, FALL[FALL.size() - 1].x - 0.3)
	var mist: HearthSmoke = HearthSmoke.new()
	mist.name = "Mist"
	mist.position = at
	mist.lifetime = 2.6
	mist.preprocess = 2.6
	var motion: ParticleProcessMaterial = mist.process_material as ParticleProcessMaterial
	motion.direction = Vector3(0.0, 1.0, -0.7)
	motion.spread = 40.0
	motion.gravity = Vector3(0.0, -0.35, 0.0)
	add_child(mist)
	var sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	sound.name = "FallSound"
	sound.stream = SOUND
	sound.position = at
	sound.unit_size = 9.0
	sound.max_distance = 75.0
	sound.autoplay = true
	add_child(sound)


func _ribbon(points: PackedVector3Array, width: float, lift: float, foam: float) -> ArrayMesh:
	var arrays: Array = BlockoutKit.ribbon_arrays(points, _ground, width, lift, 0.7)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = PackedColorArray()
	colors.resize(vertices.size())
	for index: int in vertices.size():
		# Más espuma donde más cae.
		var before: Vector3 = vertices[maxi(index - 2, index % 2)]
		var steep: float = clampf((before.y - vertices[index].y) * 0.3, 0.0, 0.3)
		colors[index] = Color(foam + steep if foam > 0.0 else 0.0, 0.0, 0.0)
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _piece(title: String, mesh: Mesh) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = title
	piece.set_meta(&"blockout_kind", "Ribbon")
	piece.mesh = mesh
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.visibility_range_end = VISIBLE_TO
	add_child(piece, true)
	return piece


static func _water(width: float) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	# Encima del lecho, que también es transparente.
	material.render_priority = 1
	material.set_shader_parameter("width", width)
	return material


func _height(at: Vector2) -> float:
	var height: float = _ground.call(at.x, at.y)
	return height - global_position.y
