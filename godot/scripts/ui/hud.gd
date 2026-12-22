class_name Hud
extends Control
## Oyun içi üst çubuk: iki takım rozeti, süre ve duraklatma düğmesi.

signal pause_requested

var badge_a: TeamBadge
var badge_b: TeamBadge
var dial: TimerDial
var pause_button: ToyButton
var group_key := "A"

var _row: Control


static func create(key: String) -> Hud:
	var hud := Hud.new()
	hud.group_key = key
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return hud


func _ready() -> void:
	Toy.full(self)
	_row = Control.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_row.offset_bottom = 170
	add_child(_row)
	badge_a = TeamBadge.create("A", Game.group_score("A"))
	badge_a.active = group_key == "A"
	badge_a.position = Vector2(30, 24)
	_row.add_child(badge_a)
	badge_b = TeamBadge.create("B", Game.group_score("B"))
	badge_b.active = group_key == "B"
	_row.add_child(badge_b)
	badge_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge_b.offset_left = -TeamBadge.SIZE.x - 146
	badge_b.offset_right = -146
	badge_b.offset_top = 24
	badge_b.offset_bottom = 24 + TeamBadge.SIZE.y
	dial = TimerDial.new()
	_row.add_child(dial)
	dial.set_anchors_preset(Control.PRESET_CENTER_TOP)
	dial.offset_left = -TimerDial.SIDE * 0.5
	dial.offset_right = TimerDial.SIDE * 0.5
	dial.offset_top = 16
	dial.offset_bottom = 16 + TimerDial.SIDE
	pause_button = ToyButton.round_icon("pause", "purple", 88, "Duraklat (Esc)")
	pause_button.focus_mode = Control.FOCUS_NONE
	_row.add_child(pause_button)
	pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -122
	pause_button.offset_right = -34
	pause_button.offset_top = 26
	pause_button.offset_bottom = 122
	pause_button.pressed.connect(func() -> void: pause_requested.emit())
	Game.score_changed.connect(_on_score)


func _on_score(key: String, _amount: int, total: int) -> void:
	(badge_b if key == "B" else badge_a).set_score(total)


func slide_in(delay: float = 0.0) -> void:
	_row.position.y = -190
	var tween := create_tween()
	tween.tween_interval(maxf(0.001, delay))
	tween.tween_property(_row, "position:y", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Kazanılan puanı olduğu yerden takım rozetine uçurur.
func fly_points(amount: int, from: Vector2) -> void:
	if amount == 0:
		return
	var good := amount > 0
	var popup := Toy.title(("+%d" % amount) if good else str(amount), 74 if absi(amount) >= 5 else 46, Color("#fff27a") if good else Color("#ffd0d6"), Color("#1c7a35") if good else Pal.RED_DARK, 0.24)
	popup.size = Vector2(260, 110)
	popup.pivot_offset = popup.size * 0.5
	popup.position = from - popup.size * 0.5
	add_child(popup)
	var tween := popup.create_tween()
	popup.scale = Vector2(0.2, 0.2)
	tween.tween_property(popup, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(popup, "position:y", popup.position.y - 60.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if good and absi(amount) >= 5:
		var goal := (badge_b if group_key == "B" else badge_a).score_point() - popup.size * 0.5
		tween.tween_interval(0.12)
		tween.tween_property(popup, "position", goal, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(popup, "scale", Vector2(0.45, 0.45), 0.42)
	else:
		tween.tween_interval(0.25)
		tween.tween_property(popup, "modulate:a", 0.0, 0.25)
	tween.tween_callback(popup.queue_free)
