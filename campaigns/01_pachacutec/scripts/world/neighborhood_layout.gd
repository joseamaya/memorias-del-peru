class_name NeighborhoodLayout
extends Resource
## Trazado de un barrio: patios, cocinas, huertos y senderos alrededor de casas
## que ya existen en la maqueta. Todo en coordenadas del sector.
##
## Es un dato que leen tres sitios: el arte, la colisión y el navmesh, que se
## hornea antes de cargar el sector.

const PATHS: Array[String] = [
	"res://campaigns/01_pachacutec/data/barrios/s1_ayllu_sudeste.tres",
	"res://campaigns/01_pachacutec/data/barrios/s1_ayllu_sudoeste.tres",
	"res://campaigns/01_pachacutec/data/barrios/s1_ayllu_nordeste.tres",
	"res://campaigns/01_pachacutec/data/barrios/s1_ayllu_este.tres",
	"res://campaigns/01_pachacutec/data/barrios/s1_ladera_este.tres",
	"res://campaigns/01_pachacutec/data/barrios/s1_taller.tres",
]
## Trazado del caserío, que no es un barrio de la ciudad.
const HAMLET_PATH: String = "res://campaigns/01_pachacutec/data/barrios/s7_caserio.tres"
## La chacra de la entrada sur del arrabal, junto al vado: cerco y surcos, sin casas.
const FARM_PATH: String = "res://campaigns/01_pachacutec/data/barrios/s1_chacra.tres"
## Grosor y altura de la pirca de patio.
const WALL_SIZE: Vector2 = Vector2(0.55, 1.15)
## Casa propia del trazado: la de la llacta. No se toma de allí porque su maqueta ya
## carga un trazado, y las dos clases no se podrían leer la una a la otra.
const HOME_SIZE: Vector3 = Vector3(6.0, 2.6, 4.5)
const HUT_SIZE: Vector3 = Vector3(3.4, 1.8, 2.8)
const TRUNK: float = 0.35
## Lo que se aparta al jugador de un muro si la partida lo dejó dentro.
const STEP_OUT_MARGIN: float = 0.6
const STEP_OUT_TRIES: int = 6

@export var id: StringName = &""
@export var sector: StringName = &""
## Donde crecen el ichu y las piedras sueltas.
@export var area: Rect2 = Rect2()
## Casas de la maqueta que se visten.
@export var houses: PackedVector2Array = PackedVector2Array()
## Pircas: cada línea es un muro continuo; las entradas son los huecos entre líneas.
@export var walls: Array[PackedVector2Array] = []
## Casas que no están en la maqueta: x, z y giro en grados. Con 0 la puerta mira a +Z.
@export var homes: PackedVector3Array = PackedVector3Array()
## Cocinas: x, z y giro en grados. Con 0 la puerta mira a +Z.
@export var huts: PackedVector3Array = PackedVector3Array()
@export var gardens: Array[Rect2] = []
## Surcos a lo largo de Z y no de X: los que siguen la curva de nivel en las
## laderas que caen hacia el este.
@export var furrows_along_z: bool = false
@export var trails: Array[PackedVector2Array] = []
@export var trail_width: float = 1.9
## Suelos pisados: x, z y radio.
@export var yards: PackedVector3Array = PackedVector3Array()
## Gajos y anillos de cada suelo pisado. En suelo sin ondas bastan pocos.
@export var yard_detail: Vector2i = Vector2i(32, 5)
## Claros donde no crece nada y cuyo suelo pone otro: x, z y radio.
@export var clearings: PackedVector3Array = PackedVector3Array()
## Paja: metros entre matas y distancia a la que se ve. Entre casas hay poca.
@export var ichu: Vector2 = Vector2(1.6, 38.0)
## Lado de cada mancha de piedras sueltas: más grande, menos llamadas de dibujo.
@export var stone_patch: float = 40.0
@export var trees: PackedVector2Array = PackedVector2Array()
## Índices de [member houses] o, si no hay, de [member homes] con el fogón encendido.
@export var smoke: PackedInt32Array = PackedInt32Array()

## Plantas ya calculadas, por margen: al sembrar la hierba se consultan miles de
## veces y el trazado no cambia durante la partida.
var _outline_cache: Dictionary[Vector2, Array] = {}


static func all() -> Array[NeighborhoodLayout]:
	var result: Array[NeighborhoodLayout] = []
	for path: String in PATHS:
		var layout: NeighborhoodLayout = load(path) as NeighborhoodLayout
		if layout == null:
			push_error("No se pudo cargar el barrio: %s" % path)
			continue
		result.append(layout)
	return result


## Tramos rectos de todas las pircas.
func wall_segments() -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for line: PackedVector2Array in walls:
		for index: int in range(line.size() - 1):
			result.append(PackedVector2Array([line[index], line[index + 1]]))
	return result


