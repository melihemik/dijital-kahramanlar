shader_type spatial;
// Solucan tahtası: açık bej yüzey, hücre çizgileri ve çok hafif dama deseni.
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec2 cells = vec2(20.0, 12.0);
uniform vec4 base_color : source_color = vec4(0.969, 0.851, 0.733, 1.0);
uniform vec4 line_color : source_color = vec4(0.169, 0.086, 0.075, 0.13);
uniform float checker_strength = 0.03;

void fragment() {
	vec2 g = UV * cells;
	vec2 f = fract(g);
	vec2 w = fwidth(g) * 1.25;
	vec2 edge = min(f, 1.0 - f);
	float line = 1.0 - min(smoothstep(0.0, w.x, edge.x), smoothstep(0.0, w.y, edge.y));
	vec2 cell = floor(g);
	float checker = mod(cell.x + cell.y, 2.0);
	vec3 col = base_color.rgb * (1.0 - checker * checker_strength);
	col = mix(col, line_color.rgb, line * line_color.a);
	ALBEDO = col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
