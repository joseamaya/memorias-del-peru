class_name ManualSaveHost
extends Node
## Quien sabe guardar la partida a petición del jugador.
##
## El menú de pausa es de Core y no conoce campañas: busca en el árbol el nodo
## de este grupo y le pregunta si se puede guardar ahora. La sesión de cada
## campaña hereda de esta clase y decide qué se guarda.

const GROUP: StringName = &"manual_save_host"


## Nodo que guarda en el árbol dado, o `null` si la escena no guarda.
static func find(tree: SceneTree) -> ManualSaveHost:
	if tree == null:
		return null
	return tree.get_first_node_in_group(GROUP) as ManualSaveHost


## Campaña a la que pertenecen las ranuras.
func get_save_campaign() -> StringName:
	return &""


## Clave del texto que explica por qué no se puede guardar ahora, o `&""` si
## se puede.
func get_save_block_reason() -> StringName:
	return &""


## Guarda en una ranura manual. Devuelve si se escribió.
func save_manual(_slot: StringName) -> bool:
	return false
