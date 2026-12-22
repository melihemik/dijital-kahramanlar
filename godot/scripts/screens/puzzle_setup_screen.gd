class_name PuzzleSetupScreen
extends Node
## Yapboz öncesi zorluk seçimi: çalışma masasında üç bitmiş yapboz durur,
## dokunulan öne çıkar. Seçim oturuma yazılır; "Devam Et" yapbozu başlatır.

signal pause_requested

const SIDE := 2.6
const GAP := 3.62
const PAINTS := {"easy": "green", "medium": "yellow", "hard": "pink"}

class Board:
	var key := ""
	var root: Node3D
	var home := Vector3.ZERO
	var burst: Sunburst
	var badge: Node3D
	var plate: TextBoard
	var chosen := 0.0
	var hover := 0.0
	var kick := 0.0


var world: Node3D
var cam: CameraRig

var _boards: Array[Board] = []
var _heroes: Array[Hero] = []
var _ui: Control
var _title: PopText
var _next: ToyButton
var _pause: ToyButton
var _chosen := ""
var _hovered: Board
var _time := 0.0
var _live := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	world = Node3D.new()
	add_child(world)
	cam = CameraRig.new()
	cam.sway = 0.10
	world.add_child(cam)
	cam.place(Vector3(0, 7.4, 20.0), Vector3(0, 1.9, 0), 36)
	Look.apply(world, "room", {"shadow_distance": 34.0, "sun_rot": Vector3(-50, -30, 0)})
	PuzzleGame.dress_desk(world)
	Decor.put(world, "crayons", Vector3(-4.6, 0.16, 5.4), 16, 1.2)
	Decor.put(world, "ruler", Vector3(4.6, 0.02, 5.6), -14, 1.0)
	Fx.ambient(world, Vector3(0, 3, 0), Vector3(8, 2, 4), 22, 0.07, Color("#fff6d0"))
	var pictures: Array = QuestionBank.PUZZLE_IMAGE_POOLS.A + QuestionBank.PUZZLE_IMAGE_POOLS.B
	for i in QuestionBank.PUZZLE_DIFFICULTY_OPTIONS.size():
		_build_board(i, QuestionBank.PUZZLE_DIFFICULTY_OPTIONS[i], load(String(pictures[i % pictures.size()])))
	for i in 2:
		var hero := Hero.for_group("A" if i == 0 else "B")
		world.add_child(hero)
		hero.scale = Vector3.ONE * 1.2
		hero.position = Vector3(-6.0 if i == 0 else 6.0, 0, 1.5)
		hero.rotation.y = 0.42 if i == 0 else -0.42
		_heroes.append(hero)
	_build_ui()
	Game.session_changed.connect(_refresh)
	_chosen = _saved_key()
	for board in _boards:
		board.chosen = 1.0 if board.key == _chosen else 0.0


