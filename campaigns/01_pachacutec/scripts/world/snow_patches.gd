class_name SnowPatches
extends MeshInstance3D
## Manchas de nieve vieja donde da poco el sol: laderas que miran al sur y
## hondonadas. Es una sola malla sin colisión.

const SHADER: Shader = preload("res://shared_assets/materials/nieve.gdshader")
const SIDES: int = 26
const RINGS: int = 6
const LIFT: float = 0.05
const THICK: float = 0.11
const TRIES: int = 420
## Aire entre manchas, además de sus radios: así salen a corros.
const GAP: float = 1.5
const VISIBLE_TO: float = 700.0


## Elige hasta [param count] sitios de [param area]: x, z y radio. [param is_free]
## recibe un punto y un margen.
static func pick(
	area: Rect2, count: int, ground: Callable, is_free: Callable, rng: RandomNumberGenerator
) -> PackedVector3Array:
	var options: Array[Vector4] = []
	for _i: int in TRIES:
		var at: Vector2 = area.position + area.size * Vector2(rng.randf(), rng.randf())
		var radius: float = lerpf(1.8, 13.0, pow(rng.randf(), 2.4))
		if is_free.call(at, radius * 0.8):
			options.append(Vector4(_shade(at, ground), at.x, at.y, radius))
	options.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.x > b.x)
	var result: PackedVector3Array = PackedVector3Array()
	for option: Vector4 in options:
		var at: Vector2 = Vector2(option.y, option.z)
		var apart: bool = true
		for other: Vector3 in result:
			apart = (
				apart
				and at.distance_to(Vector2(other.x, other.y)) > (other.z + option.w) * 1.2 + GAP
			)
		if apart:
			result.append(Vector3(at.x, at.y, option.w))
		if result.size() == count:
			break
	return result


## Más alto cuanto más cae el suelo hacia el sur y más hundido está.
static func _shade(at: Vector2, ground: Callable) -> float:
	var reach: float = 9.0
	var here: float = ground.call(at.x, at.y)
	var north: float = ground.call(at.x, at.y - reach)
	var south: float = ground.call(at.x, at.y + reach)
	var east: float = ground.call(at.x + reach, at.y)
	var west: float = ground.call(at.x - reach, at.y)
	var hollow: float = (north + south + east + west) * 0.25 - here
	return clampf((north - south) / (2.0 * reach), -0.3, 0.3) + hollow * 0.35


## [param base] es la altura de este nodo en el mundo.
func build(
	places: PackedVector3Array, ground: Callable, base: float, rng: RandomNumberGenerator
) -> void:
	var pile: MeshPile = MeshPile.new()
	for place: Vector3 in places:
		pile.add(_patch(place, ground, base, rng))
	mesh = pile.to_mesh()
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter("detail_array", load(SurfaceMaterials.DETAIL_PATH) as TextureLayered)
	look.set_shader_parameter("normal_array", load(SurfaceMaterials.NORMAL_PATH) as TextureLayered)
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = VISIBLE_TO


## Óvalo irregular, alargado de través a la pendiente.
func _patch(place: Vector3, ground: Callable, base: float, rng: RandomNumberGenerator) -> Array:
	var turn: float = rng.randf_range(-0.5, 0.5)
	var wave: float = rng.randf_range(0.0, TAU)
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var order: PackedInt32Array = PackedInt32Array()
	for ring: int in RINGS + 1:
		var share: float = float(ring) / float(RINGS)
		for side: int in SIDES:
			var angle: float = TAU * float(side) / float(SIDES)
			var bulge: float = 1.0 + 0.2 * sin(angle * 2.0 + wave) + 0.12 * sin(angle * 5.0 - wave)
			var away: Vector2 = Vector2(cos(angle) * 1.45, sin(angle) * 0.8) * bulge
			var at: Vector2 = Vector2(place.x, place.y) + away.rotated(turn) * place.z * share
			var height: float = ground.call(at.x, at.y)
			var top: float = height - base + LIFT + THICK * (1.0 - share * share)
			points.append(Vector3(at.x, top, at.y))
			normals.append(Vector3.UP)
			uvs.append(Vector2(1.0 - share, 0.0))
	for ring: int in RINGS:
		for side: int in SIDES:
			var next: int = (side + 1) % SIDES
			var a: int = ring * SIDES + side
			var b: int = ring * SIDES + next
			order.append_array([a, a + SIDES, b, b, a + SIDES, b + SIDES])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	return arrays
