class_name NoirlangMark
extends Control
## Noirlang işareti: konuşma balonunun içinde gülümseyen hilal (gece + dil).

const SIDE := Vector2(300, 300)

var _time := 0.0


static func create(side: float = SIDE.x) -> NoirlangMark:
	var mark := NoirlangMark.new()
	mark.custom_minimum_size = Vector2(side, side)
	mark.size = mark.custom_minimum_size
	return mark


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	NoirlangMark.paint(self, size * 0.5, minf(size.x, size.y) * 0.5, _time)


static func paint(on: CanvasItem, center: Vector2, r: float, time: float = 1.0) -> void:
	var purple := Color("#7b46ff")
	var gold := Color("#ffd44a")
	# Balon ve kuyruğu
	on.draw_colored_polygon(PackedVector2Array([center + Vector2(-0.62, 0.45) * r, center + Vector2(-0.70, 0.98) * r, center + Vector2(-0.10, 0.72) * r]), purple)
	on.draw_circle(center, r * 0.82, purple, true, -1.0, true)
	on.draw_circle(center - Vector2(0, r * 0.03), r * 0.74, Color("#8f61ff"), true, -1.0, true)
	# Hilal: büyük daireden kaydırılmış küçük daire çıkar.
	var big := r * 0.54
	var small := r * 0.44
	var lean := -0.5
	var hub := center + Vector2.from_angle(lean) * r * 0.27
	var d := r * 0.27
	var cut := (big * big - small * small + d * d) / (2.0 * d)
	var alpha := acos(clampf(cut / big, -1.0, 1.0))
	var beta := acos(clampf((d - cut) / small, -1.0, 1.0))
	var points := PackedVector2Array()
	for i in 41:
		points.append(center + Vector2.from_angle(lean + alpha + (TAU - 2.0 * alpha) * i / 40.0) * big)
	for i in range(1, 28):
		points.append(hub + Vector2.from_angle(lean - PI + beta - 2.0 * beta * i / 28.0) * small)
	on.draw_colored_polygon(points, gold)
	on.draw_polyline(points + PackedVector2Array([points[0]]), gold, 2.0, true)
	# Göz kırpan yüz
	var blink := 1.0 if fmod(time, 3.1) > 0.16 else 0.15
	var eye := center + Vector2(-0.27, -0.02) * r
	on.draw_set_transform(eye, 0.0, Vector2(1.0, blink))
	on.draw_circle(Vector2.ZERO, r * 0.055, Color("#2a1266"), true, -1.0, true)
	on.draw_set_transform(Vector2.ZERO)
	on.draw_arc(center + Vector2(-0.17, 0.12) * r, r * 0.12, 0.35, 2.3, 14, Color("#2a1266"), r * 0.045, true)
	# İki küçük yıldız
	for item: Array in [[Vector2(0.36, -0.22), 0.13], [Vector2(0.52, 0.10), 0.08]]:
		var star := PackedVector2Array()
		var wink := 1.0 + 0.14 * sin(time * 3.0 + float(item[1]) * 40.0)
		for i in 10:
			star.append(center + (item[0] as Vector2) * r + Vector2.from_angle(-PI * 0.5 + PI * i / 5.0) * r * float(item[1]) * wink * (1.0 if i % 2 == 0 else 0.48))
		on.draw_colored_polygon(star, Color.WHITE)
