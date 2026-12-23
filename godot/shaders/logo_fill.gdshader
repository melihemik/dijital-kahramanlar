shader_type spatial;
render_mode diffuse_lambert_wrap, shadows_disabled;
// Noirlang logosunun harfleri: yükleme ilerledikçe alttan yukarı beyazla dolar, dolunca üstünden parıltı geçer.

uniform float level : hint_range(0.0, 1.0) = 0.0;
// Parıltının yeri: 0'da henüz solda, 1'de sağdan çıkmış.
uniform float gleam : hint_range(0.0, 1.0) = 0.0;
uniform vec3 empty : source_color = vec3(0.13, 0.05, 0.36);
uniform vec3 full : source_color = vec3(1.0);
uniform vec3 edge : source_color = vec3(1.0, 0.80, 0.22);

varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	// Dolarken yüzey dalgalanır; başta ve sonda düzdür.
	float calm = smoothstep(0.0, 0.08, level) * (1.0 - smoothstep(0.92, 1.0, level));
	float wave = 0.035 * calm * (sin(spot.x * 7.0 + TIME * 5.0) + 0.6 * sin(spot.x * 13.0 - TIME * 3.7));
	float depth = mix(-1.12, 1.12, level) + wave - spot.y;
	float soft = max(fwidth(depth), 0.001);
	float inside = smoothstep(-soft, soft, depth);
	float crest = inside * (1.0 - smoothstep(0.07 - soft, 0.07 + soft, depth)) * step(0.001, level) * step(level, 0.999);
	vec3 color = mix(mix(empty, full, inside), edge, crest);
	float ray = spot.x + spot.y * 0.45 - mix(-1.9, 1.9, gleam);
	float shine = exp(-ray * ray * 26.0) * step(0.001, gleam) * step(gleam, 0.999);
	ALBEDO = mix(color, edge, shine * 0.55);
	EMISSION = color * 0.10 * inside + vec3(1.0, 0.93, 0.65) * shine * 0.35;
	ROUGHNESS = 0.25;
	SPECULAR = 0.5;
}