func _build_board(index: int, option: Dictionary, texture: Texture2D) -> void:
	var board := Board.new()
	var paint: Array = Pal.PAINT[PAINTS[option.key]]
	board.key = String(option.key)
	board.home = Vector3((index - 1) * GAP, 0, 0.0)
	board.root = Node3D.new()
	board.root.position = board.home
	board.root.rotation.y = -0.10 * (index - 1)
	world.add_child(board.root)
	board.burst = Sunburst.create(3.6, Color("#fff2a8"))
	board.burst.position = Vector3(0, 2.05, -0.55)
	board.root.add_child(board.burst)
	var base := Shapes.instance(board.root, Shapes.slab(Shapes.rounded(3.2, 1.9, 0.5), 0.34, 0.09), Assets.tinted("gloss", paint[1]), Vector3(0, 0.17, 0.25))
	base.rotation.x = -PI * 0.5
	var easel := Node3D.new()
	easel.position = Vector3(0, 0.34, 0.0)
	easel.rotation.x = -0.16
	board.root.add_child(easel)
	Shapes.instance(easel, Shapes.slab(Shapes.rounded(SIDE + 0.36, SIDE + 0.36, 0.26), 0.20, 0.07), Assets.tinted("gloss", paint[0]), Vector3(0, SIDE * 0.5 + 0.14, -0.14))
	var picture := Jigsaw.picture(texture, int(option.cols), int(option.rows), SIDE, 0.14, 3 + index)
	picture.position = Vector3(0, SIDE * 0.5 + 0.14, 0.02)
	easel.add_child(picture)
	board.plate = TextBoard.create(GameInfo.upper(String(option.label)).replace("X", "x"), {"width": 2.7, "letter": 0.42, "min_height": 0.66, "color": paint[0], "ink": paint[4], "border": Color.WHITE})
	board.plate.label.outline_size = 14
	board.plate.label.outline_modulate = paint[5]
	board.plate.position = Vector3(0, 0.55, 1.12)
	board.plate.rotation.x = -0.32
	board.root.add_child(board.plate)
	for k in index + 1:
		var star := Decor.put(easel, "star", Vector3((k - index * 0.5) * 0.62, SIDE + 0.62, -0.1), 0, 0.72)
		Decor.bob(star, 0.05, 1.2 + 0.1 * k, 5.0)
	board.badge = Node3D.new()
	board.badge.position = Vector3(SIDE * 0.5 + 0.02, SIDE + 0.06, 0.22)
	easel.add_child(board.badge)
	Shapes.instance(board.badge, Shapes.slab(Shapes.circle(0.44), 0.14, 0.05), Assets.tinted("gloss", Color.WHITE))
	Shapes.instance(board.badge, Shapes.slab(Shapes.circle(0.36), 0.10, 0.04), Assets.tinted("gloss", Pal.GREEN), Vector3(0, 0, 0.05))
	var mark := Sprite3D.new()
	mark.texture = Toy.icon_texture("check")
	mark.pixel_size = 0.5 / maxf(1.0, mark.texture.get_width())
	mark.position = Vector3(0, 0, 0.13)
	mark.render_priority = 3
	board.badge.add_child(mark)
	_boards.append(board)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ui = Toy.layer_root()
	layer.add_child(_ui)
	var top := Toy.hbox(24)
	_ui.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 34
	var icon := Toy.icon("g_puzzle", 124)
	icon.name = "Icon"
	top.add_child(icon)
	_title = PopText.create(GameInfo.upper("Puzzle Zorluğunu Seç"), 92, Color.WHITE, Pal.INK)
	_title.wave = true
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_title)
	_pause = ToyButton.round_icon("pause", "purple", 88, "Duraklat (Esc)")
	_pause.focus_mode = Control.FOCUS_NONE
	_ui.add_child(_pause)
	_pause.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause.offset_left = -122
	_pause.offset_right = -34
	_pause.offset_top = 26
	_pause.offset_bottom = 122
	_pause.pressed.connect(func() -> void: pause_requested.emit())
	var bottom := Toy.vbox(0, BoxContainer.ALIGNMENT_END)
	_ui.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -200
	bottom.offset_bottom = -36
	_next = ToyButton.create("DEVAM ET", "green", "play", 62)
	_next.padding = Vector2(76, 14)
	_next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_next.pressed.connect(_continue)
	bottom.add_child(_next)
	for node: Control in [icon, _pause, _next]:
		Toy.conceal(node)
	_title.modulate.a = 0.0


func shown() -> void:
	Quality.restart_measuring()
	cam.glide(Vector3(0, 4.0, 13.3), Vector3(0, 1.98, 0), 1.6)
	_title.modulate.a = 1.0
	_title.pop_in(0.25)
	Toy.pop_in(_ui.find_child("Icon", true, false), 0.15)
	Toy.pop_in(_pause, 0.5)
	Toy.pop_in(_next, 0.9)
	for i in _boards.size():
		var tween := create_tween()
		tween.tween_interval(0.35 + 0.16 * i)
		tween.tween_callback(func() -> void:
			_boards[i].kick = 1.0
			Sound.play_sfx("pop", 0.9 + 0.12 * i)
		)
	var starter := create_tween()
	starter.tween_interval(1.4)
	starter.tween_callback(func() -> void:
		_live = true
		_next.pulse = true
		_next.grab_focus()
	)


