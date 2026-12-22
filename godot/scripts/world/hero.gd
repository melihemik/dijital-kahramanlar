class_name Hero
extends Node3D
## Takım kahramanı (Bit / Bayt) ve Dede için parça tabanlı prosedürel animasyon.
## Her hareket zamanın bir fonksiyonu olarak poz üretir; hareketler arası geçiş
## son pozdan yenisine yumuşakça harmanlanır, pelerin ve anten yay fiziğiyle peşinden gelir.

const BLEND_TIME := 0.2

## Bir karelik poz. Açılar radyan; +x öne eğilme, +z sola devrilme.
class Pose:
	var lift := 0.0
	var spin := 0.0
	var squash := 1.0
	var body := Vector3.ZERO
	var head := Vector3.ZERO
	var arm_l := Vector3.ZERO
	var arm_r := Vector3.ZERO
	var leg_l := Vector3.ZERO
	var leg_r := Vector3.ZERO
	var step_l := Vector3.ZERO
	var step_r := Vector3.ZERO

	func blend(from: Pose, t: float) -> void:
		lift = lerpf(from.lift, lift, t)
		spin = lerpf(from.spin, spin, t)
		squash = lerpf(from.squash, squash, t)
		body = from.body.lerp(body, t)
		head = from.head.lerp(head, t)
		arm_l = from.arm_l.lerp(arm_l, t)
		arm_r = from.arm_r.lerp(arm_r, t)
		leg_l = from.leg_l.lerp(leg_l, t)
		leg_r = from.leg_r.lerp(leg_r, t)
		step_l = from.step_l.lerp(step_l, t)
		step_r = from.step_r.lerp(step_r, t)


var kind := "hero_a"
var rig: Node3D
var anim := &"idle"
var speed_scale := 1.0

var _time := 0.0
var _anim_time := 0.0
var _blend := 1.0
var _pose := Pose.new()
var _from := Pose.new()
var _parts := {}
var _rest := {}
var _face: ShaderMaterial
var _mood := "normal"
var _mood_left := -1.0
var _mood_values := {"happy": 0.0, "sad": 0.0, "wow": 0.0, "dizzy": 0.0}
var _smile := 0.6
var _next_blink := 1.6
var _blink := 0.0
var _look := Vector2.ZERO
var _look_target := Vector2.ZERO
var _next_look := 2.0
var _talk_left := 0.0
var _once_left := -1.0
var _once_next := &"idle"
var _last_position := Vector3.ZERO
var _velocity := Vector3.ZERO
var _spring := Vector2.ZERO
var _spring_velocity := Vector2.ZERO
var _phase := 0.0


static func create(model_name: String) -> Hero:
	var hero := Hero.new()
	hero.kind = model_name
	return hero


static func for_group(group_key: String) -> Hero:
	return create("hero_b" if group_key == "B" else "hero_a")


func _ready() -> void:
	if rig != null:
		return
	_phase = randf() * TAU
	rig = Assets.model(kind)
	add_child(rig)
	for part in ["Body", "Head", "ArmL", "ArmR", "LegL", "LegR", "Cape", "Crown", "Face", "EyesOpen", "EyesHappy", "Mouth"]:
		var node := rig.find_child(part, true, false) as Node3D
		if node != null:
			_parts[part] = node
			_rest[part] = node.position
	if _parts.has("Face"):
		var face := _parts.Face as MeshInstance3D
		_face = Assets.material("face").duplicate() as ShaderMaterial
		if kind == "hero_b":
			_face.set_shader_parameter("screen_color", Color("#28112f"))
			_face.set_shader_parameter("glow_color", Color("#ffe48a"))
			_face.set_shader_parameter("cheek_color", Color("#ff7a5c"))
			_face.set_shader_parameter("eye_round", 1.0)
		else:
			_face.set_shader_parameter("screen_color", Color("#101838"))
			_face.set_shader_parameter("glow_color", Color("#7cf0ff"))
			_face.set_shader_parameter("cheek_color", Color("#ff6f9d"))
		face.set_surface_override_material(0, _face)
	if _parts.has("Cape"):
		var cape := _parts.Cape as MeshInstance3D
		cape.set_surface_override_material(0, Assets.material("cloth").duplicate())
	_last_position = global_position


# ---------------------------------------------------------------------------
# Komutlar
# ---------------------------------------------------------------------------

