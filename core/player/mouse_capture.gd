class_name MouseCapture
extends RefCounted
## Captura del puntero del jugador: foco, pausa y controles bloqueados.
##
## La captura se pide al arrancar, al recuperar el foco, con un clic y al
## liberar los controles. El reintento al liberar es imprescindible: si la
## pausa o el foco la rechazaron mientras había un diálogo o el diario, el
## jugador volvía al mundo con el puntero visible y sin poder mirar.
##
## La aplicación del modo se puede interceptar en las pruebas; en headless
## `Input.mouse_mode` siempre se lee visible.

var apply_mode: Callable = Callable()

var _node: Node = null
var _locked: Callable = Callable()
var _choosing: bool = false


## Ata el capturador al jugador. `locked` devuelve si los controles están
## bloqueados. Se llama una sola vez, al entrar en el árbol.
func setup(node: Node, locked: Callable, apply_func: Callable) -> void:
	_node = node
	_locked = locked
	apply_mode = apply_func


## Muestra el puntero al pausar; al reanudar reintenta la captura.
func on_pause_changed(paused: bool) -> void:
	if paused:
		apply(MousePolicy.mode_for_pause(true))
		return
	request()


## El diálogo ofrece opciones: el puntero se muestra para poder pulsarlas y se
## vuelve a capturar en cuanto dejan de verse, aunque el diálogo siga abierto y
## los controles bloqueados.
func set_choosing(choosing: bool) -> void:
	if choosing == _choosing:
		return
	_choosing = choosing
	if choosing:
		show_pointer()
	else:
		_capture(false)


## Indica si el puntero está suelto para elegir una opción de diálogo.
func is_choosing() -> bool:
	return _choosing


## Pide la captura si la política lo permite. Devuelve si se aplicó.
func request() -> bool:
	return _capture(_is_locked())


func _capture(locked: bool) -> bool:
	if _node == null or not is_instance_valid(_node) or not _node.is_inside_tree():
		return false
	if _choosing or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return false
	var allowed: bool = MousePolicy.should_capture(
		MousePolicy.is_paused(), DisplayServer.window_is_focused(), locked
	)
	if not allowed:
		return false
	apply(Input.MOUSE_MODE_CAPTURED)
	return true


## Puntero visible para la pausa o una UI modal.
func show_pointer() -> void:
	apply(Input.MOUSE_MODE_VISIBLE)


## Aplica el modo; las pruebas inyectan aquí su interceptación.
func apply(mode: Input.MouseMode) -> void:
	if apply_mode.is_valid():
		apply_mode.call(mode)
	else:
		Input.mouse_mode = mode


func _is_locked() -> bool:
	return _locked.call() if _locked.is_valid() else false
