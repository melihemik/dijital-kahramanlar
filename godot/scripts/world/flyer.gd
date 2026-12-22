class_name Flyer
extends Node3D
## Kanat çırparak daireler çizen kuş/kelebek.

var model: Node3D
var center := Vector3.ZERO
var radius := 3.0
var speed := 0.5
var size := 1.0
var flap := 9.0

var _left: Node3D
var _right: Node3D
var _time := 0.0


static func create(model_name: String, middle: Vector3, circle: float, pace: float, scale_factor: float = 1.0) -> Flyer:
	var node := Flyer.new()
	node.center = middle
	node.radius = circle
	node.speed = pace
	node.size = scale_factor
	node.flap = 17.0 if model_name == "butterfly" else 8.5
	node.model = Assets.model(model_name)
	node.model.scale = Vector3.ONE * scale_factor
	node.add_child(node.model)
	node._left = node.model.find_child("WingL", true, false) as Node3D
	node._right = node.model.find_child("WingR", true, false) as Node3D
	node._time = randf() * 20.0
	return node


func _process(delta: float) -> void:
	_time += delta
	var a := _time * speed
	var next := center + Vector3(cos(a) * radius, sin(_time * 1.3) * 0.35 * size, sin(a * 1.0 + 0.4 * sin(a)) * radius * 0.7)
	var ahead := center + Vector3(cos(a + 0.05) * radius, sin(_time * 1.3 + 0.06) * 0.35 * size, sin((a + 0.05) + 0.4 * sin(a + 0.05)) * radius * 0.7)
	position = next
	var direction := ahead - next
	if direction.length() > 0.0001:
		rotation.y = atan2(direction.x, direction.z)
		rotation.z = 0.25
	var beat := sin(_time * flap) * 0.75 + 0.15
	if _left != null:
		_left.rotation.z = beat
	if _right != null:
		_right.rotation.z = -beat