func play(anim_name: StringName) -> void:
	_once_left = -1.0
	_switch(anim_name)


## Hareketi verilen süre oynatır, sonra diğerine geçer.
func play_once(anim_name: StringName, seconds: float, then: StringName = &"idle") -> void:
	_switch(anim_name)
	_once_left = seconds
	_once_next = then


func _switch(anim_name: StringName) -> void:
	if anim == anim_name:
		return
	_from = _copy(_pose)
	anim = anim_name
	_anim_time = 0.0
	_blend = 0.0


## normal, happy, sad, wow, dizzy. Süre verilirse sonunda normale döner.
func mood(mood_name: String, seconds: float = -1.0) -> void:
	_mood = mood_name
	_mood_left = seconds


func talk(seconds: float) -> void:
	_talk_left = seconds


## Yüz ekranındaki bakış yönü (-1..1).
func look(direction: Vector2) -> void:
	_look_target = direction.limit_length(1.0)
	_next_look = 1.6


## Hedefe yay çizerek zıplar.
## facing verilirse gidiş yönü yerine oraya döner (yüzü kameradan kaçmasın diye).
func hop_to(target: Vector3, height: float = 0.8, seconds: float = 0.5, facing: Vector3 = Vector3.ZERO) -> Tween:
	var start := position
	var flat := target - start
	if facing != Vector3.ZERO:
		face_direction(facing)
	elif Vector2(flat.x, flat.z).length() > 0.05:
		face_direction(Vector3(flat.x, 0, flat.z))
	play_once(&"jump", seconds, &"land")
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		position = start.lerp(target, t) + Vector3(0, 4.0 * height * t * (1.0 - t), 0)
	, 0.0, 1.0, seconds)
	return tween


