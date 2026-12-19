shader_type canvas_item;
// CSS radial-gradient(circle at X Y, c0 0%, c1 stop1, c2 100%) (en uzak köşe yarıçapı).
uniform vec2 rect_size = vec2(1020.0, 460.0);
uniform vec2 center = vec2(0.5, 0.35);
uniform vec4 color0 = vec4(1.0, 0.945, 0.839, 1.0);
uniform vec4 color1 = vec4(0.925, 0.831, 0.667, 1.0);
uniform vec4 color2 = vec4(0.796, 0.694, 0.518, 1.0);
uniform float stop1 = 0.65;

void fragment() {
	vec2 p = UV * rect_size;
	vec2 c = center * rect_size;
	vec2 far_corner = max(c, rect_size - c);
	float t = clamp(length(p - c) / max(1.0, length(far_corner)), 0.0, 1.0);
	vec4 col = t < stop1 ? mix(color0, color1, t / stop1) : mix(color1, color2, (t - stop1) / max(0.0001, 1.0 - stop1));
	COLOR = col;
}
