class_name PuzzleGame
extends GameScreen
## Puzzle Oyunu: görseli birkaç saniye ezberle; parçalar tepsiye saçılır, her parçayı
## sürükleyip doğru yuvaya bırak (+puan). Tüm parçalar yerleşince tur biter.

const TRAY_GAP := 12
const TRAY_PAD := 14.0
const TRAY_HEADER_GAP := 10
const PIECE_BORDER := 3.0
const PIECE_BORDER_COLOR := Color(0.169, 0.086, 0.075, 0.55)

var _cols := 3
var _rows := 3
var _points := 10
var _preview_seconds := 3
var _scatter_seconds := 0.76
var _texture: Texture2D
var _source := Rect2()
var _phase := "idle"
var _placed: Array = []
var _tray_order: Array = []
var _countdown := 3
var _drag: Dictionary = {}

var _workspace: HBoxContainer
var _board_panel: PanelContainer
var _board: PuzzleBoard
var _preview: Control
var _countdown_label: Label
var _tray_panel: PanelContainer
var _tray_header: HBoxContainer
var _tray_count_label: Label
var _tray_scroll: ScrollContainer
var _tray_grid: GridContainer
var _tray_pieces := {}
var _scatter_layer: Control
var _drag_node: PieceView


## Görselin bir parçasını çizen temel kontrol (web: .puzzle-piece, 3px yarı saydam çerçeve).
class PieceView extends Control:
	var game: PuzzleGame
	var piece_id := 0
	var lift := 0.0
	var shadow := Vector2.ZERO
	var shadow_alpha := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if game == null:
			return
		var rect := Rect2(Vector2(0, -lift), size)
		if shadow_alpha > 0.0:
			draw_rect(Rect2(rect.position + shadow, size), Color(0.169, 0.086, 0.075, shadow_alpha))
		game.draw_piece(self, piece_id, rect)


## Tepsideki parça: üzerine gelince 2px yükselir; basılınca sürükleme başlar.
class TrayPiece extends PieceView:
	var hovered := false
	var dragging_source := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_DRAG
		custom_minimum_size = Vector2(74, 74)
		size_flags_horizontal = Control.SIZE_FILL
		mouse_entered.connect(func() -> void:
			hovered = true
			_refresh()
		)
		mouse_exited.connect(func() -> void:
			hovered = false
			_refresh()
		)

	func _refresh() -> void:
		var active := hovered and not dragging_source
		lift = 2.0 if active else 0.0
		shadow = Vector2(0, 6) if active else Vector2.ZERO
		shadow_alpha = 0.18 if active else 0.0
		modulate.a = 0.3 if dragging_source else 1.0
		queue_redraw()

	func set_dragging(value: bool) -> void:
		dragging_source = value
		_refresh()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if game and game.start_drag(piece_id, self, event.global_position):
				accept_event()


## Tahta: yuvalar (kesikli çerçeve) ve yerleştirilmiş parçalar.
class PuzzleBoard extends Control:
	var game: PuzzleGame

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _draw() -> void:
		if game == null:
			return
		var cols := game.columns()
		var rows := game.row_count()
		var cell := Vector2(size.x / cols, size.y / rows)
		for slot in cols * rows:
			@warning_ignore("integer_division")
			var rect := Rect2(Vector2(slot % cols, slot / cols) * cell, cell)
			var piece: int = game.placed_piece(slot)
			if piece < 0:
				draw_rect(rect, Color(1.0, 0.953, 0.875, 0.18))
				_dashed_rect(rect.grow(-1.0), Color(0.169, 0.086, 0.075, 0.28))
			else:
				game.draw_piece(self, piece, rect.grow(-2.0))
				draw_rect(rect.grow(-1.0), Color(0.169, 0.086, 0.075, 0.14), false, 2.0)

	func _dashed_rect(rect: Rect2, color: Color) -> void:
		var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
		for i in 4:
			draw_dashed_line(corners[i], corners[(i + 1) % 4], color, 2.0, 6.0)