## Plantas de muros, casas propias, cocinas, huertos y troncos, ensanchadas por [param margin].
func outlines(margin: float = 0.0, with_gardens: bool = true) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for segment: PackedVector2Array in wall_segments():
		var middle: Vector2 = (segment[0] + segment[1]) * 0.5
		var half: Vector2 = Vector2(segment[0].distance_to(segment[1]), WALL_SIZE.x) * 0.5
		result.append(_box(middle, half, (segment[1] - segment[0]).angle(), margin))
	for home: Vector3 in homes:
		var plan: Vector2 = Vector2(HOME_SIZE.x, HOME_SIZE.z) * 0.5
		result.append(_box(Vector2(home.x, home.y), plan, -deg_to_rad(home.z), margin))
	for hut: Vector3 in huts:
		var size: Vector2 = Vector2(HUT_SIZE.x, HUT_SIZE.z) * 0.5
		result.append(_box(Vector2(hut.x, hut.y), size, -deg_to_rad(hut.z), margin))
	for tree: Vector2 in trees:
		result.append(_box(tree, Vector2.ONE * TRUNK, 0.0, margin))
	if with_gardens:
		for garden: Rect2 in gardens:
			result.append(_box(garden.get_center(), garden.size * 0.5, 0.0, 0.0))
	return result


## Las mismas plantas en el mundo, para recortarlas del navmesh.
func footprints(origin: Vector3, margin: float = 0.0) -> Array[PackedVector3Array]:
	var result: Array[PackedVector3Array] = []
	for outline: PackedVector2Array in outlines(margin):
		var footprint: PackedVector3Array = PackedVector3Array()
		for corner: Vector2 in outline:
			footprint.append(origin + Vector3(corner.x, 0.0, corner.y))
		result.append(footprint)
	return result


## Verdadero si en [param point] hay un muro, una cocina, un huerto o un tronco.
func is_built_on(point: Vector2, margin: float = 0.0, with_gardens: bool = true) -> bool:
	var key: Vector2 = Vector2(margin, 1.0 if with_gardens else 0.0)
	if not _outline_cache.has(key):
		_outline_cache[key] = outlines(margin, with_gardens)
	for outline: PackedVector2Array in _outline_cache[key]:
		if _is_inside(point, outline):
			return true
	return false


## Dentro de una planta convexa: el punto queda al mismo lado de todos sus bordes.
## [method Geometry2D.is_point_in_polygon] daba por dentro puntos a 170 m.
static func _is_inside(point: Vector2, outline: PackedVector2Array) -> bool:
	var side: float = 0.0
	for index: int in outline.size():
		var edge: Vector2 = outline[(index + 1) % outline.size()] - outline[index]
		var turn: float = signf(edge.cross(point - outline[index]))
		if turn != 0.0 and side != 0.0 and turn != side:
			return false
		side = turn if turn != 0.0 else side
	return true


## Saca [param point] (mundo) de un muro, una casa del caserío o una cocina.
## Fuera de ellos lo devuelve igual.
static func step_out(point: Vector3, region: CampaignRegion) -> Vector3:
	var layouts: Array[NeighborhoodLayout] = all()
	for path: String in [HAMLET_PATH, FARM_PATH]:
		layouts.append(load(path) as NeighborhoodLayout)
	for layout: NeighborhoodLayout in layouts:
		var center: Vector3 = CampaignRegion.SECTORS[layout.sector]
		var origin: Vector2 = Vector2(center.x, center.z)
		var local: Vector2 = Vector2(point.x, point.z) - origin
		var free: Vector2 = layout.nearest_free(local)
		if free != local:
			var spot: Vector2 = free + origin
			return Vector3(spot.x, region.height_at(spot.x, spot.y) + 0.1, spot.y)
	return CuscoTrade.step_out(point, region)


## El punto libre más cercano, en coordenadas del sector.
func nearest_free(point: Vector2) -> Vector2:
	if not is_built_on(point, 0.3, false):
		return point
	var best: Vector2 = point
	var shortest: float = INF
	for ring: int in range(1, STEP_OUT_TRIES + 1):
		for turn: int in 16:
			var reach: Vector2 = Vector2.from_angle(TAU * float(turn) / 16.0)
			var spot: Vector2 = point + reach * STEP_OUT_MARGIN * float(ring)
			if is_built_on(spot, STEP_OUT_MARGIN, false):
				continue
			if spot.distance_to(point) < shortest:
				shortest = spot.distance_to(point)
				best = spot
		if best != point:
			return best
	return best


static func _box(center: Vector2, half: Vector2, angle: float, margin: float) -> PackedVector2Array:
	var reach: Vector2 = half + Vector2.ONE * margin
	var result: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in [
		Vector2(-reach.x, -reach.y),
		Vector2(reach.x, -reach.y),
		Vector2(reach.x, reach.y),
		Vector2(-reach.x, reach.y)
	]:
		result.append(center + corner.rotated(angle))
	return result
