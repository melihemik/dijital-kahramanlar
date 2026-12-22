shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Fotoğraf kâğıdı: çekilen resim beyazdan yavaşça belirir, üstünden parlak bir ışık geçer.

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float develop : hint_range(0.0, 1.0) = 1.0;
uniform float shine = -1.0;

void fragment() {
	vec3 c = texture(picture, UV).rgb;
	float gray = dot(c, vec3(0.3, 0.6, 0.1));
	vec3 early = mix(vec3(1.0, 0.98, 0.93), vec3(gray) * vec3(1.0, 0.86, 0.66) + 0.08, smoothstep(0.0, 0.55, develop));
	c = mix(early, c, smoothstep(0.35, 1.0, develop));
	float sweep = smoothstep(0.12, 0.0, abs(UV.x + UV.y * 0.35 - shine));
	ALBEDO = c + sweep * 0.25;
}
