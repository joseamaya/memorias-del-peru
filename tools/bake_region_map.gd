extends SceneTree
## Calcula el suelo del mapa del jugador a partir del relieve de la región.
##
##   godot --headless --path . -s res://tools/bake_region_map.gd
##
## Guarda la pendiente en grises (blanco, 90 grados), alisada: el shader del mapa
## decide con ella qué es llano y qué ladera. Se repite si cambia el terreno.

const REGION: String = "res://campaigns/01_pachacutec/scenes/world/region_world.tscn"
const METERS: float = 2.0
## La pendiente se mira a esta distancia, en puntos: así no salen los escalones
## del relieve lejano.
const REACH: int = 5
## Alisado: sin él, el límite entre llano y ladera sale deshilachado.
const BLUR: int = 6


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
	for row: int in size.y + 1:
		for column: int in size.x + 1:
			var at: Vector2 = RegionMap.BOUNDS.position + Vector2(column, row) * METERS
			heights[row * (size.x + 1) + column] = region.height_at(at.x, at.y)
	var slopes: PackedFloat32Array = PackedFloat32Array()
	slopes.resize(size.x * size.y)
	for row: int in size.y:
		for column: int in size.x:
			var east: float = _at(heights, size, column + REACH, row)
			east -= _at(heights, size, column - REACH, row)
			var south: float = _at(heights, size, column, row + REACH)
			south -= _at(heights, size, column, row - REACH)
			var rise: float = Vector2(east, south).length() / (METERS * REACH * 2.0)
			slopes[row * size.x + column] = atan(rise) / (PI * 0.5)
	for _pass: int in 2:
		slopes = _blur(slopes, size, Vector2i(1, 0))
		slopes = _blur(slopes, size, Vector2i(0, 1))
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_L8)
	for row: int in size.y:
		for column: int in size.x:
			image.set_pixel(column, row, Color.WHITE * slopes[row * size.x + column])
	var error: Error = image.save_png(RegionMap.PAPER_PATH)
	print("MAPA %s %s" % [size, error_string(error)])
	quit(0 if error == OK else 1)


func _blur(from: PackedFloat32Array, size: Vector2i, along: Vector2i) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	result.resize(from.size())
	for row: int in size.y:
		for column: int in size.x:
			var total: float = 0.0
			for step: int in range(-BLUR, BLUR + 1):
				var x: int = clampi(column + along.x * step, 0, size.x - 1)
				var y: int = clampi(row + along.y * step, 0, size.y - 1)
				total += from[y * size.x + x]
			result[row * size.x + column] = total / float(BLUR * 2 + 1)
	return result


func _at(heights: PackedFloat32Array, size: Vector2i, column: int, row: int) -> float:
	return heights[clampi(row, 0, size.y) * (size.x + 1) + clampi(column, 0, size.x)]
