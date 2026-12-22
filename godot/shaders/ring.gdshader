shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Kameraya dönük, büyüyüp incelen şok halkası.

uniform vec4 color : source_color = vec4(1.0);
uniform float t : hint_range(0.0, 1.0) = 0.0;
uniform bool flat_ring = false;

void vertex() {
	if (!flat_ring) {
		float size = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	}
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float ease = 1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t);
	float outer = mix(0.15, 0.96, ease);
	float inner = outer - mix(0.26, 0.0, t);
	float px = fwidth(d) + 0.002;
	float ring = smoothstep(inner - px, inner + px, d) * (1.0 - smoothstep(outer - px, outer + px, d));
	ALBEDO = color.rgb;
	ALPHA = ring * color.a * (1.0 - smoothstep(0.6, 1.0, t));
}
