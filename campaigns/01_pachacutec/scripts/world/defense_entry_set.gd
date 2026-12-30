class_name DefenseEntrySet
extends Resource
## Entradas que se defienden en un sector.

@export var entries: Array[DefenseEntry] = []


func find(id: StringName) -> DefenseEntry:
	for entry: DefenseEntry in entries:
		if entry.id == id:
			return entry
	return null
