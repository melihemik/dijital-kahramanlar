shader_type canvas_item;
// Buzlu renkli cam: arkadaki oyunu bulanıklaştırıp canlı bir mora boyar.

uniform sampler2D view : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint_top : source_color = vec4(0.52, 0.33, 1.0, 1.0);
uniform vec4 tint_bottom : source_color = vec4(0.22, 0.36, 0.98, 1.0);

void fragment() {
	float level = amount * 3.0;
	vec2 reach = SCREEN_PIXEL_SIZE * exp2(level) * amount * 1.3;
	vec3 sum = textureLod(view, SCREEN_UV, level).rgb * 0.2;
	for (int i = 0; i < 8; i++) {
		float turn = float(i) * 0.7853982;
		sum += textureLod(view, SCREEN_UV + vec2(cos(turn), sin(turn)) * reach, level).rgb * 0.1;
	}
	float light = dot(sum, vec3(0.299, 0.587, 0.114));
	vec3 tint = mix(tint_top.rgb, tint_bottom.rgb, UV.y);
	// Boya, arkadaki açıklık koyuluğu korur; böylece dünya grileşmeden mor görünür.
	vec3 dyed = mix(sum, tint * (0.42 + 0.62 * light), 0.56);
	COLOR = vec4(mix(sum, dyed, amount), 1.0);
}
