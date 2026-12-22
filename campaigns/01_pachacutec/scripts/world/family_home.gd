class_name FamilyHome
extends Node
## La casa de Yauri: su nota en el diario y su familia dentro (F4 4.2.4).
##
## La madre y la hermana son vecinas como las demás —`data/npcs/`— con una puerta
## por ancla. Sus rutinas se solapan para que siempre haya alguien en casa.

const MEMORY_ID: StringName = &"mem_yauri"
const MEMORY_TITLE: StringName = &"PCH_MEM_YAURI_TITULO"
const MEMORY_BODY: StringName = &"PCH_MEM_YAURI_CUERPO"
const BADGE: StringName = &"N"
const SOURCE: StringName = &"PCH-043"


func setup(world: RegionWorld, population: CityPopulation) -> void:
	var journal: Journal = world.get_journal()
	if journal != null:
		journal.add_memory(MEMORY_ID, MEMORY_TITLE, MEMORY_BODY, BADGE, SOURCE)
	if population == null or world.get_interiors() == null:
		return
	var residents: InteriorResidents = InteriorResidents.new()
	residents.name = "Residents"
	add_child(residents)
	residents.setup(world.get_interiors(), population.get_director())