func _saved_key() -> String:
	return String(Game.data.gameState.get("transition", {}).get("puzzleDifficulty", "medium"))


func _refresh() -> void:
	var key := _saved_key()
	if key == _chosen:
		return
	_chosen = key
	var board := _board_of(key)
	board.kick = 1.0
	Sound.play_sfx("pick")
	Fx.stars(world, board.root.position + Vector3(0, 2.2, 0.8), 16, 4.6, 0.24)
	for hero in _heroes:
		hero.play_once(&"cheer", 1.1)
		hero.mood("happy", 1.6)
		hero.look(Vector2(signf(board.home.x - hero.position.x) * 0.8, 0.1))


func _board_of(key: String) -> Board:
	for board in _boards:
		if board.key == key:
			return board
	return _boards[1]


func _choose(board: Board) -> void:
	if board.key == _chosen:
		board.kick = 1.0
		Sound.play_sfx("click")
	else:
		Game.set_puzzle_difficulty(board.key)


func _continue() -> void:
	if Game.data.phase != "puzzleSetup":
		return
	_next.pulse = false
	_next.disabled = true
	for hero in _heroes:
		hero.play(&"cheer")
	Sound.play_sfx("tada", 1.1, -5.0)
	Game.continue_to_puzzle()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var board := _board_at(event.position)
		if board != _hovered:
			_hovered = board
			if board != null:
				Sound.play_sfx("hover")
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if board != null else Input.CURSOR_ARROW)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var board := _board_at(event.position)
		if board != null:
			_choose(board)
	elif event is InputEventKey and event.pressed and not event.echo:
		var index := _boards.find(_board_of(_chosen))
		match event.keycode:
			KEY_LEFT, KEY_A:
				_choose(_boards[maxi(0, index - 1)])
			KEY_RIGHT, KEY_D:
				_choose(_boards[mini(_boards.size() - 1, index + 1)])
			KEY_1, KEY_2, KEY_3:
				_choose(_boards[event.keycode - KEY_1])
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if _live:
					_continue()


func _board_at(point: Vector2) -> Board:
	for board in _boards:
		var area := Rect2(cam.to_screen(board.root.to_global(Vector3(0, 1, 0))), Vector2.ZERO)
		for corner: Vector3 in [Vector3(-1.5, 0.1, 1.2), Vector3(1.5, 0.1, 1.2), Vector3(-1.5, 3.3, -0.4), Vector3(1.5, 3.3, -0.4)]:
			area = area.expand(cam.to_screen(board.root.to_global(corner)))
		if area.has_point(point):
			return board
	return null


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _process(delta: float) -> void:
	_time += delta
	for board in _boards:
		var on := board.key == _chosen
		board.chosen = lerpf(board.chosen, 1.0 if on else 0.0, 1.0 - exp(-delta * 9.0))
		board.hover = lerpf(board.hover, 1.0 if board == _hovered and not on else 0.0, 1.0 - exp(-delta * 12.0))
		board.kick = maxf(0.0, board.kick - delta * 2.4)
		var hop := sin(board.kick * PI) * 0.42
		var size := lerpf(0.88, 1.06, board.chosen) + 0.05 * board.hover
		board.root.position = board.home + Vector3(0, hop, 0.7 * board.chosen + 0.25 * board.hover)
		board.root.scale = Vector3(size * (1.0 - hop * 0.12), size * (1.0 + hop * 0.16), size)
		board.burst.visible = board.chosen > 0.02
		board.burst.scale = Vector3.ONE * maxf(0.01, board.chosen)
		board.badge.scale = Vector3.ONE * maxf(0.01, board.chosen * (1.0 + 0.05 * sin(_time * 4.0)))
		board.plate.set_border(Color("#fff3b0") if on else Color.WHITE)
