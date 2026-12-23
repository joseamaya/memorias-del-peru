// Tierra pisada sobre el terreno: caminos y plazas con el borde roto.
//
// Va encima de Terrain3D con transparencia, así que el sendero se deshace en la
// hierba en lugar de acabar en una línea recta. La distancia al borde sale de la
// coordenada U en las cintas (0 y 1 en los lados) o del radio en las plazas.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform sampler2DArray detail_array : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normal_array : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer = 6.0;
uniform float scale = 0.55;
uniform vec4 tint : source_color = vec4(0.44, 0.375, 0.295, 1.0);
// Centro en el mundo (x, z) y radio de la plaza; radio 0 = cinta.
uniform vec3 disk = vec3(0.0);
uniform float ribbon_width = 4.0;
uniform float fade = 1.3;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec4 detail = texture(detail_array, vec3(p * scale, layer));
	float broad = dot(texture(detail_array, vec3(p * 0.06, layer)).rgb, vec3(0.667));
	float medium = dot(texture(detail_array, vec3(p * 0.21 + 0.37, layer)).rgb, vec3(0.667));
	float edge = disk.z > 0.0
		? disk.z - distance(p, disk.xy)
		: min(UV.x, 1.0 - UV.x) * ribbon_width;
	float ragged = edge / fade + (broad - 1.0) * 1.6 + (medium - 1.0) * 1.2;
	ALBEDO = tint.rgb * detail.rgb * 2.0 * mix(1.0, broad, 0.5);
	ROUGHNESS = max(detail.a, 0.85);
	// La tierra seca no refleja: a contraluz el sendero brillaba.
	SPECULAR = 0.0;
	// Inclinación real del suelo. Con la normal vertical, un sendero en ladera
	// recibía más sol bajo que la hierba de al lado y se veía blanco.
	vec3 slope = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
	slope *= sign(slope.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(slope, 0.0)).xyz);
	TANGENT = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	NORMAL_MAP = texture(normal_array, vec3(p * scale, layer)).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ALPHA = smoothstep(0.1, 0.9, ragged) * smoothstep(0.0, 0.35, edge);
}