func build_game() -> void:
	_cols = clampi(int(QuestionBank.as_number(game.get("cols"), 3)), 2, 8)
	_rows = clampi(int(QuestionBank.as_number(game.get("rows"), 3)), 2, 8)
	_points = int(QuestionBank.as_number(game.get("pointsPerCorrect"), 10))
	_preview_seconds = maxi(1, int(QuestionBank.as_number(game.get("previewSeconds"), 3)))
	_scatter_seconds = maxf(0.1, QuestionBank.as_number(game.get("scatterMs"), 760.0) / 1000.0)
	_load_image()
	_placed = []
	_placed.resize(_cols * _rows)
	_placed.fill(-1)
	_tray_order = range(_cols * _rows)
	_tray_order.shuffle()

	# Uygulama düzeni: solda kalan yüksekliği kaplayan kare tahta, sağda genişliğin
	# geri kalanını alan parça tepsisi.
	_workspace = UI.hbox(14)
	_workspace.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_workspace.offset_top = 8
	_workspace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_workspace)
	_build_board()
	_build_tray()
	_scatter_layer = Control.new()
	_scatter_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scatter_layer.z_index = 6
	UI.full_rect(_scatter_layer)
	stage.add_child(_scatter_layer)
	stage.resized.connect(_layout)
	_layout.call_deferred()
	_start_preview()


func _load_image() -> void:
	var pool := Game.puzzle_image_pool(group_key)
	var path: String = pool[randi() % pool.size()] if not pool.is_empty() else QuestionBank.PUZZLE_IMAGE_POOLS.A[0]
	if path.begins_with("res://"):
		_texture = load(path)
	else:
		var image := Image.load_from_file(path)
		if image != null and not image.is_empty():
			_texture = ImageTexture.create_from_image(image)
	if _texture == null:
		_texture = load(QuestionBank.PUZZLE_IMAGE_POOLS.A[0])
	# Görsel kareye ortadan kırpılır (önizleme ve parçalar aynı kırpımı kullanır).
	var image_size := _texture.get_size()
	var side := minf(image_size.x, image_size.y)
	_source = Rect2((image_size - Vector2(side, side)) * 0.5, Vector2(side, side))


func columns() -> int:
	return _cols


func row_count() -> int:
	return _rows


func placed_piece(slot: int) -> int:
	return int(_placed[slot])


## Parçanın görsel bölgesini, 3px çerçevenin içine çizer.
func draw_piece(canvas: CanvasItem, piece_id: int, rect: Rect2) -> void:
	var col := piece_id % _cols
	@warning_ignore("integer_division")
	var row := piece_id / _cols
	var cell := Vector2(_source.size.x / _cols, _source.size.y / _rows)
	var region := Rect2(_source.position + Vector2(col, row) * cell, cell)
	canvas.draw_texture_rect_region(_texture, rect.grow(-PIECE_BORDER), region)
	canvas.draw_rect(rect.grow(-PIECE_BORDER * 0.5), PIECE_BORDER_COLOR, false, PIECE_BORDER)


