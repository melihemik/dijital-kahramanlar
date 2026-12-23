shader_type canvas_item;
// Sahne geçişi: takım renginde dalgalı şeritler ekranı süpürür ya da yıldız delik kapanır.

uniform int kind = 0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float leaving : hint_range(0.0, 1.0) = 0.0;
uniform vec2 view = vec2(1920.0, 1080.0);
uniform vec2 focus = vec2(0.5, 0.5);
uniform vec4 color_a : source_color = vec4(1.0);
uniform vec4 color_b : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform vec4 color_c : source_color = vec4(0.18, 0.49, 1.0, 1.0);

float wave_line(vec2 p, float shift, float amp, float freq) {
	return p.x + p.y * 0.32 + amp * sin(p.y * freq + shift) + amp * 0.5 * sin(p.y * freq * 2.3 - shift * 1.7);
}

vec3 body(vec2 uv) {
	vec2 q = uv * vec2(view.x / view.y, 1.0);
	vec3 c = mix(color_c.rgb * 1.06, color_c.rgb * 0.86, uv.y);
	mat2 turn = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071));
	vec2 g = turn * (q * 8.0 + vec2(TIME * 0.18, 0.0));
	float dots = 1.0 - smoothstep(0.20, 0.225, length(fract(g) - 0.5));
	c = mix(c, color_b.rgb, dots * 0.30);
	float a = atan(q.y - 0.5, q.x - 0.5 * view.x / view.y) / 6.2831853 * 14.0 + TIME * 0.12;
	float rays = smoothstep(0.0, 0.06, fract(a)) - smoothstep(0.5, 0.56, fract(a));
	c = mix(c, color_b.rgb, rays * 0.22);
	return c;
}

void fragment() {
	vec2 uv = UV;
	vec4 c = vec4(0.0);
	float px = 1.5 / view.y;
	if (kind == 0) {
		vec2 p = vec2(uv.x, uv.y);
		float span = 1.75;
		float t = progress * span;
		for (int i = 0; i < 3; i++) {
			float lag = float(i) * 0.12;
			float edge = wave_line(p, TIME * 2.2 + float(i) * 1.7, 0.035, 7.0);
			float inside;
			if (leaving < 0.5) {
				inside = 1.0 - smoothstep(-px, px, edge - (t * 1.02 - 0.12 - lag));
			} else {
				inside = smoothstep(-px, px, edge - (t * 1.02 - 0.12 - (0.24 - lag)));
			}
			vec3 tone = i == 0 ? color_a.rgb : (i == 1 ? color_b.rgb : body(uv));
			c = mix(c, vec4(tone, 1.0), inside);
		}
	} else {
		vec2 q = (uv - focus) * vec2(view.x / view.y, 1.0);
		float ang = atan(q.x, -q.y);
		float star = 1.0 + 0.16 * cos(ang * 5.0) * (1.0 - progress * 0.4);
		float d = length(q) / star;
		float far_r = 1.75;
		float open = leaving < 0.5 ? (1.0 - progress) : progress;
		float r = open * open * far_r;
		float a0 = smoothstep(-px, px, d - r);
		float a1 = smoothstep(-px, px, d - r - 0.035 * min(1.0, open * 6.0));
		float a2 = smoothstep(-px, px, d - r - 0.085 * min(1.0, open * 6.0));
		c = vec4(color_a.rgb, a0);
		c.rgb = mix(c.rgb, color_b.rgb, a1);
		c.rgb = mix(c.rgb, body(uv), a2);
	}
	COLOR = c;
}
