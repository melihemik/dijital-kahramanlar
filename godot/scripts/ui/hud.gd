class_name Hud
extends Control
## Oyun içi üst çubuk: duraklatma, yıldız yolu, süre ve "tekrar dinle" düğmesi.
## Çentikli telefonda güvenli alanın içinde kalır.

signal pause_requested
signal hint_requested

const ROW := 140.0

var road: StarRoad
var dial: TimerDial
var pause_button: ToyButton
var hint_button: ToyButton

var _row: Control
var _timed := false


static func create(timed: bool) -> Hud:
	var hud := Hud.new()
	hud._timed = timed
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return hud


func _ready() -> void:
	Toy.full(self)
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Safe.fit(area))
	_row = Control.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(_row)
	_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_row.offset_bottom = ROW
	pause_button = ToyButton.round_icon("pause", "purple", 124)
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.pressed.connect(func() -> void: pause_requested.emit())
	_row.add_child(pause_button)
	pause_button.size = pause_button.get_combined_minimum_size()
	hint_button = ToyButton.round_icon("speaker", "blue", 124)
	hint_button.focus_mode = Control.FOCUS_NONE
	hint_button.pressed.connect(func() -> void: hint_requested.emit())
	_row.add_child(hint_button)
	hint_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint_button.offset_left = -124
	hint_button.offset_right = 0
	hint_button.offset_bottom = 132
	road = StarRoad.new()
	_row.add_child(road)
	road.set_anchors_preset(Control.PRESET_CENTER_TOP)
	road.offset_left = -StarRoad.SIDE.x * 0.5
	road.offset_right = StarRoad.SIDE.x * 0.5
	road.offset_top = 6
	road.offset_bottom = 6 + StarRoad.SIDE.y
	dial = TimerDial.new()
	dial.visible = _timed
	_row.add_child(dial)
	dial.set_anchors_preset(Control.PRESET_CENTER_TOP)
	dial.offset_left = StarRoad.SIDE.x * 0.5 + 34
	dial.offset_right = dial.offset_left + TimerDial.SIDE
	dial.offset_top = 3
	dial.offset_bottom = 3 + TimerDial.SIDE
	_row.position.y = -240


func slide_in(delay: float = 0.0) -> void:
	_row.position.y = -240
	var tween := create_tween()
	tween.tween_interval(maxf(0.001, delay))
	tween.tween_property(_row, "position:y", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func slide_out() -> void:
	create_tween().tween_property(_row, "position:y", -260.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


## Kazanılan yıldız parıltısı, olduğu yerden yıldız yoluna uçar.
func fly_star(from: Vector2, count: int = 1) -> void:
	for i in clampi(count, 1, 6):
		var spark := Toy.icon("star", 74)
		spark.position = from - Vector2(37, 37)
		add_child(spark)
		var start := from + Vector2.from_angle(TAU * i / maxf(1.0, count) - PI * 0.5) * (0.0 if count == 1 else 70.0)
		spark.scale = Vector2(0.2, 0.2)
		var tween := spark.create_tween()
		tween.tween_property(spark, "scale", Vector2.ONE * 1.15, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(spark, "position", start - Vector2(37, 77), 0.2).set_ease(Tween.EASE_OUT)
		tween.tween_interval(0.05 + 0.05 * i)
		tween.tween_method(func(t: float) -> void:
			var goal := road.head()
			var bend := (start + goal) * 0.5 + Vector2((start.x - goal.x) * 0.25, 60)
			var a := start.lerp(bend, t)
			var b := bend.lerp(goal, t)
			spark.position = a.lerp(b, t) - Vector2(37, 37)
			spark.rotation = t * 5.0
			spark.scale = Vector2.ONE * lerpf(1.15, 0.5, t)
		, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void:
			spark.queue_free()
			road.glow()
			Sound.play_sfx("coin", 1.0 + 0.4 * road.value, -7.0)
		)
