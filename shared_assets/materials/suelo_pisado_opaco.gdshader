// El centro de una plaza, donde la tierra ya tapa toda la hierba.
//
// Con transparencia se pintaban el terreno y la tierra, uno sobre otro. Opaco, el
// terreno de debajo no se pinta: en la llacta ahorra varios milisegundos.
shader_type spatial;
render_mode cull_back;

#define OPAQUE_GROUND
#include "res://shared_assets/materials/suelo_pisado_comun.gdshaderinc"
