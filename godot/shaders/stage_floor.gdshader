shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Cilalı sahne parkesi: şaşırtmalı tahtalar, ince derzler, damar çizgileri.

uniform vec4 color_a : source_color = vec4(0.86, 0.55, 0.30, 1.0);
uniform vec4 color_b : source_color = vec4(0.78, 0.46, 0.24, 1.0);
uniform vec4 gap : source_color = vec4(0.42, 0.21, 0.13, 1.0);
uniform vec2 plank = vec2(0.85, 5.0);
uniform float gloss = 0.32;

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
	vec2 p = world.xz / plank;
	float column = floor(p.x);
	p.y += hash(vec2(column, 3.0)) * 7.0;
	vec2 id = vec2(column, floor(p.y));
	vec2 f = fract(p);
	float tone = hash(id);
	vec3 c = mix(color_a.rgb, color_b.rgb, tone);
	float grain = noise(vec2(world.x * 9.0 + tone * 30.0, world.z * 0.7 + tone * 9.0));
	c *= 0.93 + 0.12 * grain;
	vec2 edge = min(f, 1.0 - f) * plank;
	float line = smoothstep(0.012, 0.035, min(edge.x, edge.y));
	c = mix(gap.rgb, c, line);
	c *= mix(0.94, 1.03, smoothstep(0.0, 0.12, edge.x));
	ALBEDO = c;
	ROUGHNESS = gloss;
	SPECULAR = 0.45 * line;
}