func _build_board() -> void:
	_board_panel = PanelContainer.new()
	var style := InkBox.make(Color(1.0, 0.953, 0.875, 0.5), 5.0, 8.0, Vector2.ZERO)
	style.shadow_color = Color(0.169, 0.086, 0.075, 0.2)
	_board_panel.add_theme_stylebox_override("panel", style)
	_board_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_workspace.add_child(_board_panel)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.clip_contents = true
	_board_panel.add_child(holder)
	_board = PuzzleBoard.new()
	_board.game = self
	UI.full_rect(_board)
	holder.add_child(_board)

	# Önizleme: tam görsel ve kırmızı geri sayım kutusu
	_preview = Control.new()
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(_preview)
	holder.add_child(_preview)
	var picture := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = _texture
	atlas.region = _source
	picture.texture = atlas
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(picture)
	_preview.add_child(picture)
	var chip := PanelContainer.new()
	var chip_style := InkBox.make(Color(0.843, 0.176, 0.176, 0.9), 6.0, 0.0, Vector2.ZERO)
	chip.add_theme_stylebox_override("panel", chip_style)
	chip.custom_minimum_size = Vector2(108, 108)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vw := get_viewport_rect().size.x
	_countdown_label = UI.label(str(_preview_seconds), clampf(vw * 0.08, 51.2, 92.8), Pal.FG)
	_countdown_label.add_theme_color_override("font_shadow_color", Color(0.169, 0.086, 0.075, 0.4))
	_countdown_label.add_theme_constant_override("shadow_offset_x", 4)
	_countdown_label.add_theme_constant_override("shadow_offset_y", 4)
	chip.add_child(_countdown_label)
	UI.center_in(_preview, chip)


func _build_tray() -> void:
	_tray_panel = PanelContainer.new()
	var style := InkBox.make(Color(1.0, 0.953, 0.875, 0.55), 5.0, 7.0, Vector2(TRAY_PAD, TRAY_PAD))
	style.shadow_color = Color(0.169, 0.086, 0.075, 0.18)
	_tray_panel.add_theme_stylebox_override("panel", style)
	_tray_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tray_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_tray_panel.z_index = 2
	_workspace.add_child(_tray_panel)
	var column := UI.vbox(TRAY_HEADER_GAP)
	_tray_panel.add_child(column)
	# Tepsi başlığı: kalan parça sayısı ve sıfırlama butonu
	_tray_header = UI.hbox(12)
	column.add_child(_tray_header)
	_tray_count_label = UI.label("", 27.2, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
	_tray_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tray_header.add_child(_tray_count_label)
	var reset := make_reset_button()
	reset.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tray_header.add_child(reset)
	_tray_scroll = ScrollContainer.new()
	_tray_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tray_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_tray_scroll)
	var centered := UI.hbox(0, BoxContainer.ALIGNMENT_CENTER)
	centered.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centered.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray_scroll.add_child(centered)
	_tray_grid = GridContainer.new()
	_tray_grid.columns = 3
	_tray_grid.add_theme_constant_override("h_separation", TRAY_GAP)
	_tray_grid.add_theme_constant_override("v_separation", TRAY_GAP)
	_tray_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centered.add_child(_tray_grid)
	for piece_id in _tray_order:
		var piece := TrayPiece.new()
		piece.game = self
		piece.piece_id = int(piece_id)
		piece.modulate.a = 0.0
		_tray_grid.add_child(piece)
		_tray_pieces[int(piece_id)] = piece
	_update_tray_count()


func _update_tray_count() -> void:
	_tray_count_label.text = "Kalan parça: %d" % _tray_pieces.size()


func _layout() -> void:
	# Kare tahta, sahnenin kalan yüksekliğini kaplar (genişliğin en çok %58'i).
	var board_size := floorf(minf(stage.size.y - 18.0, stage.size.x * 0.58))
	board_size = maxf(240.0, board_size)
	_board_panel.custom_minimum_size = Vector2(board_size, board_size)
	# Tepsi sağdaki genişliğin tamamını ve tahtayla aynı yüksekliği alır.
	var tray_width := maxf(260.0, stage.size.x - board_size - 14.0)
	_tray_panel.custom_minimum_size = Vector2(tray_width, board_size)
	var frame := 2.0 * (5.0 + TRAY_PAD)
	var inner := Vector2(tray_width - frame,
		board_size - frame - _tray_header.get_combined_minimum_size().y - TRAY_HEADER_GAP)
	var piece_size := _tray_piece_size(inner)
	for piece in _tray_pieces.values():
		piece.custom_minimum_size = piece_size
	_tray_scroll.custom_minimum_size.y = maxf(0.0, inner.y)
	var waiting := _phase == "idle" or _phase == "preview"
	_tray_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if waiting else ScrollContainer.SCROLL_MODE_AUTO


