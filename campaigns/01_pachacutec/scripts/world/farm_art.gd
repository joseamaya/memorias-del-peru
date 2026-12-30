class_name FarmArt
extends Node3D
## La chacra del agricultor, junto al vado de la entrada sur del arrabal: cerco
## de piedra con papa y quinua. Es ficción necesaria (N) sobre PCH-053.

const LAYOUT: NeighborhoodLayout = preload(NeighborhoodLayout.FARM_PATH)


## Deja el cerco y los surcos en [param queue].
static func dress(blockout: Node3D, ground: Callable, queue: DressingQueue) -> FarmArt:
	var art: FarmArt = FarmArt.new()
	art.name = "Chacra"
	blockout.add_child(art)
	var walls: NeighborhoodWalls = NeighborhoodWalls.new()
	walls.name = "Walls"
	art.add_child(walls)
	walls.enqueue(LAYOUT, ground, queue)
	var gardens: NeighborhoodGardens = NeighborhoodGardens.new()
	gardens.name = "Gardens"
	art.add_child(gardens)
	gardens.enqueue(LAYOUT, ground, queue)
	return art
