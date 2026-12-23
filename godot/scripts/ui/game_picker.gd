class_name GamePicker
extends Control
## Bütün oyunlar bir arada: dokunulan oyun hemen açılır. Son karo rastgele oyun seçer.

signal chosen(game_id: String, focus: Vector2)
signal closed

const COLUMNS := 5
const TILE := Vector2(338, 262)

var _glass: ShaderMaterial
var _body: Control
var _done := false


func _ready() -> void:
	Toy.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_glass = Frost.cover(self, 0.25)
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Safe.fit(_body))
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 34)
	var side := Vector2(COLUMNS * TILE.x + (COLUMNS - 1) * 24.0, 3 * TILE.y + 2 * 34.0)
	_body.add_child(grid)
	grid.set_anchors_preset(Control.PRESET_CENTER)
	grid.offset_left = -side.x * 0.5
	grid.offset_right = side.x * 0.5
	grid.offset_top = -side.y * 0.5 + 56
	grid.offset_bottom = side.y * 0.5 + 56
	var delay := 0.04
	for game_id: String in GameInfo.ORDER + ["surprise"]:
		var tile: PictureTile
		if game_id == "surprise":
			tile = PictureTile.create("dice", "SÜRPRİZ", "yellow", TILE)
		else:
			tile = PictureTile.create(String(GameInfo.of(game_id).icon), GameInfo.title(game_id), String(GameInfo.of(game_id).paint), TILE, _letters(GameInfo.title(game_id)))
			tile.add_stars(Progress.best_of(game_id))
		tile.pressed.connect(_choose.bind(tile, game_id))
		grid.add_child(tile)
		Toy.pop_in(tile, delay, 0.36)
		delay += 0.022
	var title := PopText.create("OYUNLAR", 104, Color.WHITE, Pal.INK)
	_body.add_child(title)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2((_body.size.x - title.size.x) * 0.5, -10)
	var leave := ToyButton.round_icon("close", "red", 124)
	leave.focus_mode = Control.FOCUS_NONE
	leave.pressed.connect(close)
	_body.add_child(leave)
	leave.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	leave.offset_left = -124
	leave.offset_right = 0
	leave.offset_bottom = 132
	Toy.pop_in(leave, 0.2)
	Voice.say("all_games")
	await get_tree().process_frame
	title.position = Vector2((_body.size.x - title.size.x) * 0.5, -10)
	title.pop_in(0.0)


## Uzun adlar karoya sığacak kadar küçülür.
func _letters(text: String) -> float:
	return minf(44.0, 44.0 * (TILE.x - 34.0) / maxf(1.0, Toy.widest_line(text, 47)))


func _choose(tile: PictureTile, game_id: String) -> void:
	if _done:
		return
	_done = true
	if game_id == "surprise":
		Sound.play_sfx("tada")
		var others := GameInfo.ORDER.filter(func(id: String) -> bool: return id != Progress.last_game)
		game_id = others.pick_random()
	var view := get_viewport().get_visible_rect().size
	chosen.emit(game_id, (tile.global_position + tile.size * 0.5) / view)


func close() -> void:
	if _done:
		return
	_done = true
	Voice.stop()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Frost.clear(self, _glass, 0.2)
	var tween := create_tween()
	tween.tween_property(_body, "modulate:a", 0.0, 0.16)
	await tween.finished
	closed.emit()
	queue_free()
