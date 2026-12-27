extends SceneTree
## Dibuja el fondo del mapa del jugador a partir del relieve de la región.
##
##   godot --headless --path . -s res://tools/bake_region_map.gd
##
## Se repite si cambia el terreno. Papel, sombra desde el noroeste y curvas de
## nivel: caminos, río y casas los dibuja el juego encima.

const REGION: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const METERS: float = 2.0
const CONTOUR: float = 20.0
const LIGHT: Vector3 = Vector3(-0.5, 0.75, -0.45)
const LOW: Color = Color(0.86, 0.79, 0.61)
const HIGH: Color = Color(0.76, 0.66, 0.50)
const INK: Color = Color(0.43, 0.32, 0.20)
const TOP: float = 320.0
## La pendiente se mira a esta distancia, en puntos: así no salen los escalones
## del relieve lejano.
const REACH: int = 5


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world: RegionWorld = (load(REGION) as PackedScene).instantiate() as RegionWorld
	world.first_person = false
	root.add_child(world)
	await process_frame
	var region: CampaignRegion = world.get_region()
	var size: Vector2i = Vector2i(RegionMap.BOUNDS.size / METERS)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize((size.x + 1) * (size.y + 1))
	var lowest: float = INF
	for row: int in size.y + 1:
		for column: int in size.x + 1:
			var at: Vector2 = RegionMap.BOUNDS.position + Vector2(column, row) * METERS
			var height: float = region.height_at(at.x, at.y)
			heights[row * (size.x + 1) + column] = height
			lowest = minf(lowest, height)
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	var grain: RandomNumberGenerator = RandomNumberGenerator.new()
	grain.seed = 7
	for row: int in size.y:
		for column: int in size.x:
			var index: int = row * (size.x + 1) + column
			var here: float = heights[index]
			var east: float = heights[index + 1]
			var south: float = heights[index + size.x + 1]
			var west_east: float = _at(heights, size, column - REACH, row)
			west_east -= _at(heights, size, column + REACH, row)
			var north_south: float = _at(heights, size, column, row - REACH)
			north_south -= _at(heights, size, column, row + REACH)
			var normal: Vector3 = Vector3(west_east, METERS * REACH * 2.0, north_south)
			var shade: float = clampf(normal.normalized().dot(LIGHT.normalized()), 0.0, 1.0)
			var color: Color = LOW.lerp(HIGH, clampf((here - lowest) / TOP, 0.0, 1.0))
			color *= lerpf(0.72, 1.08, shade) + grain.randf_range(-0.012, 0.012)
			var band: int = floori(here / CONTOUR)
			if band != floori(east / CONTOUR) or band != floori(south / CONTOUR):
				color = color.lerp(INK, 0.28)
			image.set_pixel(column, row, color)
	var error: Error = image.save_webp(RegionMap.PAPER_PATH, true, 0.86)
	print("MAPA %s %s" % [size, error_string(error)])
	quit(0 if error == OK else 1)


func _at(heights: PackedFloat32Array, size: Vector2i, column: int, row: int) -> float:
	return heights[clampi(row, 0, size.y) * (size.x + 1) + clampi(column, 0, size.x)]
