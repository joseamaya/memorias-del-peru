class_name HearthSmoke
extends GPUParticles3D
## Humo fino del fogón que se filtra por la paja. Las casas no tenían chimenea.

const AMOUNT: int = 14
const LIFE: float = 7.0
const COLOR: Color = Color(0.80, 0.80, 0.82, 0.16)


func _init() -> void:
	amount = AMOUNT
	lifetime = LIFE
	preprocess = LIFE
	visibility_range_end = 220.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(Vector3(-6.0, -1.0, -6.0), Vector3(12.0, 14.0, 12.0))
	var motion: ParticleProcessMaterial = ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(1.0, 0.1, 0.3)
	motion.direction = Vector3(0.25, 1.0, -0.15)
	motion.spread = 9.0
	motion.initial_velocity_min = 0.6
	motion.initial_velocity_max = 1.0
	motion.gravity = Vector3(0.10, 0.02, -0.06)
	motion.angle_min = 0.0
	motion.angle_max = 360.0
	var growth: Curve = Curve.new()
	growth.add_point(Vector2(0.0, 0.3))
	growth.add_point(Vector2(1.0, 1.0))
	var growth_texture: CurveTexture = CurveTexture.new()
	growth_texture.curve = growth
	motion.scale_curve = growth_texture
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var fade_texture: GradientTexture1D = GradientTexture1D.new()
	fade_texture.gradient = fade
	motion.color_ramp = fade_texture
	process_material = motion
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(2.6, 2.6)
	quad.material = _material()
	draw_pass_1 = quad


static func _material() -> StandardMaterial3D:
	var soft: Gradient = Gradient.new()
	soft.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = soft
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_color = COLOR
	material.albedo_texture = texture
	return material
