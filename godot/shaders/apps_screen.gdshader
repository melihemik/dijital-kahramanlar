shader_type spatial;
render_mode unshaded;
// Tablet ve telefon ekranı: parlak zemin üstünde renkli uygulama kareleri.

uniform vec2 grid = vec2(4.0, 3.0);
uniform float shimmer = 1.0;

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec3 c = mix(vec3(0.42, 0.80, 1.0), vec3(0.24, 0.46, 1.0), UV.y);
	vec2 q = (UV - 0.5) * 0.84 + 0.5;
	vec2 g = (UV - 0.09) / 0.82 * grid;
	vec2 id = floor(g);
	if (id.x >= 0.0 && id.y >= 0.0 && id.x < grid.x && id.y < grid.y) {
		vec2 p = fract(g) - 0.5;
		float hue = fract(id.x * 0.27 + id.y * 0.41 + 0.05);
		vec3 tone = 0.62 + 0.38 * cos(6.2831 * (hue + vec3(0.0, 0.36, 0.68)));
		float beat = 0.33 + 0.03 * sin(TIME * 4.0 + id.x * 1.7 + id.y * 2.3) * shimmer;
		float d = box(p, vec2(beat), 0.14);
		float soft = fwidth(p.x) * 1.2 + 0.004;
		c = mix(c, tone, 1.0 - smoothstep(-soft, soft, d));
		c = mix(c, vec3(1.0), (1.0 - smoothstep(-soft, soft, box(p - vec2(-0.02, 0.05), vec2(0.13), 0.13))) * 0.75);
	}
	c += 0.10 * smoothstep(0.04, 0.0, abs(UV.x + UV.y * 0.4 - fract(TIME * 0.22) * 2.4 + 0.4));
	ALBEDO = c * 1.05;
}
