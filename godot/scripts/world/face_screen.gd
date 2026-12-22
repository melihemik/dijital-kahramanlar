class_name FaceScreen
extends RefCounted
## Ekran yüzün ifadesi: göz kırpma, bakış, ruh hâli ve konuşma.
## Malzeme verilirse her karede gölgelendiriciye yazılır (shaders/face_screen.gdshader).

var material: ShaderMaterial
var blink := 0.0
var look := Vector2.ZERO
var open := 0.0
var smile := 0.6
var current := "normal"
var values := {"happy": 0.0, "sad": 0.0, "wow": 0.0, "dizzy": 0.0}

var _time := randf() * 5.0
var _left := -1.0
var _talk := 0.0
var _next_blink := 1.6
var _next_look := 2.0
var _target := Vector2.ZERO


## Yüz örgüsüne kendi malzemesini takar. colors: screen, glow, cheek; frame: yüzün en/boy oranı.
static func dress(mesh: MeshInstance3D, colors: Dictionary) -> FaceScreen:
	var face := FaceScreen.new()
	face.material = Assets.material("face").duplicate() as ShaderMaterial
	face.material.set_shader_parameter("screen_color", colors.screen)
	face.material.set_shader_parameter("glow_color", colors.glow)
	face.material.set_shader_parameter("cheek_color", colors.cheek)
	face.material.set_shader_parameter("eye_round", float(colors.get("round", 0.0)))
	face.material.set_shader_parameter("frame", colors.get("frame", Vector2(1.455, 1.0)))
	mesh.set_surface_override_material(0, face.material)
	return face


## normal, happy, sad, wow, dizzy. Süre verilirse sonunda normale döner.
func mood(mood_name: String, seconds: float = -1.0) -> void:
	current = mood_name
	_left = seconds


func talk(seconds: float) -> void:
	_talk = seconds


func look_to(direction: Vector2) -> void:
	_target = direction.limit_length(1.0)
	_next_look = 1.6


func update(step: float) -> void:
	_time += step
	_next_blink -= step
	if _next_blink <= 0.0:
		_next_blink = randf_range(1.8, 4.6)
		blink = 1.0
	blink = maxf(0.0, blink - step * 7.5)
	_next_look -= step
	if _next_look <= 0.0:
		_next_look = randf_range(1.4, 3.6)
		_target = Vector2(randf_range(-0.8, 0.8), randf_range(-0.4, 0.5)) if randf() < 0.6 else Vector2.ZERO
	look = look.lerp(_target, minf(1.0, step * 9.0))
	if _left > 0.0:
		_left -= step
		if _left <= 0.0:
			current = "normal"
	var weight := minf(1.0, step * 12.0)
	for key: String in values:
		values[key] = lerpf(values[key], 1.0 if key == current else 0.0, weight)
	var smile_target := 0.6
	match current:
		"happy":
			smile_target = 1.0
		"sad", "dizzy":
			smile_target = -0.75
	smile = lerpf(smile, smile_target, weight)
	_talk = maxf(0.0, _talk - step)
	open = absf(sin(_time * 11.0)) * 0.75 + 0.1 if _talk > 0.0 else 0.0
	open = maxf(open, maxf(float(values.wow) * 0.8, float(values.happy) * 0.85))
	if material == null:
		return
	material.set_shader_parameter("blink", closed() * (1.0 - float(values.happy)))
	material.set_shader_parameter("look", look)
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	material.set_shader_parameter("smile", smile)
	material.set_shader_parameter("mouth_open", open)


## Göz kapağının ne kadar kapalı olduğu (0..1).
func closed() -> float:
	return sin(clampf(blink, 0.0, 1.0) * PI)
