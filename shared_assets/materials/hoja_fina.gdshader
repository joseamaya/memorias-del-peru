// Matas de hoja fina (ichu): el material de superficie, visto por las dos caras.
//
// Los modelos traen cada hoja dos veces, una por lado. `ThinLeaf` deja una sola y
// aquí se pinta por ambos: la mitad de triángulos en miles de matas.
shader_type spatial;
render_mode cull_disabled;

#define THIN_LEAF
#include "res://shared_assets/materials/superficie_comun.gdshaderinc"
