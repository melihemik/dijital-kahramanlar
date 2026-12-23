class_name Fireworks
extends Node3D
## Gökyüzüne art arda fişek yollar: kuyruklu yükselir, renkli top hâlinde patlar.

var low := Vector3(-9, 5.6, -9)
var high := Vector3(9, 10.0, -6)
var ground := -0.5
var pace := 0.85
var active := false

var _wait := 0.0
var _last_x := 0.0


func _process(delta: float) -> void:
	if not active:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = pace * randf_range(0.55, 1.35)
		launch()


## Tek fişek; yer verilmezse gökyüzünde öncekinden uzak bir nokta seçer.
func launch(at: Vector3 = Vector3.INF) -> void:
	var target := at
	if target == Vector3.INF:
		target = Vector3(randf_range(low.x, high.x), randf_range(low.y, high.y), randf_range(low.z, high.z))
		if absf(target.x - _last_x) < (high.x - low.x) * 0.22:
			target.x = low.x + high.x - target.x
	_last_x = target.x
	var color: Color = Pal.CONFETTI.pick_random()
	var rocket := Decor.ball(self, Vector3(target.x * 0.82, ground, target.z), 0.10, _spark_paint())
	var tail := CPUParticles3D.new()
	tail.mesh = Fx._mesh("dot")
	tail.amount = 18
	tail.lifetime = 0.42
	tail.direction = Vector3.DOWN
	tail.spread = 14.0
	tail.initial_velocity_min = 0.6
	tail.initial_velocity_max = 1.8
	tail.gravity = Vector3(0, -2, 0)
	tail.scale_amount_min = 0.07
	tail.scale_amount_max = 0.17
	tail.scale_amount_curve = Fx._size_curve([Vector2(0, 1), Vector2(1, 0)])
	tail.color = Color("#ffe9a0")
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rocket.add_child(tail)
	var tween := rocket.create_tween()
	tween.tween_property(rocket, "position", target, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		rocket.queue_free()
		Fx.firework(self, target, color, randf_range(5.2, 7.4))
		Sound.play_sfx("firework", randf_range(0.9, 1.15), -9.0)
	)


static var _paint: StandardMaterial3D


static func _spark_paint() -> StandardMaterial3D:
	if _paint == null:
		_paint = Decor.solid(Color("#fff6cf"), 1.0)
		_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _paint
