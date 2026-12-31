class_name SlopeDust
extends HearthSmoke
## Polvo que levanta la gente al bajar una cuesta. Está hecho para verse de lejos:
## pocas partículas, grandes y del color de la tierra.

const DUST_AMOUNT: int = 40
const DUST_LIFE: float = 9.0
const DUST_COLOR: Color = Color(0.74, 0.62, 0.45, 0.30)
const DUST_SIZE: Vector2 = Vector2(20.0, 15.0)
## Mitad del tramo de cuesta que ocupa, a lo ancho y a lo largo.
const DUST_REACH: Vector3 = Vector3(10.0, 1.5, 26.0)


func _init() -> void:
	super()
	amount = DUST_AMOUNT
	lifetime = DUST_LIFE
	preprocess = DUST_LIFE
	visibility_range_end = 0.0
	visibility_aabb = AABB(Vector3(-45.0, -10.0, -55.0), Vector3(90.0, 45.0, 110.0))
	var motion: ParticleProcessMaterial = process_material as ParticleProcessMaterial
	motion.emission_box_extents = DUST_REACH
	motion.direction = Vector3(0.6, 0.5, 0.2)
	motion.spread = 25.0
	motion.initial_velocity_min = 0.5
	motion.initial_velocity_max = 1.4
	var quad: QuadMesh = draw_pass_1 as QuadMesh
	quad.size = DUST_SIZE
	(quad.material as StandardMaterial3D).albedo_color = DUST_COLOR
