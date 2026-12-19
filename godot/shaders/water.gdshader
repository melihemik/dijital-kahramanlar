shader_type spatial;
// Stilize deniz yüzeyi: hafif dalga, hareketli ışık desenleri ve kenar parlaması.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.055, 0.647, 0.914, 1.0);
uniform vec4 deep_color : source_color = vec4(0.016, 0.443, 0.698, 1.0);
uniform vec4 sparkle_color : source_color = vec4(0.86, 0.97, 1.0, 1.0);
uniform float opacity = 0.86;
uniform float pattern_scale = 0.7;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(world_pos.x * 1.25 + TIME * 1.5) + cos(world_pos.z * 1.6 + TIME * 1.15)) * 0.012;
}

void fragment() {
	vec2 uv = world_pos.xz * pattern_scale;
	float n1 = noise(uv * 1.1 + vec2(TIME * 0.22, TIME * 0.15));
	float n2 = noise(uv * 2.4 - vec2(TIME * 0.18, -TIME * 0.27));
	float n = (n1 + n2) * 0.5;
	float band = smoothstep(0.46, 0.5, n) * (1.0 - smoothstep(0.5, 0.54, n));
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, 0.45 + 0.55 * n1);
	col = mix(col, sparkle_color.rgb, band * 0.22 * (1.0 - smoothstep(18.0, 45.0, length(world_pos.xz))));
	ALBEDO = col;
	ROUGHNESS = 0.18;
	METALLIC = 0.15;
	SPECULAR = 0.65;
	vec3 world_normal = normalize(vec3((n1 - 0.5) * 0.3, 1.0, (n2 - 0.5) * 0.3));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_normal, 0.0)).xyz);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = vec3(0.55, 0.85, 1.0) * fresnel * 0.18;
	ALPHA = opacity;
}
