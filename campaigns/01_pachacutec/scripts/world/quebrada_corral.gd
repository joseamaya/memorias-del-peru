class_name QuebradaCorral
extends SlopeArt
## El corral de altura: una cerca de piedra seca con un corral menor al lado, en
## la ladera sobre el refugio. Reconstrucción (R): PCH-021. Está vacío: no hay
## llamas en el juego (PCH-014).
##
## Los muros, el sendero y los suelos los pone el trazado del sector. Aquí van
## los palos de la entrada, un trozo de muro caído y los enseres.

const CENTER: Vector2 = Vector2(20.0, 102.0)
## Hueco de la entrada, que mira ladera abajo, hacia el refugio.
const GATE: Vector2 = Vector2(18.3, 95.4)
## Donde el muro perdió piedras.
const BREACH: Vector2 = Vector2(12.0, 103.4)
const POLE_LENGTH: float = 3.1
const POLE_WIDTH: float = 0.055
const POLE_TINT: Color = Color(0.36, 0.27, 0.19)
## Los palos se quitan para entrar y quedan apoyados en el muro: cada par, pie y punta.
const POLES: Array[Vector3] = [
	Vector3(19.7, 0.05, 94.3),
	Vector3(22.4, 1.28, 95.3),
	Vector3(20.0, 0.05, 94.2),
	Vector3(22.7, 1.22, 95.35),
	Vector3(15.2, 0.07, 94.6),
	Vector3(17.6, 0.07, 93.3),
]


static func build(art: SlopeArt, rocks: RockPile) -> void:
	var corral: QuebradaCorral = QuebradaCorral.new()
	corral.name = "Corral"
	corral._ground = art._ground
	corral._rng.seed = 414
	art.add_child(corral)
	corral._rocks = rocks
	corral._lean_poles()
	corral._drop_stones()
	corral._put("pch_prop_firewood.glb", Vector2(16.2, 96.9), 0.5, 1.0)
	corral._put(ArrabalArt.JAR, Vector2(17.0, 94.3), 0.4, 1.2)
	corral._put("pch_prop_bundle.glb", Vector2(24.6, 98.3), 0.9, 1.3)
	corral._put("pch_prop_bundle.glb", Vector2(25.3, 99.6), 2.2, 1.1)


func _lean_poles() -> void:
	var pile: MeshPile = MeshPile.new()
	var pole: CylinderMesh = CylinderMesh.new()
	pole.top_radius = POLE_WIDTH * 0.8
	pole.bottom_radius = POLE_WIDTH
	pole.height = POLE_LENGTH
	pole.radial_segments = 7
	pole.rings = 1
	for index: int in range(0, POLES.size(), 2):
		var ends: Array[Vector3] = POLES.slice(index, index + 2)
		var from: Vector3 = _on_ground(Vector2(ends[0].x, ends[0].z), ends[0].y)
		var to: Vector3 = _on_ground(Vector2(ends[1].x, ends[1].z), ends[1].y)
		var along: Vector3 = from.direction_to(to)
		var tilt: Basis = Basis(Quaternion(Vector3.UP, along))
		pile.add(MeshPile.arrays_of(pole), Transform3D(tilt, from + along * POLE_LENGTH * 0.5))
	var poles: MeshInstance3D = MeshInstance3D.new()
	poles.name = "Poles"
	poles.mesh = pile.to_mesh()
	poles.material_override = SurfaceMaterials.layer_material(
		SurfaceMaterials.Layer.WOOD, POLE_TINT
	)
	poles.visibility_range_end = PROPS_VISIBLE_TO * 2.0
	add_child(poles)


## Cantos al pie del muro y dos peñas que se aprovecharon como esquina.
func _drop_stones() -> void:
	_spill_chips(BREACH, 1.7, 60)
	for offset: Vector2 in [Vector2(-0.7, 0.4), Vector2(-1.1, -0.9), Vector2(0.9, 0.2)]:
		_lay(RockPile.Rock.SMALL, BREACH + offset, _rng.randf_range(0.35, 0.55), 0.3)
	_lay(RockPile.Rock.BLOCK, Vector2(26.9, 98.0), 1.15, 0.3)
	_lay(RockPile.Rock.BLOCK, Vector2(20.4, 109.0), 1.0, 0.3)
