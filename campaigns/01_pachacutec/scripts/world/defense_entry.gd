class_name DefenseEntry
extends Resource
## Una entrada del arrabal: el paso que se defiende y el foso que lo cierra.
## Todo en coordenadas del sector. Las cuatro entradas son de Sarmiento; cuáles son
## en este terreno es reconstrucción (PCH-039).

@export var id: StringName = &""
## Cambio de [WorldState] que guarda el foso. No se renombra: hay partidas con él.
@export var work_id: StringName = &""
## Los dos lados del paso: muro, casa o cerco.
@export var side_a: Vector2 = Vector2.ZERO
@export var side_b: Vector2 = Vector2.ZERO
@export var pit: Vector2 = Vector2.ZERO
## Cómo lo llama el mapa la víspera.
@export var goal_key: StringName = &""
## Lo que dice Chanan de ella en el recuento: con foso y sin él.
@export var ready_key: StringName = &""
@export var open_key: StringName = &""


## Foso en coordenadas de mundo, sin altura.
func get_pit_position() -> Vector3:
	return CampaignRegion.SECTORS[&"s1_cusco"] + Vector3(pit.x, 0.0, pit.y)


func get_width() -> float:
	return side_a.distance_to(side_b)


func get_center() -> Vector2:
	return (side_a + side_b) * 0.5
