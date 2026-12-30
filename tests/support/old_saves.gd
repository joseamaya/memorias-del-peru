class_name OldSaves
extends RefCounted
## Partidas auténticas de versiones anteriores del guardado.
##
## `tests/fixtures/saves_v1/` se generó el 2026-12-22 con el código del final del
## bloque 4.1 (commit c6ba87b): una por etapa de la antigua `m01` y otra después
## de ganar Carmenca.
## `tests/fixtures/saves_v2/` se generó el 2026-12-30 con el código anterior a la
## víspera (commit 63aca53), cuando `m04` era la batalla. No se editan a mano.

const V1_DIR: String = "res://tests/fixtures/saves_v1"
const V2_DIR: String = "res://tests/fixtures/saves_v2"
const V1_NAMES: Array[String] = ["etapa_1", "etapa_2", "etapa_3", "victoria"]
const V2_NAMES: Array[String] = ["la_partida", "carmenca_2_fosos", "carmenca_4_fosos", "victoria"]


## Copia una partida antigua a una ranura de la raíz de guardado de la prueba.
static func install(
	name: String, campaign: StringName, slot: StringName, dir: String = V1_DIR
) -> Error:
	var target: String = SaveManagerService.instance().slot_path(campaign, slot)
	var absolute: String = ProjectSettings.globalize_path(target)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var source: String = ProjectSettings.globalize_path("%s/%s.json" % [dir, name])
	return DirAccess.copy_absolute(source, absolute)
