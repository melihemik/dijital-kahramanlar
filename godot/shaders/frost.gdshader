shader_type canvas_item;
// CSS backdrop-filter: blur(4px) karşılığı: arkadaki ekranı bulanık çizer.
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float blur_lod = 1.8;

void fragment() {
	COLOR = vec4(textureLod(screen_texture, SCREEN_UV, blur_lod).rgb, COLOR.a);
}
