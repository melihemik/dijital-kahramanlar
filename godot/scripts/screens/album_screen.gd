class_name AlbumScreen
extends Control
## Çıkartma albümü: her oyunun üç dijital öğüdü. Çıkartmaya dokununca büyür ve sesli okunur.

signal back_requested

const CELL := Vector2(250, 246)

var _row: SwipeRow
var _card: TipCard
var _veil: Control
var _spots := {}


func _ready() -> void:
	theme = Toy.theme()
	Toy.full(self)
	add_child(PatternBack.create(Color("#ffcf4a"), Color("#ff8a3d")))
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Safe.fit(area))
	var back := ToyButton.round_icon("left", "purple", 128)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: back_requested.emit())
	area.add_child(back)
	back.size = back.get_combined_minimum_size()
	var title := PopText.create("ÇIKARTMALARIM", 108, Color.WHITE, Color("#8f2d08"))
	title.name = "Title"
	area.add_child(title)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -title.size.x * 0.5
	title.offset_right = title.size.x * 0.5
	title.offset_top = -4
	var count := Toy.card(Toy.label("%d / %d" % [Progress.stickers.size(), Content.tips().size()], 58, Pal.INK), "white", Vector2(34, 2), {"radius": 40.0, "depth": 9.0})
	area.add_child(count)
	count.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	count.offset_left = -count.get_combined_minimum_size().x
	count.offset_top = 14
	area.add_child(_book())


func shown() -> void:
	(find_child("Title", true, false) as PopText).pop_in(0.1)
	Voice.say("album")
	# İlk bakılmamış çıkartmaya kaydırır.
	await get_tree().create_timer(0.5, false).timeout
	for id: String in Progress.fresh:
		if _spots.has(id):
			var spot: Control = _spots[id]
			var column := spot.get_parent().get_parent() as Control
			_row.glide_to(column.position.x - _row.size.x * 0.5 + CELL.x * 0.5, 1.0)
			break


## Yana kaydırılan sayfa: her sütun bir oyun.
func _book() -> Control:
	var strip := Toy.hbox(26, BoxContainer.ALIGNMENT_BEGIN)
	for game_id: String in GameInfo.ORDER:
		var info := GameInfo.of(game_id)
		var column := Control.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.custom_minimum_size = Vector2(CELL.x + 36, CELL.y * 3 + 116)
		var page := ToyPanel.create("cream", {"radius": 52.0, "depth": 12.0, "border": 8.0, "shadow": 16.0, "gloss": 0.1})
		column.add_child(page)
		Toy.full(page)
		page.offset_top = 46
		var head := Toy.icon(String(info.icon), 132)
		head.position = Vector2((CELL.x + 36 - 132) * 0.5, -10)
		column.add_child(head)
		var cells := Control.new()
		cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cells.position = Vector2(18, 116)
		column.add_child(cells)
		var tips := Content.tips_of(game_id)
		for i in tips.size():
			var cell := _sticker(tips[i], String(info.paint))
			cell.position = Vector2(0, i * (CELL.y - 8.0))
			cells.add_child(cell)
			_spots[String(tips[i].id)] = cell
		strip.add_child(column)
	_row = SwipeRow.create(strip)
	_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_row.offset_top = 164
	strip.size = strip.get_combined_minimum_size()
	return _row


func _sticker(tip: Dictionary, paint: String) -> Control:
	var id := String(tip.id)
	var owned := Progress.stickers.has(id)
	var cell := Button.new()
	cell.flat = true
	cell.focus_mode = Control.FOCUS_NONE
	cell.custom_minimum_size = CELL
	cell.size = CELL
	cell.pivot_offset = CELL * 0.5
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	var disc := StickerDisc.new()
	disc.fill = Pal.PAINT[paint][0] if owned else Color("#efe2c8")
	disc.edge = Color.WHITE if owned else Color("#e2cfa9")
	disc.dashed = not owned
	disc.size = CELL
	cell.add_child(disc)
	var picture := Toy.icon(String(tip.icon), 156)
	picture.position = (CELL - Vector2(156, 156)) * 0.5
	if owned:
		cell.rotation = deg_to_rad(float(hash(id) % 9) - 4.0)
	else:
		picture.modulate = Color(0.35, 0.22, 0.10, 0.20)
	cell.add_child(picture)
	if Progress.fresh.has(id):
		var dot := NewMark.new()
		dot.name = "New"
		dot.position = Vector2(CELL.x - 34, 34)
		cell.add_child(dot)
	cell.pressed.connect(_open.bind(tip, owned, cell))
	return cell


func _open(tip: Dictionary, owned: bool, cell: Control) -> void:
	if _row.dragging() or _veil != null:
		return
	Sound.play_sfx("pick" if owned else "drop")
	Toy.bump(cell, 1.12, 0.35)
	if not owned:
		Voice.say("locked")
		return
	if Progress.fresh.has(String(tip.id)):
		Progress.mark_seen(String(tip.id))
		if cell.has_node("New"):
			cell.get_node("New").queue_free()
	_veil = Control.new()
	Toy.full(_veil)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_veil)
	Frost.cover(_veil, 0.2, Color("#ff9d3d"), Color("#e8457a"))
	var big := Toy.icon(String(tip.icon), 430)
	var card := TipCard.create(tip, minf(size.x - 300.0, 1300.0))
	var stack := Toy.vbox(20)
	_veil.add_child(stack)
	Toy.full(stack)
	big.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(big)
	stack.add_child(card)
	Toy.pop_in(big, 0.05, 0.6)
	Toy.pop_in(card, 0.2)
	Voice.say("tip_" + String(tip.id))
	var close := Button.new()
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	Toy.full(close)
	close.pressed.connect(_close_card)
	_veil.add_child(close)


func _close_card() -> void:
	if _veil == null:
		return
	var veil := _veil
	_veil = null
	Voice.stop()
	Sound.play_sfx("bubble")
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := veil.create_tween()
	tween.tween_property(veil, "modulate:a", 0.0, 0.18)
	tween.tween_callback(veil.queue_free)


## Telefonun geri tuşu: önce açık kartı kapatır.
func back() -> bool:
	if _veil != null:
		_close_card()
		return true
	return false


## Çıkartmanın yuvarlak tabanı; henüz kazanılmayanın çevresi kesik çizgilidir.
class StickerDisc extends Control:
	var fill := Color.WHITE
	var edge := Color.WHITE
	var dashed := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var middle := size * 0.5
		if dashed:
			draw_circle(middle, 104.0, fill, true, -1.0, true)
			for i in 20:
				draw_arc(middle, 104.0, TAU * i / 20.0, TAU * (i + 0.55) / 20.0, 6, edge, 6.0, true)
			return
		draw_circle(middle + Vector2(0, 8), 110.0, Color(0.25, 0.1, 0.05, 0.22), true, -1.0, true)
		draw_circle(middle, 110.0, edge, true, -1.0, true)
		draw_circle(middle, 97.0, fill, true, -1.0, true)
		draw_arc(middle, 84.0, PI * 1.12, PI * 1.62, 24, Color(1, 1, 1, 0.55), 11.0, true)
