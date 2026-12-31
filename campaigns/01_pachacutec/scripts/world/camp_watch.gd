class_name CampWatch
extends Node
## El campamento chanca visto desde la ciudad (F4 4.2.7).
##
## Con la noticia aparecen las tiendas y, de noche, sus fuegos. Desde el arrabal
## la loma tapa el campamento: lo que se ve es el humo encendido por encima. El
## nodo también avisa a la misión cuando el jugador ha estado en el mirador.
##
## PCH-039, clasificación H (campamento junto a Carmenca) / R (fuegos y humo).

const SECTOR: StringName = &"s2_afueras"
const LOOKOUT_POI: StringName = &"poi_31"
const LOOKOUT_FLAG: StringName = &"m02_mirador"
const VICTORY_FLAG: StringName = &"m01_victoria"
const SEEN_FLAG: StringName = &"m02_fuegos"
const SEEN_KEY: StringName = &"PCH_M02_FUEGOS_AVISO"
const SEEN_SECONDS: float = 6.0
## Por debajo de esta luz diurna se encienden.
const DARK_ENOUGH: float = 0.12
## El aviso solo salta en el arrabal, al aire libre.
const ARRABAL_RADIUS: float = 60.0
## Puestos entre las tiendas, respecto al centro del campamento.
const FIRES: Array[Vector2] = [
	Vector2(-9.0, -4.0), Vector2(0.5, 4.2), Vector2(9.5, -4.0), Vector2(18.0, 5.0)
]
const FLAME_SIZE: Vector2 = Vector2(1.3, 2.4)
const PLUME_SIZE: Vector2 = Vector2(20.0, 44.0)
## Altura del centro de cada brillo: el del humo asoma por encima de la loma.
const FLAME_HEIGHT: float = 0.6
const PLUME_HEIGHT: float = 9.0
const FLAME_COLOR: Color = Color(1.0, 0.55, 0.18)
const PLUME_COLOR: Color = Color(0.80, 0.30, 0.12, 0.30)
## El humo encendido está hecho para verse de lejos, desde el arrabal. De cerca,
## las cuatro tarjetas se suman en una mancha roja: se atenúa hasta esta distancia.
const PLUME_FULL_DISTANCE: float = 130.0
## Caída del brillo del centro al borde: suave, sin contorno visible.
const GLOW_CURVE: Dictionary[float, float] = {0.2: 0.75, 0.4: 0.38, 0.6: 0.14, 0.8: 0.03}

var _world: RegionWorld = null
var _fires: Node3D = null
var _last_minute: int = -1


## Debe llamarse después de restaurar la partida y las misiones.
func setup(world: RegionWorld) -> void:
	_world = world
	var state: WorldStateService = WorldStateService.instance()
	if state == null:
		return
	state.phase_changed.connect(_on_phase_changed)
	state.flag_changed.connect(_on_flag_changed)
	world.get_streamer().sector_loaded.connect(_on_sector_loaded)
	world.get_discovery().poi_discovered.connect(_on_poi_discovered)
	# Una partida de antes de M02 pudo descubrir el mirador durante la mañana.
	if state.is_discovered(LOOKOUT_POI):
		state.set_flag(LOOKOUT_FLAG, 1)
	var signs: CarmencaSigns = CarmencaSigns.new()
	signs.name = "Signs"
	add_child(signs)
	signs.setup(world)
	_refresh()


## El jugador está en el arrabal, al aire libre y sin conversar.
static func is_in_arrabal(world: RegionWorld) -> bool:
	var city: Node3D = world.get_streamer().get_loaded_node(&"s1_cusco")
	if city == null or world.get_dialogue().is_active() or world.get_interiors().is_inside():
		return false
	var offset: Vector3 = world.get_player().global_position - city.global_position
	var flat: Vector2 = Vector2(offset.x, offset.z)
	return flat.distance_to(CuscoBlockout.ARRABAL_CENTER) <= ARRABAL_RADIUS


func is_burning() -> bool:
	return is_instance_valid(_fires) and _fires.visible


func _process(_delta: float) -> void:
	var clock: WorldClockService = WorldClockService.instance()
	if clock == null or clock.get_minute_of_day() == _last_minute:
		return
	_last_minute = clock.get_minute_of_day()
	_refresh_fires()
	_notice_first_night()


