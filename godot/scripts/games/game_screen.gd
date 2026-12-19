class_name GameScreen
extends Control
## Tüm oyun ekranlarının ortak iskeleti: ızgara arka plan, skor/süre başlığı,
## tur başlangıç görünümü ("Başlat") ve tur içi oyun sahnesi.

var stage: Control
var serial := 0
var running := false
var group_key := "A"
var game: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	serial = Game.turn_serial
	running = Game.is_running()
	group_key = Game.active_group()
	game = Game.active_game()
	add_child(UI.background(false))
	var margin := MarginContainer.new()
	UI.full_rect(margin)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var column := UI.vbox(0)
	margin.add_child(column)
	column.add_child(HeaderWidgets.build_header())
	stage = Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(stage)
	if running:
		build_game()
	else:
		_build_turn_start()


## Alt sınıflar oyun sahnesini burada kurar (stage içine).
func build_game() -> void:
	pass


func _build_turn_start() -> void:
	var box := UI.vbox(28, BoxContainer.ALIGNMENT_CENTER)
	var name_label := UI.label(Game.group_name(group_key), 54.4)
	box.add_child(name_label)
	var start := PixelButton.create("Başlat", "start", "red")
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(Game.start_turn)
	box.add_child(start)
	var reset := make_reset_button()
	reset.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(reset)
	UI.center_in(stage, box)


func make_reset_button() -> PixelButton:
	var reset := PixelButton.icon_button("reset", "reset", "Sıfırla")
	reset.pressed.connect(Game.reset_progress)
	return reset


## Sahnenin sağ üst köşesine sıfırlama butonu ekler (web: .reset-button absolute top/right).
func add_corner_reset(parent: Control, top: float = 8.0, right: float = 0.0) -> PixelButton:
	var reset := make_reset_button()
	reset.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	reset.offset_left = -48.0 - right
	reset.offset_right = -right
	reset.offset_top = top
	reset.offset_bottom = top + 48.0
	reset.z_index = 5
	parent.add_child(reset)
	return reset


## Sahneye bağlı tek seferlik zamanlayıcı; sahne silinince kendiliğinden iptal olur.
func after(seconds: float, callback: Callable) -> Timer:
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = maxf(0.001, seconds)
	timer.timeout.connect(func() -> void:
		timer.queue_free()
		callback.call()
	)
	add_child(timer)
	timer.start()
	return timer


func complete_turn() -> void:
	Game.finish_turn_if(serial)


func is_turn_active() -> bool:
	return running and Game.turn_serial == serial and Game.is_running()
