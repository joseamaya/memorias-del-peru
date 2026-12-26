// Tierra pisada sobre el terreno: caminos y plazas con el borde roto.
//
// Va encima de Terrain3D con transparencia, así que el sendero se deshace en la
// hierba en lugar de acabar en una línea recta. La distancia al borde sale de la
// coordenada U en las cintas (0 y 1 en los lados) o del radio en las plazas.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

#include "res://shared_assets/materials/suelo_pisado_comun.gdshaderinc"
