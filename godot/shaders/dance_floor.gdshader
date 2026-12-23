shader_type spatial;
render_mode unshaded, fog_disabled;
// Işıklı dans pisti: karolar vuruşla renk değiştirir, ortadan dalga yayılır, disko topunun benekleri gezer.

#include "mirror.gdshaderinc"

uniform float beat = 0.0;
uniform float energy : hint_range(0.0, 1.0) = 0.5;
uniform float tile = 1.6;
uniform vec4 dark : source_color = vec4(0.16, 0.09, 0.42, 1.0);
uniform vec3 ball = vec3(0.0, 7.1, -2.6);
uniform float spin = 0.0;

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453);
}

vec3 tone(float h) {
	return 0.5 + 0.5 * cos(TAU * (h + vec3(0.0, 0.33, 0.67)));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 g = world.xz / tile;
	vec2 id = floor(g);
	vec2 f = abs(fract(g) - 0.5) * 2.0;
	float px = fwidth(g.x) * 2.0;
	float step_now = floor(beat);
	float t = smoothstep(0.0, 0.35, fract(beat));
	float a = hash(id + step_now * 3.1);
	float b = hash(id + (step_now + 1.0) * 3.1);
	vec3 c = mix(tone(a), tone(b), t);
	float on = mix(step(0.45, fract(a * 7.0)), step(0.45, fract(b * 7.0)), t);
	float wave = 0.5 + 0.5 * sin(length(id) * 0.9 - beat * PI);
	float glow = (0.20 + 0.55 * on * energy + 0.25 * wave * energy);
	float round_tile = length(max(f - 0.72, 0.0)) / 0.24;
	float inside = 1.0 - smoothstep(1.0 - px * 3.0, 1.0 + px * 3.0, round_tile);
	vec3 face = mix(dark.rgb * 1.7, mix(c, vec3(1.0), 0.18), glow) * (1.0 - 0.18 * dot(f, f));
	float far = smoothstep(9.0, 20.0, length(world.xz));
	vec3 specks = mirror_specks(world - ball, spin) * (1.0 - far);
	ALBEDO = mix(dark.rgb, face, inside * (1.0 - far)) + specks * 0.30;
}