func _on_phase_changed(_phase: StringName) -> void:
	_refresh()


func _on_flag_changed(key: StringName, _value: int) -> void:
	if key == VICTORY_FLAG:
		_refresh_fires()


func _on_sector_loaded(id: StringName, _node: Node3D) -> void:
	if id == SECTOR:
		_refresh()


func _on_poi_discovered(id: StringName) -> void:
	if id == LOOKOUT_POI:
		WorldStateService.instance().set_flag(LOOKOUT_FLAG, 1)


func _refresh() -> void:
	var overlook: CarmencaOverlook = _get_overlook()
	if overlook == null:
		return
	overlook.set_camp_present(_phase_index() >= WorldPhases.index_of(WorldPhases.NOTICIA))
	if not is_instance_valid(_fires):
		_fires = _build_fires(overlook)
	_refresh_fires()


func _refresh_fires() -> void:
	if not is_instance_valid(_fires):
		return
	var phase: StringName = WorldPhases.ORDER[_phase_index()]
	var camped: bool = phase == WorldPhases.NOTICIA or phase == WorldPhases.GUERRA
	camped = camped and not WorldStateService.instance().has_flag(VICTORY_FLAG)
	var minute: int = WorldClockService.instance().get_minute_of_day()
	_fires.visible = camped and DayNightCycle.daylight_at(minute) < DARK_ENOUGH


## La primera noche de la noticia, quien esté en el arrabal lo ve.
func _notice_first_night() -> void:
	var state: WorldStateService = WorldStateService.instance()
	if not is_burning() or state.has_flag(SEEN_FLAG):
		return
	if state.get_phase() != WorldPhases.NOTICIA or not is_in_arrabal(_world):
		return
	state.set_flag(SEEN_FLAG, 1)
	_world.get_player_hud().show_subtitle(tr(String(SEEN_KEY)), SEEN_SECONDS)


## Llamas y humo: dos mallas repetidas, dos llamadas de dibujo.
func _build_fires(overlook: CarmencaOverlook) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "CampFires"
	overlook.add_child(root)
	root.global_position = Vector3.ZERO
	root.add_child(_cards("Flames", overlook, FLAME_SIZE, FLAME_HEIGHT, FLAME_COLOR))
	var plumes: MultiMeshInstance3D = _cards(
		"Plumes", overlook, PLUME_SIZE, PLUME_HEIGHT, PLUME_COLOR
	)
	var smoke: StandardMaterial3D = plumes.material_override as StandardMaterial3D
	smoke.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	smoke.distance_fade_min_distance = 0.0
	smoke.distance_fade_max_distance = PLUME_FULL_DISTANCE
	root.add_child(plumes)
	return root


func _cards(
	label: String, overlook: CarmencaOverlook, size: Vector2, height: float, color: Color
) -> MultiMeshInstance3D:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	var cards: MultiMesh = MultiMesh.new()
	cards.transform_format = MultiMesh.TRANSFORM_3D
	cards.mesh = quad
	cards.instance_count = FIRES.size()
	for index: int in FIRES.size():
		var at: Vector3 = overlook.camp_center() + Vector3(FIRES[index].x, 0.0, FIRES[index].y)
		at.y = _world.get_region().height_at(at.x, at.z) + height
		cards.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = cards
	node.material_override = _glow(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Brillo redondo que se apaga antes del borde de la tarjeta, siempre de cara.
func _glow(color: Color) -> StandardMaterial3D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	for offset: float in GLOW_CURVE:
		gradient.add_point(offset, Color(1.0, 1.0, 1.0, GLOW_CURVE[offset]))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.02)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.albedo_color = color
	material.albedo_texture = texture
	return material


func _phase_index() -> int:
	return maxi(WorldPhases.index_of(WorldStateService.instance().get_phase()), 0)


func _get_overlook() -> CarmencaOverlook:
	var sector: Node3D = _world.get_streamer().get_loaded_node(SECTOR)
	return (
		sector.get_node_or_null(^"CarmencaOverlook") as CarmencaOverlook if sector != null else null
	)
