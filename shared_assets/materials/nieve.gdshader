// Manchas de nieve vieja sobre el terreno, con el borde deshecho en la hierba.
//
// U va de 0 en el borde a 1 en el centro. Se funde antes por donde el detalle es
// oscuro, así que asoman corros de suelo.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform sampler2DArray detail_array : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normal_array : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer = 1.0;
uniform vec3 snow : source_color = vec3(0.80, 0.83, 0.86);
uniform vec3 slush : source_color = vec3(0.53, 0.52, 0.49);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float broad = dot(texture(detail_array, vec3(p * 0.05, 6.0)).rgb, vec3(0.667));
	float medium = dot(texture(detail_array, vec3(p * 0.23 + 0.37, 6.0)).rgb, vec3(0.667));
	float fine = dot(texture(detail_array, vec3(p * 0.9, layer)).rgb, vec3(0.667));
	float small = dot(texture(detail_array, vec3(p * 0.09 + 0.71, layer)).rgb, vec3(0.667));
	float depth = UV.x * 3.4 - 0.4 + (broad - 1.0) * 1.7 + (small - 1.0) * 1.5 + (medium - 1.0) * 0.35;
	ALBEDO = mix(slush, snow, smoothstep(0.15, 1.1, depth)) * mix(1.0, fine, 0.16);
	ROUGHNESS = 0.75;
	SPECULAR = 0.2;
	vec3 slope = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
	slope *= sign(slope.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(slope, 0.0)).xyz);
	TANGENT = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	NORMAL_MAP = texture(normal_array, vec3(p * 0.35, layer)).rgb;
	NORMAL_MAP_DEPTH = 0.55;
	ALPHA = smoothstep(0.0, 0.5, depth) * smoothstep(0.0, 0.12, UV.x);
}
