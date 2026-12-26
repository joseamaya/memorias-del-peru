class_name MeasureWindow
extends RefCounted
## Ventana de las medidas de rendimiento.
##
## En un monitor de 1600×900 el sistema recorta la ventana aunque se pida
## `--resolution 1920x1080`, y se medían menos píxeles. Aquí el juego se pinta a
## 1080p por dentro y después se ajusta a la ventana.

const SIZE: Vector2i = Vector2i(1920, 1080)


static func use_1080p(window: Window) -> void:
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_size = SIZE