func face_direction(direction: Vector3, seconds: float = 0.18) -> void:
	var target := atan2(direction.x, direction.z)
	var from := rotation.y
	var delta := angle_difference(from, target)
	if seconds <= 0.0 or not is_inside_tree():
		rotation.y = target
		return
	var tween := create_tween()
	tween.tween_property(self, "rotation:y", from + delta, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------------------
# Kare güncellemesi
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if rig == null:
		return
	var step := minf(delta, 0.05)
	_time += step
	_anim_time += step * speed_scale
	if _once_left > 0.0:
		_once_left -= step
		if _once_left <= 0.0:
			_switch(_once_next)
	if anim == &"land" and _anim_time > 0.32:
		_switch(&"idle")
	var target := _sample(anim, _anim_time)
	if _blend < 1.0:
		_blend = minf(1.0, _blend + step / BLEND_TIME)
		target.blend(_from, _blend * _blend * (3.0 - 2.0 * _blend))
	_pose = target
	_update_motion(step)
	_apply(_pose)
	_update_face(step)


func _copy(source: Pose) -> Pose:
	var copy := Pose.new()
	copy.blend(source, 0.0)
	return copy


func _sample(anim_name: StringName, t: float) -> Pose:
	var p := Pose.new()
	match anim_name:
		&"wave":
			var swing := sin(t * 9.0)
			p.squash = 1.0 + 0.012 * sin(t * 5.0)
			p.body = Vector3(0.0, -0.10, 0.05 + 0.03 * sin(t * 4.5))
			p.head = Vector3(-0.05, 0.12, -0.10 + 0.05 * sin(t * 4.5))
			p.arm_r = Vector3(-0.10, 0.55, -2.0 + 0.32 * swing)
			p.arm_l = Vector3(0.0, 0.0, 0.18 + 0.05 * sin(t * 4.5))
		&"run":
			var ph := t * 13.0
			var s := sin(ph)
			p.lift = absf(cos(ph)) * 0.085
			p.squash = 1.0 + 0.035 * cos(ph * 2.0)
			p.body = Vector3(0.20, s * 0.10, s * 0.05)
			p.head = Vector3(-0.12, -s * 0.10, -s * 0.05)
			p.leg_l = Vector3(-s * 0.95, 0, 0)
			p.leg_r = Vector3(s * 0.95, 0, 0)
			p.step_l = Vector3(0, maxf(0.0, cos(ph)) * 0.07, 0)
			p.step_r = Vector3(0, maxf(0.0, -cos(ph)) * 0.07, 0)
			p.arm_l = Vector3(s * 1.05, 0, 0.30)
			p.arm_r = Vector3(-s * 1.05, 0, -0.30)
		&"walk":
			var ph := t * 8.0
			var s := sin(ph)
			p.lift = absf(cos(ph)) * 0.035
			p.body = Vector3(0.05, s * 0.07, s * 0.045)
			p.head = Vector3(-0.03, -s * 0.06, -s * 0.03)
			p.leg_l = Vector3(-s * 0.55, 0, 0)
			p.leg_r = Vector3(s * 0.55, 0, 0)
			p.arm_l = Vector3(s * 0.55, 0, 0.18)
			p.arm_r = Vector3(-s * 0.55, 0, -0.18)
		&"jump":
			p.squash = 1.07
			p.body = Vector3(0.10, 0, 0)
			p.head = Vector3(-0.14, 0, 0)
			p.arm_l = Vector3(-0.1, -0.4, 1.95 + 0.12 * sin(t * 24.0))
			p.arm_r = Vector3(-0.1, 0.4, -1.95 - 0.12 * sin(t * 24.0))
			p.leg_l = Vector3(-0.75, 0, 0.12)
			p.leg_r = Vector3(0.45, 0, -0.12)
			p.step_l = Vector3(0, 0.06, 0)
		&"land":
			var k := clampf(t / 0.32, 0.0, 1.0)
			var dip := sin(k * PI) * (1.0 - 0.35 * k)
			p.squash = 1.0 - 0.17 * dip
			p.body = Vector3(0.18 * dip, 0, 0)
			p.arm_l = Vector3(0.2 * dip, 0, 0.75 * dip + 0.12)
			p.arm_r = Vector3(0.2 * dip, 0, -0.75 * dip - 0.12)
		&"cheer":
			var cycle := fposmod(t * 1.75, 1.0)
			var air := clampf((cycle - 0.22) / 0.62, 0.0, 1.0)
			var dip := sin(clampf(cycle / 0.22, 0.0, 1.0) * PI) if cycle < 0.22 else 0.0
			p.lift = 4.0 * air * (1.0 - air) * 0.42
			p.squash = 1.0 - 0.15 * dip + 0.06 * sin(air * PI)
			p.body = Vector3(-0.05, 0.12 * sin(t * 5.5), 0)
			p.head = Vector3(-0.18, 0, 0.09 * sin(t * 5.5))
			p.arm_l = Vector3(-0.1, -0.45, 2.1 + 0.22 * sin(t * 16.0) - 0.8 * dip)
			p.arm_r = Vector3(-0.1, 0.45, -2.1 - 0.22 * sin(t * 16.0) + 0.8 * dip)
			p.leg_l = Vector3(-0.35 * sin(air * PI), 0, 0.22 * sin(air * PI))
			p.leg_r = Vector3(0.25 * sin(air * PI), 0, -0.22 * sin(air * PI))
		&"dance":
			var beat := t * TAU * 1.05
			var s := sin(beat)
			p.lift = absf(sin(beat)) * 0.10
			p.squash = 1.0 + 0.05 * cos(beat * 2.0)
			p.spin = 0.38 * sin(beat * 0.5)
			p.body = Vector3(0.03, 0.18 * s, 0.13 * s)
			p.head = Vector3(-0.04, -0.12 * s, -0.17 * s)
			p.arm_l = Vector3(-0.25, 0, 1.45 + 1.0 * s)
			p.arm_r = Vector3(-0.25, 0, -1.45 + 1.0 * s)
			p.leg_l = Vector3(-0.18 * maxf(0.0, s), 0, 0.26 * maxf(0.0, s))
			p.leg_r = Vector3(-0.18 * maxf(0.0, -s), 0, -0.26 * maxf(0.0, -s))
			p.step_l = Vector3(0, 0.10 * maxf(0.0, s), 0)
			p.step_r = Vector3(0, 0.10 * maxf(0.0, -s), 0)
		&"spin":
			var k := minf(1.0, t / 0.75)
			var eased := 1.0 - pow(1.0 - k, 3.0)
			p.spin = TAU * eased
			p.lift = 4.0 * k * (1.0 - k) * 0.55
			p.arm_l = Vector3(0, 0, 2.3)
			p.arm_r = Vector3(0, 0, -2.3)
			p.squash = 1.0 + 0.08 * sin(k * PI)
		&"sad":
			p.squash = 0.965 + 0.008 * sin(t * 2.0)
			p.body = Vector3(0.14, 0, 0.02 * sin(t * 1.4))
			p.head = Vector3(0.36, 0.10 * sin(t * 1.4), 0)
			p.arm_l = Vector3(-0.26, 0, -0.02)
			p.arm_r = Vector3(-0.26, 0, 0.02)
		&"dizzy":
			p.body = Vector3(0.10 * sin(t * 5.0), 0, 0.12 * cos(t * 5.0))
			p.head = Vector3(0.18 * sin(t * 5.0 + 0.6), 0, 0.22 * cos(t * 5.0 + 0.6))
			p.arm_l = Vector3(0.3 * sin(t * 6.0), 0, 0.55)
			p.arm_r = Vector3(-0.3 * sin(t * 6.0), 0, -0.55)
		&"fall":
			p.body = Vector3(-0.35, 0, 0.25 * sin(t * 11.0))
			p.head = Vector3(-0.2, 0, 0.2 * sin(t * 13.0))
			p.arm_l = Vector3(0, 0, 1.9 + 0.7 * sin(t * 23.0))
			p.arm_r = Vector3(0, 0, -1.9 + 0.7 * sin(t * 23.0))
			p.leg_l = Vector3(-0.6 * sin(t * 17.0), 0, 0.2)
			p.leg_r = Vector3(0.6 * sin(t * 17.0), 0, -0.2)
		&"think":
			p.squash = 1.0 + 0.010 * sin(t * 2.4)
			p.body = Vector3(0.02, 0.10, -0.03)
			p.head = Vector3(-0.10, 0.10 + 0.05 * sin(t * 1.3), 0.17)
			p.arm_r = Vector3(-1.95, 0.0, 0.62 + 0.05 * sin(t * 3.0))
			p.arm_l = Vector3(-0.55, 0.0, -0.45)
		&"point":
			p.squash = 1.0 + 0.012 * sin(t * 3.2)
			p.body = Vector3(0, -0.22, 0.05)
			p.head = Vector3(-0.08, 0.18, -0.06 + 0.03 * sin(t * 3.2))
			p.arm_l = Vector3(-0.35, 0, 1.75 + 0.09 * sin(t * 5.0))
			p.arm_r = Vector3(0.0, 0, -0.55)
		&"magic":
			p.squash = 1.0 + 0.012 * sin(t * 3.0)
			p.body = Vector3(0.08, 0.10 * sin(t * 2.4), 0)
			p.head = Vector3(0.06, 0.08 * sin(t * 2.4), 0.05 * sin(t * 1.7))
			p.arm_l = Vector3(-1.45 + 0.22 * sin(t * 4.6), 0, 0.35 + 0.18 * cos(t * 4.6))
			p.arm_r = Vector3(-1.45 + 0.22 * sin(t * 4.6 + PI), 0, -0.35 - 0.18 * cos(t * 4.6 + PI))
		_:
			var breath := sin(t * 2.5 + _phase)
			p.squash = 1.0 + 0.014 * breath
			p.body = Vector3(0.012 * breath, 0.05 * sin(t * 0.9 + _phase), 0.022 * sin(t * 1.25 + _phase))
			p.head = Vector3(-0.02 + 0.025 * sin(t * 2.5 + _phase + 0.7), 0.10 * sin(t * 0.7 + _phase), 0.045 * sin(t * 1.25 + _phase + 0.5))
			p.arm_l = Vector3(0.04 * sin(t * 1.25 + _phase), 0, 0.12 + 0.035 * breath)
			p.arm_r = Vector3(-0.04 * sin(t * 1.25 + _phase), 0, -0.12 - 0.035 * breath)
	return p


func _update_motion(step: float) -> void:
	var current := global_position
	var measured := (current - _last_position) / maxf(step, 0.001)
	_last_position = current
	if measured.length() > 40.0:
		measured = Vector3.ZERO
	var smooth := _velocity.lerp(measured, minf(1.0, step * 14.0))
	var acceleration := (smooth - _velocity) / maxf(step, 0.001)
	_velocity = smooth
	var local := global_basis.orthonormalized().inverse() * Vector3(acceleration.x, 0, acceleration.z)
	# x: öne-arkaya, y: yana salınım.
	var push := Vector2(-local.z, local.x) * 0.012
	push.x += (_pose.lift * 0.6 - _pose.head.x * 0.25)
	push.y += -_pose.body.z * 0.7 - _pose.head.z * 0.5
	_spring_velocity += ((push - _spring) * 190.0 - _spring_velocity * 11.0) * step
	_spring += _spring_velocity * step
	_spring = _spring.limit_length(0.75)


func _apply(p: Pose) -> void:
	var wide := 1.0 / sqrt(maxf(0.2, p.squash))
	rig.scale = Vector3(wide, p.squash, wide)
	rig.position.y = p.lift
	rig.rotation.y = p.spin
	_pose_part("Body", p.body)
	_pose_part("Head", p.head)
	_pose_part("ArmL", p.arm_l)
	_pose_part("ArmR", p.arm_r)
	# Ayaklar yerde kalsın diye gövde eğimi bacaklardan geri alınır.
	var counter := Vector3(-p.body.x, 0, -p.body.z)
	_pose_part("LegL", p.leg_l + counter, p.step_l)
	_pose_part("LegR", p.leg_r + counter, p.step_r)
	if _parts.has("Crown"):
		_parts.Crown.rotation = Vector3(_spring.x, 0, _spring.y)
	if _parts.has("Cape"):
		var back := clampf(_velocity.length() * 0.10, 0.0, 0.75)
		_parts.Cape.rotation = Vector3(back + absf(_spring.x) * 0.25 + p.lift * 0.5, 0, _spring.y * 0.35)


func _pose_part(part: String, angles: Vector3, offset: Vector3 = Vector3.ZERO) -> void:
	if not _parts.has(part):
		return
	var node: Node3D = _parts[part]
	node.rotation = angles
	node.position = _rest[part] + offset


func _update_face(step: float) -> void:
	_next_blink -= step
	if _next_blink <= 0.0:
		_next_blink = randf_range(1.8, 4.6)
		_blink = 1.0
	_blink = maxf(0.0, _blink - step * 7.5)
	var blink_value := sin(clampf(_blink, 0.0, 1.0) * PI)
	_next_look -= step
	if _next_look <= 0.0:
		_next_look = randf_range(1.4, 3.6)
		_look_target = Vector2(randf_range(-0.8, 0.8), randf_range(-0.4, 0.5)) if randf() < 0.6 else Vector2.ZERO
	_look = _look.lerp(_look_target, minf(1.0, step * 9.0))
	if _mood_left > 0.0:
		_mood_left -= step
		if _mood_left <= 0.0:
			_mood = "normal"
	var weight := minf(1.0, step * 12.0)
	for key in _mood_values:
		_mood_values[key] = lerpf(_mood_values[key], 1.0 if key == _mood else 0.0, weight)
	var smile_target := 0.6
	match _mood:
		"happy":
			smile_target = 1.0
		"sad", "dizzy":
			smile_target = -0.75
	_smile = lerpf(_smile, smile_target, weight)
	_talk_left = maxf(0.0, _talk_left - step)
	var open := absf(sin(_time * 11.0)) * 0.75 + 0.1 if _talk_left > 0.0 else 0.0
	open = maxf(open, _mood_values.wow * 0.8)
	open = maxf(open, _mood_values.happy * 0.85)
	if _face != null:
		_face.set_shader_parameter("blink", blink_value * (1.0 - _mood_values.happy))
		_face.set_shader_parameter("look", _look)
		for key in _mood_values:
			_face.set_shader_parameter(key, _mood_values[key])
		_face.set_shader_parameter("smile", _smile)
		_face.set_shader_parameter("mouth_open", open)
	elif _parts.has("EyesOpen"):
		var laughing: bool = _mood_values.happy > 0.5 or _mood == "normal" and fposmod(_time, 7.0) > 4.6
		_parts.EyesOpen.visible = not laughing
		_parts.EyesHappy.visible = laughing
		_parts.EyesOpen.scale = Vector3(1, maxf(0.08, 1.0 - blink_value), 1)
		_parts.EyesOpen.position = _rest.EyesOpen + Vector3(_look.x * 0.016, _look.y * 0.012, 0)
		_parts.Mouth.scale = Vector3(1.0 + 0.12 * open, 0.55 + 0.75 * maxf(open, 0.35 if laughing else 0.12), 1)
