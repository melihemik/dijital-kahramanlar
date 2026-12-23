class_name Safe
## Telefon çentiği, yuvarlak köşe ve alt çizgi için ekran kenar payları (arayüz birimiyle).

const LEAST := Vector4(34, 24, 34, 28)

## Denemede çentikli ekranı taklit etmek için: -- notch=120
static var _fake := -1.0


## x: sol, y: üst, z: sağ, w: alt
static func margins(node: Node) -> Vector4:
	var view := node.get_viewport().get_visible_rect().size
	var result := LEAST
	if _fake < 0.0:
		_fake = 0.0
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("notch="):
				_fake = argument.trim_prefix("notch=").to_float()
	if _fake > 0.0:
		result.x = maxf(result.x, _fake)
	if OS.has_feature("mobile"):
		var window := Vector2(DisplayServer.window_get_size())
		var area := Rect2(DisplayServer.get_display_safe_area())
		if window.x > 0.0 and window.y > 0.0 and area.size.x > 0.0:
			var unit := view / window
			result.x = maxf(result.x, area.position.x * unit.x + 10.0)
			result.y = maxf(result.y, area.position.y * unit.y)
			result.z = maxf(result.z, (window.x - area.end.x) * unit.x + 10.0)
			result.w = maxf(result.w, (window.y - area.end.y) * unit.y)
	return result


## Verilen denetimi güvenli alana oturtur; ekran döner ya da boyut değişirse yeniler.
static func fit(control: Control) -> Control:
	var update := func() -> void:
		if not control.is_inside_tree():
			return
		var m := margins(control)
		control.set_anchors_preset(Control.PRESET_FULL_RECT)
		control.offset_left = m.x
		control.offset_top = m.y
		control.offset_right = -m.z
		control.offset_bottom = -m.w
	control.ready.connect(func() -> void:
		update.call()
		control.get_viewport().size_changed.connect(update)
		control.tree_exiting.connect(func() -> void:
			if control.get_viewport().size_changed.is_connected(update):
				control.get_viewport().size_changed.disconnect(update)
		)
	)
	return control
