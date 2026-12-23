shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Keçeli kalemle çizilen halka: "sweep" büyüdükçe çember tamamlanır.

uniform vec4 ink : source_color = vec4(1.0, 0.18, 0.32, 1.0);
uniform float sweep : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.x, -p.y) / TAU;
	a = fract(a + 1.0);
	float r = length(p) + 0.025 * sin(a * TAU * 3.0 + seed) + 0.015 * sin(a * TAU * 5.0 + seed * 2.0);
	float w = 0.075 + 0.02 * sin(a * TAU * 2.0 + seed);
	float px = fwidth(length(p)) * 1.2;
	float far = abs(r - 0.80);
	float line = smoothstep(w + px, w - px, far);
	float edge = smoothstep(w + 0.05 + px, w + 0.05 - px, far);
	float drawn = smoothstep(sweep + 0.005, sweep - 0.005, a * 0.985 + 0.004);
	ALBEDO = mix(vec3(1.0), ink.rgb, line);
	ALPHA = edge * drawn;
}
