shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Yumuşak lekeli zemin: çimen, kum, halı altı gibi geniş yüzeyler için.

uniform vec4 color_a : source_color = vec4(0.45, 0.80, 0.33, 1.0);
uniform vec4 color_b : source_color = vec4(0.56, 0.87, 0.38, 1.0);
uniform vec4 color_c : source_color = vec4(0.36, 0.72, 0.31, 1.0);
uniform float scale = 0.22;
uniform float speck = 0.5;

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz * scale;
	float n = noise(p * 3.0) * 0.6 + noise(p * 7.0) * 0.4;
	vec3 c = mix(color_a.rgb, color_b.rgb, smoothstep(0.42, 0.56, n));
	c = mix(c, color_c.rgb, smoothstep(0.62, 0.70, noise(p * 2.0 + 13.0)) * 0.6);
	vec2 g = world.xz * 2.4;
	vec2 id = floor(g);
	vec2 off = vec2(hash(id), hash(id + 7.0)) * 0.6 + 0.2;
	float dotd = length((fract(g) - off) * vec2(1.0, 1.0));
	float on = step(0.78, hash(id + 3.0));
	c = mix(c, color_b.rgb * 1.16, on * speck * (1.0 - smoothstep(0.05, 0.08, dotd)));
	ALBEDO = c;
	ROUGHNESS = 0.95;
}
