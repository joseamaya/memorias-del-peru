extends RefCounted
## Las montañas cambian el horizonte, no el juego: en rutas, sectores, río y ciudad
## el relieve es el de siempre, y la sierra lejana empalma con el terreno.

const STEP: float = 10.0
## A cada lado del camino por donde se puede andar sin notar el cambio.
const ROUTE_SIDE: float = 40.0
const CITY: Vector2 = Vector2(1200.0, 400.0)
const CITY_RADIUS: float = 340.0
## Hasta dónde puede quedar el borde de la sierra por encima o debajo del terreno.
const MAX_SEAM: float = 30.0
## Sectores trazados cuando las montañas ya estaban: se asentaron sobre el relieve
## nuevo, que es el suyo. Su suelo lo vigila `test_house_ground`.
const BUILT_LATER: Array[StringName] = [&"s7_caserio"]


func test_play_ground_does_not_move() -> bool:
	var moved: int = 0
	var seen: int = 0
	for spot: Vector2 in _play_spots():
		seen += 1
		if MountainRelief.change_at(spot.x, spot.y) != 0.0:
			moved += 1
	print("MONTAÑAS puntos de juego=%d movidos=%d" % [seen, moved])
	return seen > 4000 and moved == 0


func test_mountains_have_ridges_and_ravines() -> bool:
	# Una ladera lisa sube siempre; una sierra sube y baja al cruzarla.
	var region: CampaignRegion = CampaignRegion.new()
	var turns: int = 0
	for z: float in [-1200.0, 1400.0]:
		var rising: bool = false
		var last: float = region.height_at(-1800.0, z)
		var pivot: float = last
		for index: int in 360:
			var height: float = region.height_at(-1800.0 + index * STEP, z)
			if (height > last) != rising and absf(last - pivot) > 25.0:
				turns += 1
				pivot = last
			rising = height > last
			last = height
	region.free()
	print("MONTAÑAS crestas y quebradas=%d" % turns)
	return turns >= 12


func test_far_range_meets_the_terrain() -> bool:
	var region: CampaignRegion = CampaignRegion.new()
	var backdrop: MountainBackdrop = MountainBackdrop.new()
	backdrop.load_heights()
	var worst: float = 0.0
	for index: int in 400:
		var along: float = -1990.0 + index * STEP
		for spot: Vector2 in [
			Vector2(along, 2040.0),
			Vector2(along, -2040.0),
			Vector2(2040.0, along),
			Vector2(-2040.0, along)
		]:
			var gap: float = region.height_at(spot.x, spot.y) - backdrop.height_at(spot.x, spot.y)
			worst = maxf(worst, absf(gap))
	region.free()
	backdrop.free()
	print("MONTAÑAS junta peor=%.1f m" % worst)
	return worst < MAX_SEAM


func _play_spots() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for path: String in CampaignRoutes.ROUTE_PATHS:
		var points: PackedVector3Array = (load(path) as CampaignRoute).points
		for index: int in points.size() - 1:
			var from: Vector2 = Vector2(points[index].x, points[index].z)
			var to: Vector2 = Vector2(points[index + 1].x, points[index + 1].z)
			var side: Vector2 = (to - from).normalized().orthogonal() * ROUTE_SIDE
			for step: int in int(from.distance_to(to) / STEP) + 1:
				var spot: Vector2 = from.move_toward(to, step * STEP)
				spots.append_array([spot, spot + side, spot - side])
	for id: StringName in CampaignRoutes.SECTOR_BOUNDS:
		if id in BUILT_LATER:
			continue
		var center: Vector3 = CampaignRegion.SECTORS[id]
		var half: Vector2 = CampaignRoutes.SECTOR_BOUNDS[id]
		for row: int in int(half.y * 2.0 / STEP) + 1:
			for column: int in int(half.x * 2.0 / STEP) + 1:
				spots.append(
					Vector2(center.x, center.z) - half + Vector2(column * STEP, row * STEP)
				)
	for turn: int in 72:
		spots.append(CITY + Vector2.from_angle(TAU * turn / 72.0) * CITY_RADIUS)
	var x: float = CampaignRegion.RIVER_FROM_X
	while x <= CampaignRegion.RIVER_TO_X:
		spots.append(Vector2(x, CampaignRegion.river_axis_z(x)))
		x += STEP
	return spots
