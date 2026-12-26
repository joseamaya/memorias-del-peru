class_name CaserioArt
extends SlopeArt
## Aspecto del caserío del camino: las casas, cocinas, pircas y huertos del trazado,
## y a su alrededor la era con su grano, los enseres y las peñas de la ladera.
## Reconstrucción (R): PCH-007, PCH-013, PCH-019 y PCH-021.

const LAYOUT: NeighborhoodLayout = preload(
	"res://campaigns/01_pachacutec/data/barrios/s7_caserio.tres"
)
## Era: suelo apisonado con un cerco de piedras bajas.
const FLOOR: Vector2 = Vector2(9.0, 4.0)
const FLOOR_RADIUS: float = 4.0
## Lado por el que se entra a la era desde el patio, en radianes.
const FLOOR_MOUTH: float = PI
const FLOOR_MOUTH_HALF: float = 0.45
const KERB_TONE: float = 0.72
const KERB_VISIBLE_TO: float = 90.0
## Intentos: los que caen en un camino o una casa se descartan.
const BOULDERS: int = 40
## Enseres: sitio y giro (x, z, radianes) y modelo. La escala es [constant GROWN].
const PROPS: Dictionary[Vector3, String] = {
	Vector3(9.6, 4.6, 0.3): "pch_prop_mat_open",
	Vector3(9.8, 4.7, 0.9): "pch_prop_grain",
	Vector3(11.3, 2.6, 0.0): "pch_prop_sacks",
	Vector3(7.7, 6.2, 1.2): "pch_prop_basket",
	Vector3(8.4, -8.8, 0.6): "pch_prop_batan",
	Vector3(-23.0, 2.6, 2.0): "pch_prop_pot",
	Vector3(8.6, -16.2, 0.4): "pch_prop_chaquitaclla",
	Vector3(-29.0, 26.0, 0.8): "pch_prop_wool",
}
const GROWN: float = 1.3


## Deja en [param queue] el vestido de [param hamlet].
static func dress(hamlet: CaserioBlockout, ground: Callable, queue: DressingQueue) -> void:
	var art: CaserioArt = CaserioArt.new()
	art.name = "CaserioArt"
	art._ground = ground
	art._rng.seed = 707
	hamlet.add_child(art)
	art._rocks.name = "Rocks"
	art._rocks.chunk = LAYOUT.area.size.x
	art._rocks.corner = LAYOUT.area.position
	art.add_child(art._rocks)
	var homes: NeighborhoodArt = NeighborhoodArt.dress(hamlet, LAYOUT, ground, queue)
	art._nature = homes.get_node("Nature") as ArrabalNature
	for task: Callable in [
		art._lay_kerb,
		art._place_props,
		art._scatter_stones,
		art._rocks.build.bind(queue),
	]:
		queue.add(task)


## Cerco de la era: piedras hincadas, con la boca hacia el patio.
func _lay_kerb() -> void:
	var origin: Vector3 = _on_ground(FLOOR, 0.0)
	var stones: Array[Transform3D] = []
	var angle: float = FLOOR_MOUTH + FLOOR_MOUTH_HALF
	while angle < FLOOR_MOUTH + TAU - FLOOR_MOUTH_HALF:
		var wide: float = _rng.randf_range(0.4, 0.75)
		var tall: float = _rng.randf_range(0.42, 0.6)
		var at: Vector2 = FLOOR + Vector2.from_angle(angle) * FLOOR_RADIUS
		var turn: Basis = Basis(Vector3.UP, -angle + PI * 0.5)
		turn *= Basis.from_scale(Vector3(wide, tall, _rng.randf_range(0.34, 0.48)))
		stones.append(Transform3D(turn, _on_ground(at, tall * 0.18) - origin))
		angle += wide * 0.95 / FLOOR_RADIUS
	var kerb: MultiMeshInstance3D = DryStone.loose(stones, origin, _rng, KERB_TONE)
	kerb.name = "Kerb"
	kerb.visibility_range_end = KERB_VISIBLE_TO
	add_child(kerb)


## Bloques sueltos por la ladera. Sin peñas grandes: el rellano es de tierra, y cada
## modelo más son dos o tres llamadas de dibujo.
func _scatter_stones() -> void:
	for index: int in BOULDERS:
		var share: Vector2 = Vector2(_rng.randf(), _rng.randf())
		var at: Vector2 = LAYOUT.area.position + LAYOUT.area.size * share
		var size: float = _rng.randf_range(0.6, 1.3)
		if _nature.is_free(at, BOULDER_CLEARANCE):
			_lay(RockPile.Rock.BLOCK if index % 3 == 0 else RockPile.Rock.SMALL, at, size, 0.35)


## Todos en una malla: sueltos serían ocho llamadas de dibujo.
func _place_props() -> void:
	var pile: MeshPile = MeshPile.new()
	for spot: Vector3 in PROPS:
		var prop: MeshInstance3D = PropModel.open(PROPS[spot])
		var turn: Basis = Basis(Vector3.UP, spot.z).scaled(Vector3.ONE * GROWN)
		var at: Vector3 = _on_ground(Vector2(spot.x, spot.y), -PropModel.SINK)
		pile.add(MeshPile.arrays_of(prop.mesh), Transform3D(turn, at))
		prop.free()
	var props: MeshInstance3D = MeshInstance3D.new()
	props.name = "Props"
	props.set_meta(&"blockout_kind", BlockoutBatch.KIND)
	props.mesh = pile.to_mesh()
	props.material_override = SurfaceMaterials.model_material()
	props.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	props.visibility_range_end = PROPS_VISIBLE_TO * 1.5
	add_child(props)
