shader_type canvas_item;
// Web sürümündeki .game-screen / .intro-screen arka planı:
// 28px ızgara çizgileri + isteğe bağlı sıcak radyal parıltı.

uniform vec2 rect_size = vec2(1920.0, 1080.0);
uniform vec4 base_color : source_color = vec4(0.941, 0.765, 0.616, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.851, 0.718, 1.0);
uniform bool glow_enabled = false;
uniform vec2 glow_center = vec2(0.3, 0.24);
uniform float glow_stop = 0.34;
uniform vec4 line_color : source_color = vec4(0.169, 0.086, 0.075, 0.05);
uniform float cell = 28.0;

void fragment() {
	vec2 p = UV * rect_size;
	vec3 col = base_color.rgb;
	if (glow_enabled) {
		vec2 c = glow_center * rect_size;
		vec2 far_corner = vec2(max(c.x, rect_size.x - c.x), max(c.y, rect_size.y - c.y));
		float ray = length(far_corner) * glow_stop;
		float a = clamp(1.0 - length(p - c) / ray, 0.0, 1.0);
		col = mix(col, glow_color.rgb, a);
	}
	vec2 g = mod(p, cell);
	vec2 w = max(fwidth(p), vec2(1.0));
	float line = max(step(g.x, w.x), step(g.y, w.y));
	col = mix(col, line_color.rgb, line * line_color.a);
	COLOR = vec4(col, 1.0);
}
