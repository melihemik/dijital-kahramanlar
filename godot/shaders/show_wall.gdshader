shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Gösteri perdesi: ortadan dönen ışınlar, kademeli renk ve göz kırpan yıldızlar. İstenirse disko topunun benekleri gezer.

#include "mirror.gdshaderinc"

uniform vec4 center_color : source_color = vec4(0.78, 0.36, 0.95, 1.0);
uniform vec4 ray_a : source_color = vec4(0.40, 0.19, 0.78, 1.0);
uniform vec4 ray_b : source_color = vec4(0.32, 0.13, 0.66, 1.0);
uniform vec4 edge_color : source_color = vec4(0.15, 0.06, 0.38, 1.0);
uniform vec4 star_color : source_color = vec4(1.0, 0.86, 0.45, 1.0);
uniform vec2 size = vec2(24.0, 13.0);
uniform vec2 focus = vec2(0.0, -1.0);
uniform float rays = 14.0;
uniform float turn = 0.05;
uniform float star_scale = 0.75;
uniform float specks = 0.0;
uniform vec3 ball = vec3(0.0, 7.1, -2.6);
uniform float spin = 0.0;

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453);
}

float star(vec2 p, float r) {
	p = abs(p);
	float d = (sqrt(p.x) + sqrt(p.y));
	return 1.0 - smoothstep(sqrt(r) * 0.92, sqrt(r) * 1.06, d);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	p.y = -p.y;
	vec2 q = p - focus;
	float d = length(q);
	float a = atan(q.y, q.x) / TAU + TIME * turn * 0.1;
	float band = abs(fract(a * rays) - 0.5) * 2.0;
	float px = fwidth(a * rays) * 2.0;
	float ray = smoothstep(0.5 - px, 0.5 + px, band);
	vec3 c = mix(ray_a.rgb, ray_b.rgb, ray);
	c = mix(center_color.rgb, c, smoothstep(0.4, 5.6, d));
	c = mix(c, edge_color.rgb, smoothstep(5.0, 13.0, d));
	vec2 g = p * star_scale;
	vec2 id = floor(g);
	vec2 off = vec2(hash(id), hash(id + 7.0)) * 0.5 - 0.25;
	float on = step(0.52, hash(id + 3.0));
	float blink = 0.55 + 0.45 * sin(TIME * (1.2 + 2.2 * hash(id + 9.0)) + 20.0 * hash(id + 5.0));
	float s = star(fract(g) - 0.5 - off, 0.05 + 0.13 * hash(id + 11.0));
	c = mix(c, star_color.rgb, s * on * blink * smoothstep(1.5, 4.0, d));
	if (specks > 0.0) {
		c += mirror_specks(world - ball, spin) * specks;
	}
	ALBEDO = c;
}
