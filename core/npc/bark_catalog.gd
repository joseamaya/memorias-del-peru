class_name BarkCatalog
extends Resource
## Todas las frases sueltas de una población.

@export var sets: Array[BarkSet] = []


## Primer grupo que sirve para esa actividad y ese estado, o `null`.
func find_set(activity: StringName, conditions: Dictionary[StringName, int]) -> BarkSet:
	for bark_set: BarkSet in sets:
		if bark_set != null and bark_set.matches(activity, conditions):
			return bark_set
	return null
