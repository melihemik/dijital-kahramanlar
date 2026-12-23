class_name Friend
extends Node3D
## Hayvan arkadaş: tek modelden kulak, renk ve aksesuar seçilerek kurulur.

const EARS := ["Cat", "Bear", "Bunny", "Dog", "Frog", "Chick"]
const WEARS := ["Glasses", "Bow", "Tie", "Scarf", "Beanie"]
const BLEND_TIME := 0.2
## Kurbağanın gözleri tepesindedir: fiyonk gözü kapatmasın diye gözün üstüne konur.
const FROG_BOW := Vector3(0.08, 0.185, -0.12)

## ears, fur, shirt, wear ("" olabilir), wear_color
var look := {}
var anim := "idle"

var _rig: Node3D
var _parts := {}
var _rest := {}
var _time := 0.0
var _squash := 0.0
## Görünen duruş: gövde yüksekliği, baş eğimi (öne, yana), kollar (öne, yana), bacak. Hareket değişince yumuşakça geçilir.
var _shown := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _from := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _blend := 1.0
var _last := ""


static func create(features: Dictionary) -> Friend:
	var friend := Friend.new()
	friend.look = features.duplicate()
	friend._build()
	return friend


func _build() -> void:
	_rig = Assets.model("friend")
	add_child(_rig)
	_time = randf() * 6.0
	for part: String in ["Shirt", "ArmL", "ArmR", "LegL", "LegR", "Head", "Eyes", "HandL", "HandR", "Face", "Bow", "Tuft"]:
		var node := _rig.find_child(part, true, false) as Node3D
		_parts[part] = node
		_rest[part] = node.position
	dress(look)


func dress(features: Dictionary) -> void:
	look = features.duplicate()
	var fur: Color = look.fur
	for part: String in ["Head", "HandL", "HandR", "LegL", "LegR"]:
		_paint(part, fur)
	for part: String in ["Shirt", "ArmL", "ArmR"]:
		_paint(part, look.shirt)
	for ear: String in EARS:
		var node := _rig.find_child("Ears" + ear, true, false) as MeshInstance3D
		node.visible = ear == look.ears
		if ear != "Chick":
			_paint("Ears" + ear, fur)
	for wear: String in WEARS:
		var node := _rig.find_child(wear, true, false) as MeshInstance3D
		node.visible = wear == String(look.get("wear", ""))
		_paint(wear, look.get("wear_color", Color.WHITE))
	(_parts.Eyes as Node3D).visible = look.ears != "Frog"
	(_parts.Bow as Node3D).position = _rest.Bow + (FROG_BOW if look.ears == "Frog" else Vector3.ZERO)
	# Civcivin tepe tüyü bereye sığmaz.
	(_parts.Tuft as Node3D).visible = String(look.get("wear", "")) != "Beanie"


func _paint(part: String, color: Color) -> void:
	var mesh := _rig.find_child(part, true, false) as MeshInstance3D
	for i in mesh.mesh.get_surface_count():
		mesh.set_surface_override_material(i, Assets.tinted("satin", color))


func bounce() -> void:
	_squash = 1.0


## Fotoğraf için donar: hareketin verilen anındaki duruşta kalır (sahne ağacındayken çağrılır).
func pose(motion: String, moment: float = 0.4) -> void:
	anim = motion
	_last = motion
	_blend = 1.0
	_time = 0.0
	_squash = 0.0
	_process(moment)
	set_process(false)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_squash = maxf(0.0, _squash - delta * 2.4)
	var t := _time
	var body := 0.0
	var arm_l := 0.0
	var arm_r := 0.0
	var leg := 0.0
	var tilt := sin(t * 1.4) * 0.04
	match anim:
		"walk":
			leg = sin(t * 9.0) * 0.6
			arm_l = -leg * 0.8
			arm_r = leg * 0.8
			body = absf(sin(t * 9.0)) * 0.06
			tilt = sin(t * 9.0) * 0.05
		"wave":
			arm_r = 2.6 + sin(t * 11.0) * 0.35
			tilt = 0.08
			body = absf(sin(t * 5.0)) * 0.03
		"cheer":
			arm_l = 2.7 + sin(t * 12.0) * 0.25
			arm_r = 2.7 - sin(t * 12.0) * 0.25
			body = absf(sin(t * 7.0)) * 0.24
		"sad":
			tilt = 0.0
			body = -0.02
		_:
			body = sin(t * 2.0) * 0.012
	if anim != _last:
		_from = _shown.duplicate()
		_blend = 1.0 if _last == "" else 0.0
		_last = anim
	_blend = minf(1.0, _blend + delta / BLEND_TIME)
	# Yürürken kollar öne arkaya sallanır, öteki hareketlerde yana açılarak kalkar.
	var walking := anim == "walk"
	var goal := [
		body, 0.28 if anim == "sad" else 0.0, tilt,
		arm_l if walking else 0.0, 0.0 if walking else arm_l,
		arm_r if walking else 0.0, 0.0 if walking else -arm_r, leg,
	]
	for i in goal.size():
		_shown[i] = lerpf(_from[i], goal[i], smoothstep(0.0, 1.0, _blend))
	var shirt := _parts.Shirt as Node3D
	shirt.position = _rest.Shirt + Vector3(0, _shown[0], 0)
	var pinch := sin(_squash * PI * 3.0) * 0.14 * _squash
	shirt.scale = Vector3(1.0 + pinch, 1.0 - pinch, 1.0 + pinch)
	(_parts.Head as Node3D).rotation = Vector3(_shown[1], 0.0, _shown[2])
	(_parts.ArmL as Node3D).rotation = Vector3(_shown[3], 0, _shown[4])
	(_parts.ArmR as Node3D).rotation = Vector3(_shown[5], 0, _shown[6])
	(_parts.LegL as Node3D).rotation.x = _shown[7]
	(_parts.LegR as Node3D).rotation.x = -_shown[7]
	var blink := 0.12 if fmod(t, 3.4) < 0.13 else 1.0
	(_parts.Eyes as Node3D).scale.y = blink