## Tüm parçaların tepsiye kaydırma gerekmeden sığacağı en büyük parça boyunu ve sütun
## sayısını seçer. Parçalar görseldeki oranlarını korur; boy, tahtadaki yuvayı geçmez.
func _tray_piece_size(inner: Vector2) -> Vector2:
	var count := _cols * _rows
	var aspect := float(_rows) / float(_cols)
	var slot_width := _board_panel.custom_minimum_size.x / _cols
	var best_width := 0.0
	var best_cols := 1
	for tray_cols in range(1, count + 1):
		var tray_rows := ceili(float(count) / tray_cols)
		var by_width := (inner.x - TRAY_GAP * (tray_cols - 1)) / tray_cols
		var by_height := (inner.y - TRAY_GAP * (tray_rows - 1)) / tray_rows * aspect
		var width := minf(by_width, by_height)
		if width >= best_width:
			best_width = width
			best_cols = tray_cols
	best_width = floorf(clampf(minf(best_width, slot_width), 48.0, 400.0))
	_tray_grid.columns = best_cols
	return Vector2(best_width, floorf(best_width / aspect))


# ---------------------------------------------------------------------------
# Akış: önizleme → saçılma → oyun → tamamlandı
# ---------------------------------------------------------------------------

func _start_preview() -> void:
	_phase = "preview"
	_countdown = _preview_seconds
	_countdown_label.text = str(_countdown)
	_preview.visible = true
	# Önizlemede tepsi soluk görünür (web: opacity .42); başlık ve sıfırlama butonu net kalır.
	_tray_panel.self_modulate.a = 0.42
	_tray_scroll.modulate.a = 0.42
	_layout()
	var ticker := Timer.new()
	ticker.wait_time = 1.0
	add_child(ticker)
	ticker.timeout.connect(func() -> void:
		_countdown = maxi(1, _countdown - 1)
		_countdown_label.text = str(_countdown)
	)
	ticker.start()
	after(float(_preview_seconds), func() -> void:
		ticker.queue_free()
		_start_scatter()
	)


func _start_scatter() -> void:
	_phase = "scatter"
	_preview.visible = false
	_tray_panel.self_modulate.a = 1.0
	_tray_scroll.modulate.a = 1.0
	_layout()
	var board_rect := _board.get_global_rect()
	var cell := Vector2(board_rect.size.x / _cols, board_rect.size.y / _rows)
	var origin := _scatter_layer.get_global_rect().position
	var flights: Array = []
	for piece_id in _tray_order:
		var target: TrayPiece = _tray_pieces[int(piece_id)]
		var target_rect := target.get_global_rect()
		var piece_size := target_rect.size
		var col := int(piece_id) % _cols
		@warning_ignore("integer_division")
		var row := int(piece_id) / _cols
		var start := board_rect.position + Vector2(col, row) * cell + (cell - piece_size) * 0.5
		var flying := PieceView.new()
		flying.game = self
		flying.piece_id = int(piece_id)
		flying.size = piece_size
		flying.pivot_offset = piece_size * 0.5
		flying.position = start - origin
		_scatter_layer.add_child(flying)
		flights.append([flying, start - origin, target_rect.position - origin, deg_to_rad(randf_range(-6.0, 6.0))])
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var k := UI.cubic_bezier(t, 0.2, 0.86, 0.24, 1.0)
		for flight in flights:
			var node: PieceView = flight[0]
			node.position = (flight[1] as Vector2).lerp(flight[2], k)
			node.rotation = float(flight[3]) * k
	, 0.0, 1.0, _scatter_seconds)
	tween.tween_callback(func() -> void:
		for flight in flights:
			flight[0].queue_free()
		for piece in _tray_pieces.values():
			piece.modulate.a = 1.0
		_phase = "play"
	)


