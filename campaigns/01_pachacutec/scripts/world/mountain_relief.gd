class_name MountainRelief
extends RefCounted
## Montañas alrededor del suelo donde se juega (PCH-061). Reconstrucción (R).
##
## Las calcula `tools/build_mountain_relief.py` simulando la erosión del agua. Aquí
## solo se lee cuánto cambian la altura del relieve: en rutas, sectores y río el
## cambio es cero exacto.

const HEIGHT_PATH: String = "res://campaigns/01_pachacutec/assets/terrain/montanas_cerca.png"
const COLOR_PATH: String = "res://campaigns/01_pachacutec/assets/terrain/montanas_cerca_color.webp"
const CELLS: int = 1024
const CELL: float = 4.0
const HALF: float = 2048.0
const UNIT: float = 1.0 / 32.0
const ZERO: int = 32768
const BYTES: int = 3

static var _codes: PackedByteArray = PackedByteArray()


## Metros que sube o baja el relieve en ese punto del mundo.
static func change_at(x: float, z: float) -> float:
	if _codes.is_empty():
		_codes = (load(HEIGHT_PATH) as Image).get_data()
	var u: float = clampf((x + HALF) / CELL, 0.0, CELLS - 1.001)
	var v: float = clampf((z + HALF) / CELL, 0.0, CELLS - 1.001)
	var column: int = int(u)
	var row: int = int(v)
	var at: int = (row * CELLS + column) * BYTES
	var below: int = at + CELLS * BYTES
	var share: float = u - column
	var top: float = lerpf(_code(at), _code(at + BYTES), share)
	var bottom: float = lerpf(_code(below), _code(below + BYTES), share)
	return lerpf(top, bottom, v - row) * UNIT


## Tinte del suelo: quebradas verdes, crestas claras y roca gris.
static func color_map() -> Image:
	var image: Image = (load(COLOR_PATH) as Image).duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	return image


static func _code(at: int) -> float:
	return float((_codes[at] << 8) + _codes[at + 1] - ZERO)
