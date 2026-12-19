shader_type spatial;
// Ters gövde (inverted hull) mürekkep dış hattı: web sürümündeki 5px koyu kenarlığın 3B karşılığı.
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform vec4 outline_color : source_color = vec4(0.169, 0.086, 0.075, 1.0);
uniform float thickness = 0.02;

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
