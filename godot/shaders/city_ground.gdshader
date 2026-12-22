shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Oyuncak şehrin zemini: labirent yolu, kaldırım taşları, çevre yolu ve park.

uniform vec4 road_a : source_color = vec4(0.47, 0.43, 0.82, 1.0);
uniform vec4 road_b : source_color = vec4(0.44, 0.40, 0.78, 1.0);
uniform vec4 walk_a : source_color = vec4(0.93, 0.88, 1.0, 1.0);
uniform vec4 walk_b : source_color = vec4(0.86, 0.80, 0.97, 1.0);
uniform vec4 asphalt : source_color = vec4(0.32, 0.28, 0.62, 1.0);
uniform vec4 paint : source_color = vec4(1.0, 0.95, 0.80, 1.0);
uniform vec4 grass_a : source_color = vec4(0.42, 0.82, 0.55, 1.0);
uniform vec4 grass_b : source_color = vec4(0.35, 0.74, 0.52, 1.0);
uniform vec2 half_size = vec2(9.5, 7.5);

varying vec3 world;

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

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
	vec2 p = world.xz;
	float d = box(p, half_size, 0.2);
	float px = fwidth(d) * 1.2 + 0.002;
	vec2 cell = floor(p + 0.5 + 40.0);
	vec3 c = mix(road_a.rgb, road_b.rgb, mod(cell.x + cell.y, 2.0));
	// Kaldırım
	vec2 tile = fract(p * 1.25) - 0.5;
	float seam = smoothstep(0.44, 0.49, max(abs(tile.x), abs(tile.y)));
	vec3 walk = mix(walk_a.rgb, walk_b.rgb, max(seam * 0.9, step(0.6, hash(floor(p * 1.25))) * 0.45));
	c = mix(c, walk, smoothstep(-px, px, d));
	c = mix(c, vec3(1.0), smoothstep(-px, px, d - 1.12));
	// Çevre yolu ve kesik çizgisi
	c = mix(c, asphalt.rgb, smoothstep(-px, px, d - 1.28));
	float along = abs(p.x) - half_size.x > abs(p.y) - half_size.y ? p.y : p.x;
	float dash = step(0.45, fract(along * 0.55));
	c = mix(c, paint.rgb, dash * (1.0 - smoothstep(0.055 - px, 0.055 + px, abs(d - 2.75))));
	c = mix(c, vec3(1.0), smoothstep(-px, px, d - 4.22));
	// Park
	float n = noise(p * 0.55) * 0.6 + noise(p * 1.6) * 0.4;
	vec3 grass = mix(grass_a.rgb, grass_b.rgb, smoothstep(0.44, 0.56, n));
	c = mix(c, grass, smoothstep(-px, px, d - 4.38));
	ALBEDO = c;
	ROUGHNESS = 0.95;
}
