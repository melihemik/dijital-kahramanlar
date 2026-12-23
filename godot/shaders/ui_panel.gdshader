shader_type canvas_item;
// Oyuncak panel/düğme: kalın kenarlı, parlak, yuvarlak köşeli yüzey.
// Bütün katmanlar (gölge, çerçeve, yan kalınlık, ön yüz, parlama) tek çizimde.

uniform vec2 size = vec2(200.0, 100.0);
uniform float radius = 28.0;
uniform float depth = 10.0;
uniform float press : hint_range(0.0, 1.0) = 0.0;
uniform float border = 5.0;
uniform vec4 top_color : source_color = vec4(1.0);
uniform vec4 bottom_color : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform vec4 edge_color : source_color = vec4(0.6, 0.6, 0.7, 1.0);
uniform vec4 border_color : source_color = vec4(1.0);
uniform float gloss : hint_range(0.0, 1.0) = 0.35;
uniform vec4 shadow_color : source_color = vec4(0.10, 0.05, 0.25, 0.35);
uniform float shadow_size = 18.0;
uniform float shadow_drop = 10.0;
uniform float shine = -1.0;
uniform int pattern = 0;
uniform float pattern_alpha = 0.06;
uniform vec4 glow_color : source_color = vec4(1.0, 0.95, 0.5, 0.0);
uniform float glow_size = 26.0;
uniform float bright = 1.0;

varying vec2 pos;

void vertex() {
	pos = VERTEX;
}

float box(vec2 p, vec2 c, vec2 h, float r) {
	vec2 q = abs(p - c) - h + r;
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

vec4 over(vec4 under, vec3 c, float a) {
	float out_a = a + under.a * (1.0 - a);
	return vec4((c * a + under.rgb * under.a * (1.0 - a)) / max(out_a, 0.0001), out_a);
}

void fragment() {
	float px = max(length(dFdx(pos)), 0.0001);
	float down = press * depth;
	vec2 fh = vec2(size.x, size.y - depth) * 0.5;
	vec2 fc = vec2(size.x * 0.5, fh.y + down);
	vec2 bh = vec2(size.x, size.y - down) * 0.5;
	vec2 bc = vec2(size.x * 0.5, down + bh.y);
	float r = min(radius, min(fh.x, fh.y));
	float d_face = box(pos, fc, fh, r);
	float d_all = box(pos, bc, bh, r);

	vec4 c = vec4(shadow_color.rgb, 0.0);
	float ds = box(pos, bc + vec2(0.0, shadow_drop), bh, r);
	c.a = shadow_color.a * (1.0 - smoothstep(-shadow_size * 0.4, shadow_size, ds));
	if (glow_color.a > 0.0) {
		float g = 1.0 - smoothstep(0.0, glow_size, d_all);
		c = over(c, glow_color.rgb, glow_color.a * g * g);
	}
	c = over(c, border_color.rgb, border_color.a * (1.0 - smoothstep(-px, px, d_all)));
	float t = clamp((pos.y - down) / max(size.y - depth, 1.0), 0.0, 1.0);
	c = over(c, edge_color.rgb, edge_color.a * (1.0 - smoothstep(-px, px, d_all + border)));

	vec3 face = mix(top_color.rgb, bottom_color.rgb, smoothstep(0.0, 1.0, t));
	face *= 1.0 - 0.07 * smoothstep(0.72, 1.0, t);
	if (pattern == 1) {
		vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * (pos + vec2(TIME * 6.0, 0.0)) / 24.0;
		float dots = 1.0 - smoothstep(0.24, 0.24 + px / 20.0, length(fract(q) - 0.5));
		face = mix(face, vec3(1.0), dots * pattern_alpha);
	} else if (pattern == 2) {
		float s = fract((pos.x + pos.y - TIME * 14.0) / 46.0);
		float w = px / 46.0;
		float stripes = smoothstep(0.0, w, s) - smoothstep(0.5, 0.5 + w, s);
		face = mix(face, vec3(1.0), stripes * pattern_alpha);
	}
	float gh = (size.y - depth) * 0.22;
	float inset = border + 5.0;
	float d_gloss = box(pos, vec2(size.x * 0.5, down + inset + gh), vec2(size.x * 0.5 - inset - 2.0, gh), min(r * 0.8, gh));
	float lt = clamp((pos.y - down - inset) / max(gh * 2.0, 1.0), 0.0, 1.0);
	face = mix(face, vec3(1.0), (1.0 - smoothstep(-px * 1.5, px * 1.5, d_gloss)) * gloss * (1.0 - 0.72 * lt));
	float rim = 1.0 - smoothstep(0.5, 3.0, abs(d_face + border + 2.0));
	face = mix(face, vec3(1.0), rim * gloss * 0.8 * (1.0 - smoothstep(0.0, 0.6, t)));
	if (shine >= 0.0) {
		float s = (pos.x + pos.y * 0.6) / (size.x + size.y * 0.6);
		face += vec3(0.45) * (1.0 - smoothstep(0.0, 0.07, abs(s - mix(-0.15, 1.15, shine))));
	}
	float inside = 1.0 - smoothstep(-px, px, d_face + border);
	c = over(c, face * bright, mix(top_color.a, bottom_color.a, t) * inside);
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