func start_drag(piece_id: int, source: TrayPiece, pointer: Vector2) -> bool:
	if _phase != "play" or not is_turn_active() or not _drag.is_empty():
		return false
	var rect := source.get_global_rect()
	_drag = {"id": piece_id, "offset": pointer - rect.position, "source": source}
	source.set_dragging(true)
	_drag_node = PieceView.new()
	_drag_node.game = self
	_drag_node.piece_id = piece_id
	_drag_node.size = rect.size
	_drag_node.shadow = Vector2(12, 12)
	_drag_node.shadow_alpha = 0.28
	_drag_node.z_index = 30
	_drag_node.top_level = true
	add_child(_drag_node)
	_drag_node.global_position = pointer - _drag.offset
	return true


## Sürükleme sırasında fare tüm ekranda izlenir (web: pointer capture).
func _input(event: InputEvent) -> void:
	if _drag.is_empty():
		return
	if event is InputEventMouseMotion:
		_drag_node.global_position = event.global_position - _drag.offset
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var pointer: Vector2 = event.global_position
		var piece_id := int(_drag.id)
		var source: TrayPiece = _drag.source
		_end_drag()
		if is_instance_valid(source):
			source.set_dragging(false)
		_try_place(piece_id, pointer)


func _end_drag() -> void:
	if is_instance_valid(_drag_node):
		_drag_node.queue_free()
	_drag_node = null
	_drag = {}


func _try_place(piece_id: int, pointer: Vector2) -> void:
	if _phase != "play":
		return
	var board_rect := _board.get_global_rect()
	if not board_rect.has_point(pointer):
		return
	var cell := Vector2(board_rect.size.x / _cols, board_rect.size.y / _rows)
	var col := clampi(int((pointer.x - board_rect.position.x) / cell.x), 0, _cols - 1)
	var row := clampi(int((pointer.y - board_rect.position.y) / cell.y), 0, _rows - 1)
	var slot := row * _cols + col
	if slot != piece_id or int(_placed[slot]) >= 0:
		return
	_placed[slot] = piece_id
	var tray_piece: TrayPiece = _tray_pieces.get(piece_id)
	if tray_piece:
		_tray_pieces.erase(piece_id)
		_tray_grid.remove_child(tray_piece)
		tray_piece.queue_free()
		_update_tray_count()
	_board.queue_redraw()
	UI.burst(_board, Vector2(col + 0.5, row + 0.5) * cell)
	Game.add_score(_points)
	if not _placed.has(-1):
		_phase = "complete"
		complete_turn()


## Ekran görüntüsü/deneme yardımcısı: bir parçayı doğrudan yerleştirir.
func _debug_place(count: int = 1) -> void:
	for i in count:
		for slot in _placed.size():
			if int(_placed[slot]) < 0 and _phase == "play":
				var rect := _board.get_global_rect()
				var cell := Vector2(rect.size.x / _cols, rect.size.y / _rows)
				@warning_ignore("integer_division")
				_try_place(slot, rect.position + Vector2(slot % _cols + 0.5, slot / _cols + 0.5) * cell)
				break


## Deneme yardımcısı: tepsi parçalarının ve yuvaların ekran merkezlerini yazdırır.
func _debug_print_tray() -> void:
	for piece_id in _tray_pieces:
		var piece: TrayPiece = _tray_pieces[piece_id]
		var rect := _board.get_global_rect()
		var cell := Vector2(rect.size.x / _cols, rect.size.y / _rows)
		@warning_ignore("integer_division")
		var slot := rect.position + Vector2(int(piece_id) % _cols + 0.5, int(piece_id) / _cols + 0.5) * cell
		print("piece %d tray=%s slot=%s" % [piece_id, piece.get_global_rect().get_center().round(), slot.round()])
