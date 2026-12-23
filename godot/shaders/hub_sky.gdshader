shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// Gezegenin arkasındaki renkli uzay: üç renkli geçiş, yumuşak bulutsu, göz kırpan yıldızlar.

uniform vec3 top_color : source_color = vec3(0.27, 0.16, 0.72);
uniform vec3 mid_color : source_color = vec3(0.49, 0.38, 0.95);
uniform vec3 low_color : source_color = vec3(0.98, 0.70, 0.90);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float starfield(vec2 uv, float cells, float seed) {
	vec2 p = uv * vec2(cells * 1.7778, cells);
	vec2 cell = floor(p);
	float r = hash(cell + seed);
	if (r < 0.80) {
		return 0.0;
	}
	vec2 spot = vec2(hash(cell + seed + 3.1), hash(cell + seed + 7.7)) * 0.7 + 0.15;
	vec2 d = abs(fract(p) - spot);
	float size = 0.05 + 0.09 * hash(cell + seed + 11.0);
	float wink = 0.65 + 0.35 * sin(TIME * (1.2 + 2.0 * r) + r * 90.0);
	// Dört köşeli parıltı
	float shape = size * size / (d.x * d.y * 90.0 + dot(d, d) + 0.0006);
	return clamp(shape - 0.35, 0.0, 1.0) * wink;
}

void fragment() {
	vec2 uv = UV;
	vec3 c = mix(top_color, mid_color, smoothstep(0.05, 0.50, uv.y));
	c = mix(c, low_color, smoothstep(0.42, 0.95, uv.y));
	float cloud = sin(uv.x * 7.0 + sin(uv.y * 6.0 + TIME * 0.05) * 1.6) * sin(uv.y * 9.0 - uv.x * 3.0);
	c += (low_color - c) * 0.16 * smoothstep(0.1, 1.0, cloud);
	float s = starfield(uv, 13.0, 1.0) + 0.7 * starfield(uv, 24.0, 5.0);
	c = mix(c, vec3(1.0, 0.98, 0.88), clamp(s, 0.0, 1.0) * (1.0 - 0.6 * smoothstep(0.5, 1.0, uv.y)));
	ALBEDO = c;
}
