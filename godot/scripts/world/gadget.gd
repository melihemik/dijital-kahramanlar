class_name Gadget
extends Node3D
## Yüzü olan cihazlar: tablet, telefon, dizüstü, oyun konsolu, saat.

const KINDS := {
	"pal_tablet": {"screen": Color("#0d2b36"), "glow": Color("#8dfbe4"), "cheek": Color("#ff8fb0"), "frame": Vector2(1.395, 1.0), "hold": 0.86},
	"pal_phone": {"screen": Color("#31102b"), "glow": Color("#ffd0ec"), "cheek": Color("#ff7aa0"), "round": 1.0, "frame": Vector2(0.94, 1.64), "hold": 1.02},
	"pal_laptop": {"screen": Color("#1b1140"), "glow": Color("#c9b8ff"), "cheek": Color("#ff8fc4"), "frame": Vector2(1.68, 1.0), "hold": 1.02},
	"pal_console": {"screen": Color("#33200a"), "glow": Color("#ffe27a"), "cheek": Color("#ff8a5c"), "round": 1.0, "frame": Vector2(1.36, 1.02), "hold": 0.80},
	"pal_watch": {"screen": Color("#0c1c44"), "glow": Color("#8fd8ff"), "cheek": Color("#ff8fb0"), "frame": Vector2(1.08, 1.08), "hold": 0.98},
}

const BLEND_TIME := 0.2

var kind := "pal_tablet"
## idle, sick, happy, walk
var anim := "idle"
var face: FaceScreen
var rig: Node3D

var _parts := {}
var _rest := {}
var _time := randf() * 6.0
var _hop := 0.0
## Görünen duruş: gövde yüksekliği, yana eğim, kol, bacak. Hareket değişince eskisinden yumuşakça geçilir.
var _shown := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _from := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _blend := 1.0
var _last := ""


static func create(model_name: String) -> Gadget:
	var node := Gadget.new()
	node.kind = model_name
	node.rig = Assets.model(model_name)
	node.add_child(node.rig)
	for part: String in ["Body", "ArmL", "ArmR", "LegL", "LegR", "Face"]:
		var piece := node.rig.find_child(part, true, false) as Node3D
		node._parts[part] = piece
		node._rest[part] = piece.position
	node.face = FaceScreen.dress(node._parts.Face as MeshInstance3D, KINDS[model_name])
	return node


## Ekranın ortası (dünya koordinatı).
func middle() -> Vector3:
	return to_global(Vector3(0, float(KINDS[kind].hold), 0.12))


func mood(mood_name: String, seconds: float = -1.0) -> void:
	face.mood(mood_name, seconds)


func hop() -> void:
	_hop = 1.0


## Fotoğraf için donar.
func pose(motion: String, moment: float = 0.4) -> void:
	anim = motion
	_last = motion
	_blend = 1.0
	_time = moment
	_process(0.0)
	set_process(false)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var step := minf(delta, 0.05)
	_time += step
	face.update(step)
	_hop = maxf(0.0, _hop - step * 2.2)
	var body := _parts.Body as Node3D
	var lift := sin(_time * 2.1) * 0.015
	var lean := sin(_time * 1.3) * 0.02
	var arm := sin(_time * 2.1) * 0.06
	var leg := 0.0
	match anim:
		"sick":
			lean = sin(_time * 2.4) * 0.07 + sin(_time * 31.0) * 0.006
			arm = -0.12
		"happy":
			lift = absf(sin(_time * 6.4)) * 0.17
			lean = sin(_time * 6.4) * 0.09
			arm = 1.9 + sin(_time * 13.0) * 0.3
		"walk":
			leg = sin(_time * 10.0) * 0.6
			lift = absf(sin(_time * 10.0)) * 0.05
			arm = sin(_time * 10.0) * 0.3
	if anim != _last:
		_from = _shown.duplicate()
		_blend = 1.0 if _last == "" else 0.0
		_last = anim
	_blend = minf(1.0, _blend + step / BLEND_TIME)
	var goal := [lift, lean, arm, leg]
	for i in goal.size():
		_shown[i] = lerpf(_from[i], goal[i], smoothstep(0.0, 1.0, _blend))
	body.position = _rest.Body + Vector3(0, _shown[0] + sin(clampf(_hop, 0.0, 1.0) * PI) * 0.35, 0)
	body.rotation.z = _shown[1]
	(_parts.ArmL as Node3D).rotation.z = _shown[2]
	(_parts.ArmR as Node3D).rotation.z = -_shown[2]
	(_parts.LegL as Node3D).rotation.x = _shown[3]
	(_parts.LegR as Node3D).rotation.x = -_shown[3]
