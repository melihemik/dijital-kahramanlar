class_name InkBox
extends StyleBox
## Mürekkep kenarlıklı, sert gölgeli kutu (CSS: border 5px ink + box-shadow 8px 8px 0).

var bg := Pal.FG
var border_color := Pal.INK
var border := 5.0
var shadow_color := Pal.INK_SHADOW
var shadow_offset := Vector2(8, 8)
## Üstten aşağı açık renkli parlaklık (linear-gradient(rgba(255,243,223,a), transparent N%)).
var gloss := 0.0
var gloss_end := 0.45
## İç gölgeler (box-shadow: inset).
var inset_dark := 0.0
var inset_dark_color := Color.TRANSPARENT
var inset_light := 0.0
var inset_light_color := Color(1.0, 0.953, 0.875, 0.22)


static func make(bg_color: Color, border_width: float = 5.0, shadow: float = 8.0, padding: Vector2 = Vector2(12, 12)) -> InkBox:
	var box := InkBox.new()
	box.bg = bg_color
	box.border = border_width
	box.shadow_offset = Vector2(shadow, shadow)
	box.set_padding(padding)
	return box


func set_padding(padding: Vector2) -> InkBox:
	content_margin_left = border + padding.x
	content_margin_right = border + padding.x
	content_margin_top = border + padding.y
	content_margin_bottom = border + padding.y
	return self


func _draw(ci: RID, rect: Rect2) -> void:
	var rs := RenderingServer
	if shadow_color.a > 0.0 and (shadow_offset.x > 0.0 or shadow_offset.y > 0.0):
		var ox := shadow_offset.x
		var oy := shadow_offset.y
		rs.canvas_item_add_rect(ci, Rect2(rect.end.x, rect.position.y + oy, ox, rect.size.y), shadow_color)
		rs.canvas_item_add_rect(ci, Rect2(rect.position.x + ox, rect.end.y, rect.size.x - ox, oy), shadow_color)
	var inner := rect.grow(-border)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		rs.canvas_item_add_rect(ci, rect, border_color)
		return
	if bg.a > 0.0:
		rs.canvas_item_add_rect(ci, inner, bg)
	if gloss > 0.0:
		var bottom := inner.position.y + inner.size.y * gloss_end
		var top_color := Color(1.0, 0.953, 0.875, gloss)
		var end_color := Color(1.0, 0.953, 0.875, 0.0)
		rs.canvas_item_add_polygon(ci, PackedVector2Array([
			inner.position, Vector2(inner.end.x, inner.position.y),
			Vector2(inner.end.x, bottom), Vector2(inner.position.x, bottom),
		]), PackedColorArray([top_color, top_color, end_color, end_color]))
	if inset_light > 0.0:
		rs.canvas_item_add_rect(ci, Rect2(inner.position, Vector2(inner.size.x, inset_light)), inset_light_color)
		rs.canvas_item_add_rect(ci, Rect2(inner.position + Vector2(0, inset_light), Vector2(inset_light, inner.size.y - inset_light)), inset_light_color)
	if inset_dark > 0.0:
		rs.canvas_item_add_rect(ci, Rect2(inner.end.x - inset_dark, inner.position.y, inset_dark, inner.size.y), inset_dark_color)
		rs.canvas_item_add_rect(ci, Rect2(inner.position.x, inner.end.y - inset_dark, inner.size.x - inset_dark, inset_dark), inset_dark_color)
	if border > 0.0:
		rs.canvas_item_add_rect(ci, Rect2(rect.position, Vector2(rect.size.x, border)), border_color)
		rs.canvas_item_add_rect(ci, Rect2(rect.position.x, rect.end.y - border, rect.size.x, border), border_color)
		rs.canvas_item_add_rect(ci, Rect2(rect.position.x, rect.position.y + border, border, rect.size.y - border * 2.0), border_color)
		rs.canvas_item_add_rect(ci, Rect2(rect.end.x - border, rect.position.y + border, border, rect.size.y - border * 2.0), border_color)
