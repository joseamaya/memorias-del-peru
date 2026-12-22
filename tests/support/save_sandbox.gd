class_name SaveSandbox
extends RefCounted
## Raíz de guardado propia de cada prueba.
##
## Todas las comprobaciones compartían `user://test-saves` y la misma ranura
## automática de la campaña: dos ejecutadas a la vez se pisaban la partida. Cada
## una recibe ahora su carpeta, que se vacía al empezar para que una ejecución
## interrumpida no deje estado a la siguiente.

const BASE: String = "user://test-saves"


## Fija la raíz de guardado de la prueba `test_name` y la deja vacía.
## Devuelve la ruta, sin barra final.
static func use(test_name: String) -> String:
	var path: String = path_for(test_name)
	clear(test_name)
	SaveManagerService.set_save_root(path)
	return path


## Ruta de la raíz de la prueba `test_name`. El nombre se reduce a un único
## segmento válido: nunca sale de `BASE`.
static func path_for(test_name: String) -> String:
	var segment: String = test_name.get_file().validate_filename().strip_edges()
	if segment.is_empty() or segment == "." or segment == "..":
		segment = "sin_nombre"
	return BASE.path_join(segment)


## Borra todo lo guardado por la prueba `test_name`.
static func clear(test_name: String) -> void:
	_remove_tree(path_for(test_name))


static func _remove_tree(path: String) -> void:
	if not path.begins_with(BASE + "/"):
		return
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	for child: String in dir.get_directories():
		_remove_tree(path.path_join(child))
	for file: String in dir.get_files():
		dir.remove(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
