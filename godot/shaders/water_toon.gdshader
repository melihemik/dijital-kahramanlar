shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back, depth_draw_always;
// Çizgi film denizi: iki tonlu su, kıvrılan ışık çizgileri ve kıyıda köpük.
// Derinliğe baktığı için saydamlarla çizilir; derinlik yazmazsa batan yazılar suyun üstünden görünür.

uniform vec4 shallow : source_color = vec4(0.36, 0.86, 0.92, 1.0);
uniform vec4 deep : source_color = vec4(0.10, 0.56, 0.90, 1.0);
uniform vec4 foam : source_color = vec4(1.0);
uniform vec4 line : source_color = vec4(0.75, 0.97, 1.0, 1.0);
uniform vec2 center = vec2(0.0);
uniform float shore = 8.0;
uniform float far_edge = 34.0;
uniform float scale = 0.55;
uniform float wave = 0.07;
uniform float foam_width = 0.55;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;

varying vec3 world;

vec2 cell(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float ridge(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 8.0;
	float b = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = cell(i + o);
			h = 0.5 + 0.38 * sin(t + 6.2831 * h);
			float d = length(o + h - f);
			if (d < a) {
				b = a;
				a = d;
			} else if (d < b) {
				b = d;
			}
		}
	}
	return b - a;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave * (sin(world.x * 0.7 + TIME * 1.1) + sin(world.z * 0.9 - TIME * 0.9) * 0.8);
}

void fragment() {
	float d = distance(world.xz, center);
	vec3 base = mix(shallow.rgb, deep.rgb, smoothstep(shore, far_edge, d));
	vec2 p = world.xz * scale;
	p += 0.18 * vec2(sin(p.y * 1.7 + TIME * 0.6), cos(p.x * 1.5 - TIME * 0.5));
	float web = ridge(p, TIME * 0.7);
	float near = 1.0 - smoothstep(shore * 0.6, far_edge * 1.1, d);
	float lines = (1.0 - smoothstep(0.02, 0.10, web)) * near;
	base = mix(base, line.rgb, lines * 0.55);
	float raw = texture(depth_texture, SCREEN_UV).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, raw) * 2.0 - 1.0;
	#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw);
	#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float thick = VERTEX.z - view.z / view.w;
	float ripple = 0.5 + 0.5 * sin(TIME * 1.6 + world.x * 1.3 + world.z * 1.1);
	float edge = 1.0 - smoothstep(foam_width * (0.55 + 0.25 * ripple), foam_width * (0.75 + 0.25 * ripple), thick);
	base = mix(base, foam.rgb, edge * 0.92);
	ALBEDO = base;
	ROUGHNESS = 0.22;
	SPECULAR = 0.35;
	RIM = 0.15;
}
