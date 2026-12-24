class_name WaterSplash
extends GPUParticles3D
## Gotas y ondas que deja un paso dentro del agua. Un solo emisor, que se reinicia,
## y unas pocas ondas que se turnan.

const AMOUNT: int = 44
const LIFE: float = 0.55
const COLOR: Color = Color(0.86, 0.91, 0.92, 0.6)
const RIPPLES: int = 5
const RIPPLE_LIFE: float = 1.3
const RIPPLE_FROM: float = 0.35
const RIPPLE_TO: float = 2.3
## Lo que la onda queda por encima del agua, para que no se corte con ella.
const RIPPLE_LIFT: float = 0.025

var _ripples: Array[MeshInstance3D] = []
var _next: int = 0


func _init() -> void:
	amount = AMOUNT
	lifetime = LIFE
	one_shot = true
	explosiveness = 0.92
	emitting = false
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(Vector3(-2.0, -1.0, -2.0), Vector3(4.0, 3.0, 4.0))
	var motion: ParticleProcessMaterial = ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	motion.emission_ring_axis = Vector3.UP
	motion.emission_ring_radius = 0.22
	motion.emission_ring_inner_radius = 0.08
	motion.emission_ring_height = 0.02
	motion.direction = Vector3.UP
	motion.spread = 42.0
	motion.initial_velocity_min = 1.0
	motion.initial_velocity_max = 3.1
	motion.gravity = Vector3(0.0, -9.8, 0.0)
	motion.scale_min = 0.4
	motion.scale_max = 1.3
	process_material = motion
	var drop: SphereMesh = SphereMesh.new()
	drop.radius = 0.006
	drop.height = 0.026
	drop.radial_segments = 6
	drop.rings = 3
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = COLOR
	material.roughness = 0.1
	drop.material = material
	draw_pass_1 = drop
	_build_ripples()


## Salpica en [param at]. [param up] es la inclinación del agua, para la onda.
func burst(at: Vector3, up: Vector3) -> void:
	global_position = at
	restart()
	var ripple: MeshInstance3D = _ripples[_next]
	_next = (_next + 1) % RIPPLES
	ripple.basis = Basis(Quaternion(Vector3.UP, up)).scaled_local(Vector3.ONE * RIPPLE_FROM)
	ripple.position = at + up * RIPPLE_LIFT
	ripple.transparency = 0.0
	ripple.show()
	var wide: Basis = Basis(Quaternion(Vector3.UP, up)).scaled_local(Vector3.ONE * RIPPLE_TO)
	var fade: Tween = ripple.create_tween().set_parallel()
	fade.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	fade.tween_property(ripple, "basis", wide, RIPPLE_LIFE)
	fade.tween_property(ripple, "transparency", 1.0, RIPPLE_LIFE)
	fade.chain().tween_callback(ripple.hide)


func _build_ripples() -> void:
	var ring: Gradient = Gradient.new()
	ring.offsets = PackedFloat32Array([0.0, 0.70, 0.77, 0.84, 0.92, 1.0])
	ring.colors = PackedColorArray(
		[
			Color(1, 1, 1, 0),
			Color(1, 1, 1, 0.05),
			Color(1, 1, 1, 0.4),
			Color(1, 1, 1, 0.08),
			Color(1, 1, 1, 0.5),
			Color(1, 1, 1, 0),
		]
	)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = ring
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.66, 0.74, 0.74, 0.34)
	material.albedo_texture = texture
	material.roughness = 0.25
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.material = material
	for _index: int in RIPPLES:
		var ripple: MeshInstance3D = MeshInstance3D.new()
		ripple.mesh = plane
		ripple.top_level = true
		ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ripple.hide()
		add_child(ripple)
		_ripples.append(ripple)
