class_name StepTrack
extends Control
## İlerleme yolu: küçük duraklar ve sonunda ödül simgesi.

var count := 5
var done := 0
var goal_icon := "g_bridge"
var paint := Color("#2f7dff")

var _shown := 0.0
var _goal: TextureRect


static func create(steps: int, goal: String, color: Color) -> StepTrack:
	var track := StepTrack.new()
	track.count = steps
	track.goal_icon = goal
	track.paint = color
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return track


func _ready() -> void:
	var wide := count * 74.0 + 110.0
	custom_minimum_size = Vector2(wide, 92)
	size = custom_minimum_size
	_goal = Toy.icon(goal_icon, 92)
	_goal.position = Vector2(wide - 96, -4)
	add_child(_goal)


func set_done(value: int) -> void:
	if value == done:
		return
	done = value
	var tween := create_tween()
	tween.tween_property(self, "_shown", float(value), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if value >= count:
		_goal.pivot_offset = _goal.size * 0.5
		Toy.bump(_goal, 1.45, 0.7)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var y := 48.0
	var from := Vector2(34, y)
	var to := Vector2(34 + count * 74.0, y)
	draw_line(from, to, Pal.INK, 26.0, true)
	draw_circle(from, 13.0, Pal.INK, true, -1.0, true)
	draw_line(from, to, Color("#fff7e6"), 14.0, true)
	draw_circle(from, 7.0, Color("#fff7e6"), true, -1.0, true)
	var reach := from.lerp(to, clampf(_shown / count, 0.0, 1.0))
	if _shown > 0.02:
		draw_line(from, reach, Pal.GOLD, 14.0, true)
	for i in count:
		var c := Vector2(34 + i * 74.0, y)
		var on := clampf(_shown - i, 0.0, 1.3)
		draw_circle(c, 27.0, Pal.INK, true, -1.0, true)
		draw_circle(c, 21.0, Color("#fff7e6"), true, -1.0, true)
		if on > 0.02:
			draw_circle(c, 21.0 * minf(1.15, on), Pal.GREEN, true, -1.0, true)
		var letter := str(i + 1)
		var wide := Toy.BOLD.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_string(Toy.BOLD, c + Vector2(-wide * 0.5, 10.5), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE if on > 0.5 else Pal.INK)
