shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Bahçe toprağı: iki tonlu kareler, küçük çakıllar ve kenarda gölge.

uniform vec4 color_a : source_color = vec4(1.0, 0.82, 0.40, 1.0);
uniform vec4 color_b : source_color = vec4(1.0, 0.70, 0.27, 1.0);
uniform vec4 pebble : source_color = vec4(1.0, 0.94, 0.74, 1.0);
uniform vec4 edge : source_color = vec4(0.80, 0.50, 0.22, 1.0);
uniform vec2 cells = vec2(20.0, 12.0);

varying vec2 board;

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
	board = VERTEX.xz + cells * 0.5;
}

void fragment() {
	vec2 wobble = vec2(noise(board * 2.6), noise(board * 2.6 + 31.0)) - 0.5;
	vec2 p = board + wobble * 0.10;
	vec2 id = floor(p);
	vec2 q = abs(fract(p) - 0.5);
	float square = 1.0 - smoothstep(0.43, 0.47, max(q.x, q.y));
	float odd = mod(id.x + id.y, 2.0);
	vec3 c = mix(color_a.rgb, color_b.rgb, odd * square);
	c *= 0.97 + 0.06 * noise(board * 5.0);
	vec2 g = board * 2.1;
	vec2 cell = floor(g);
	vec2 off = vec2(hash(cell), hash(cell + 7.0)) * 0.6 + 0.2;
	float r = 0.035 + 0.05 * hash(cell + 3.7);
	float d = length(fract(g) - off);
	float on = step(0.80, hash(cell + 9.1));
	c = mix(c, c * 0.80, on * (1.0 - smoothstep(r, r + 0.02, length(fract(g) - off - vec2(0.012, 0.03)))));
	c = mix(c, pebble.rgb, on * (1.0 - smoothstep(r - 0.01, r + 0.01, d)));
	vec2 border = min(board, cells - board);
	c = mix(edge.rgb, c, smoothstep(-0.25, 0.75, min(border.x, border.y)) * 0.55 + 0.45);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
