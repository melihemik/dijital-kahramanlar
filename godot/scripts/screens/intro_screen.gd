class_name IntroScreen
extends Control
## Giriş ekranı: logo, sürüklenen piksel kareler ve "Başlat" butonu.

const SQUARES := [
	[Vector2(0, 0), "#f7e06e"], [Vector2(54, 32), "#7ccf88"], [Vector2(112, -14), "#f05a4f"],
	[Vector2(174, 44), "#3fa7d6"], [Vector2(238, 4), "#fff3df"], [Vector2(306, 62), "#f7e06e"],
	[Vector2(382, 20), "#7ccf88"],
]

var _start: PixelButton
var _starting := false
var _anim_time := 0.0
var _decor: Control


class PixelDecor extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()

	static func _drift(seconds: float, period: float, reverse: bool) -> float:
		var t := fposmod(seconds, period) / period
		if reverse:
			t = 1.0 - t
		# steps(6, end) her yarım döngüde
		var half := 0.5
		var segment := t / half if t < half else (t - half) / half
		var stepped := floorf(segment * 6.0) / 6.0
		return 22.0 * stepped if t < half else 22.0 * (1.0 - stepped)

	func _draw() -> void:
		var seconds := Time.get_ticks_msec() / 1000.0
		var first := Vector2(size.x * 0.12, size.y * 0.18) + Vector2(0, _drift(seconds, 6.0, false))
		_draw_group(first, 1.0)
		var anchor := Vector2(size.x * 0.84 - 18.0, size.y * 0.8 - 18.0) + Vector2(0, _drift(seconds, 7.0, true))
		_draw_group(anchor, 1.25)

	func _draw_group(origin: Vector2, scale_value: float) -> void:
		var pivot := origin + Vector2(9, 9)
		for square in IntroScreen.SQUARES:
			var pos: Vector2 = pivot + (square[0] + Vector2(-9, -9)) * scale_value
			draw_rect(Rect2(pos, Vector2(18, 18) * scale_value), Pal.with_alpha(Color(square[1]), 0.9))


func _ready() -> void:
	UI.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.background(true))
	_decor = UI.full_rect(PixelDecor.new())
	add_child(_decor)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/images/logo_badge.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo_shadow := logo.duplicate() as TextureRect
	logo_shadow.modulate = Color(0.169, 0.086, 0.075, 0.2)
	logo_shadow.self_modulate = Color(0, 0, 0, 1)
	for node in [logo_shadow, logo]:
		add_child(node)
	_layout_logo(logo, logo_shadow)
	resized.connect(func() -> void: _layout_logo(logo, logo_shadow))

	_start = PixelButton.create("Başlat", "start", "red")
	_start.icon_name = "play"
	_start.show_icon_with_text = true
	_start.icon_alpha = 0.0
	_start.icon_offset = Vector2(-160, 0)
	_start.pressed.connect(_on_start)
	var center := CenterContainer.new()
	UI.full_rect(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_start)
	add_child(center)
	set_process(false)


func _layout_logo(logo: TextureRect, shadow: TextureRect) -> void:
	# Orijinal logo 1254 px kare; rozet kırpılmış hali (73,124)-(1181,1161).
	var full := clampf(size.x * 0.10, 92.0, 150.0)
	var unit := full / 1254.0
	logo.position = Vector2(42, 34) + Vector2(73, 124) * unit
	logo.size = Vector2(1108, 1037) * unit
	shadow.position = logo.position + Vector2(7, 7)
	shadow.size = logo.size


func _on_start() -> void:
	if _starting:
		return
	_starting = true
	_start.disabled = false
	_start.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start.pulse = false
	_start.force_pressed_look = true
	Sound.play_sfx("intro")
	_anim_time = 0.0
	set_process(true)
	get_tree().create_timer(0.65).timeout.connect(func() -> void:
		if is_inside_tree():
			Game.start_session()
	)


func _process(delta: float) -> void:
	_anim_time += delta
	var t := _anim_time
	# Yazı sağa kayar ve kaybolur (0.44 s, cubic-bezier(0.4, 0, 0.2, 1); opaklık 0.32 s).
	var text_progress := UI.cubic_bezier(t / 0.44, 0.4, 0.0, 0.2, 1.0)
	_start.text_offset = Vector2(180.0 * text_progress, 0)
	_start.text_alpha = 1.0 - UI.ease_css(clampf(t / 0.32, 0.0, 1.0))
	# Oynat ikonu soldan gelir (0.44 s, cubic-bezier(0.2, 0.9, 0.3, 1)); ardından "punch".
	var icon_progress := UI.cubic_bezier(t / 0.44, 0.2, 0.9, 0.3, 1.0)
	_start.icon_offset = Vector2(-160.0 * (1.0 - icon_progress), 0)
	_start.icon_alpha = UI.ease_css(clampf(t / 0.3, 0.0, 1.0))
	var punch := clampf((t - 0.28) / 0.35, 0.0, 1.0)
	var scale_value := 1.0
	var shift := 0.0
	if punch > 0.0:
		var eased := UI.cubic_bezier(punch, 0.0, 0.0, 0.58, 1.0)
		if eased < 0.4:
			scale_value = lerpf(1.0, 1.3, eased / 0.4)
			shift = lerpf(0.0, 3.0, eased / 0.4)
		elif eased < 0.75:
			scale_value = lerpf(1.3, 0.95, (eased - 0.4) / 0.35)
			shift = lerpf(3.0, 0.0, (eased - 0.4) / 0.35)
		else:
			scale_value = lerpf(0.95, 1.12, (eased - 0.75) / 0.25)
	_start.icon_scale = scale_value
	_start.icon_offset.x += shift
	_start.queue_redraw()
