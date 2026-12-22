shader_type canvas_item;
// Tam ekran hareketli desen zemin: çapraz kayan yıldızlar ve yumuşak ışık.

uniform vec3 color_a : source_color = vec3(1.0, 0.80, 0.30);
uniform vec3 color_b : source_color = vec3(1.0, 0.55, 0.24);
uniform vec2 size = vec2(1920.0, 1080.0);
uniform float cell = 190.0;
uniform float strength = 0.10;

float star(vec2 p, float r) {
	float a = atan(p.x, p.y);
	float seg = 6.2831853 / 5.0;
	a = mod(a + seg * 0.5, seg) - seg * 0.5;
	float d = length(p) * cos(a * 0.82) / cos(0.62 * 0.5);
	return 1.0 - smoothstep(r - 1.5, r + 1.5, d * (1.0 + 0.42 * abs(a)));
}

void fragment() {
	vec2 px = UV * size;
	vec3 c = mix(color_a, color_b, UV.y);
	vec2 q = px + vec2(TIME * 14.0, TIME * 9.0);
	vec2 id = floor(q / cell);
	vec2 p = fract(q / cell) * cell - cell * 0.5;
	float turn = 0.4 * sin(id.x * 3.1 + id.y * 5.7);
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	bool odd = mod(id.x + id.y, 2.0) > 0.5;
	float mask = odd ? star(p, 30.0) : 1.0 - smoothstep(17.0, 20.0, length(p));
	c = mix(c, vec3(1.0), mask * strength);
	float light = 1.0 - length((UV - vec2(0.5, 0.35)) * vec2(1.0, 1.1));
	c += 0.12 * smoothstep(0.2, 1.0, light);
	COLOR = vec4(c, 1.0);
}
