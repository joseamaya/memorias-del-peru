class_name JsonValue
extends RefCounted
## Lectura tolerante de números que vienen de JSON, donde un entero puede llegar
## como `float` o como texto. Un valor ilegible da 0.


static func to_int(value: Variant) -> int:
	var text: String = str(value)
	if text.is_valid_int():
		return text.to_int()
	if text.is_valid_float():
		return int(text.to_float())
	return 0


static func to_float(value: Variant) -> float:
	var text: String = str(value)
	if text.is_valid_float():
		return text.to_float()
	return 0.0
