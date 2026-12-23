// Agua de río y de acequia: oscura, con ondas que corren y reflejo del cielo.
// No simula corriente; dos lecturas de normales se cruzan a distinta velocidad.
shader_type spatial;
render_mode cull_back;

uniform sampler2DArray normal_array : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer = 1.0;
uniform vec4 deep : source_color = vec4(0.13, 0.17, 0.15, 1.0);
uniform vec4 shallow : source_color = vec4(0.30, 0.34, 0.29, 1.0);
uniform vec2 flow = vec2(0.35, 0.05);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = world_pos.xz * 0.16;
	vec3 a = texture(normal_array, vec3(p - flow * TIME * 0.35, layer)).rgb;
	vec3 b = texture(normal_array, vec3(p.yx * 1.7 - flow.yx * TIME * 0.5, layer)).rgb;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(shallow.rgb, deep.rgb, facing);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	NORMAL_MAP = mix(a, b, 0.5);
	NORMAL_MAP_DEPTH = 0.9;
}
