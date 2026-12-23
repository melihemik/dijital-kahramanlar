class_name Joystick
extends Control
## Sol alt köşedeki yönlendirme kolu (Solucan, Virüs Avı). Topuz parmağı izler, bırakınca ortaya döner.
## Dokunuşları kendisi dinler; ekranı tutan öteki parmak kolu etkilemez, kola en son basan parmak yönetir.

const SIDE := 350.0
const KNOB := 176.0
## Topuzun merkezden en çok uzaklaştığı yol
const REACH := 104.0
## Parmak kolun tam üstüne basmasa da bu kadar yakınsa kolu tutmuş sayılır.
const GRAB := 290.0
const DEAD := 0.2

## Kolun yönü ve gücü (uzunluğu 0..1); ölü bölgede sıfırdır.
var value := Vector2.ZERO
var held := false
## Öğreticide kol kendi kendine oynar, dokunuş dinlemez.
var demo := false

var _finger := -1
var _pull := Vector2.ZERO
var _shown := Vector2.ZERO
var _knob: ToyPanel
var _time := 0.0


static func create(is_demo: bool = false) -> Joystick:
	var stick := Joystick.new()
	stick.demo = is_demo
	stick.name = "Joystick"
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.custom_minimum_size = Vector2(SIDE, SIDE)
	stick.size = stick.custom_minimum_size
	stick.pivot_offset = stick.size * 0.5
	stick._knob = ToyPanel.create("orange", {"radius": KNOB * 0.5, "depth": 14.0, "border": 7.0, "gloss": 0.4, "shadow": 16.0})
	stick._knob.size = Vector2(KNOB, KNOB)
	stick.add_child(stick._knob)
	stick._place()
	return stick


## Güvenli alanın sol alt köşesine yerleştirir.
func in_corner(parent: Control) -> Joystick:
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(self)
	parent.add_child(Safe.fit(area))
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = 2
	offset_top = -SIDE - 2
	offset_right = 2 + SIDE
	offset_bottom = -2
	return self


func middle() -> Vector2:
	return get_global_transform_with_canvas() * (size * 0.5)


## Kolu verilen yöne iter (öğretici ve denemeler için de kullanılır).
func push(way: Vector2) -> void:
	_pull = way.limit_length(1.0)
	value = _pull if _pull.length() > DEAD else Vector2.ZERO


## Yardım elinin gösterdiği nokta: ortadan verilen yöne doğru gidip gelir.
func hint(way: Vector2) -> Vector2:
	return middle() + way.normalized() * REACH * smoothstep(0.1, 0.7, fmod(_time * 0.7, 1.0))


func let_go() -> void:
	_finger = -1
	held = false
	push(Vector2.ZERO)


func _input(event: InputEvent) -> void:
	if demo or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_slide(event.index, event.position)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_touch(99, event.position, event.pressed)
		elif event is InputEventMouseMotion:
			_slide(99, event.position)


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	if pressed:
		if at.distance_to(middle()) > GRAB:
			return
		_finger = index
		held = true
		Sound.buzz(12)
		_slide(index, at)
	elif index == _finger:
		let_go()


func _slide(index: int, at: Vector2) -> void:
	if held and index == _finger:
		push((at - middle()) / REACH)


func _notification(what: int) -> void:
	# Oyun durunca ya da uygulama arkaya gidince parmağın kalktığı duyulmaz.
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and held:
		let_go()


func _process(delta: float) -> void:
	_time += delta
	_shown = _shown.lerp(_pull, 1.0 - exp(-delta * (30.0 if held or demo else 16.0)))
	_place()
	queue_redraw()


func _place() -> void:
	_knob.position = size * 0.5 + _shown * REACH - Vector2(KNOB, KNOB) * 0.5


func _draw() -> void:
	var center := size * 0.5
	var r := SIDE * 0.5
	draw_circle(center + Vector2(0, 8), r, Color(0.1, 0.05, 0.25, 0.25), true, -1.0, true)
	draw_circle(center, r, Color.WHITE, true, -1.0, true)
	draw_circle(center, r * 0.955, Pal.INK, true, -1.0, true)
	draw_circle(center, r * 0.86, Color("#4a3a9c"), true, -1.0, true)
	draw_circle(center, r * 0.62, Color("#3a2c85"), true, -1.0, true)
	# Dört ok: itilen yöndeki parlar.
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var lit := smoothstep(0.3, 0.8, _shown.dot(way))
		var idle := 0.0 if held or demo else 0.10 + 0.10 * sin(_time * 3.0)
		var tip := center + way * r * (0.80 + 0.03 * lit)
		var side := way.orthogonal() * 22.0
		var back := way * 25.0
		draw_colored_polygon(PackedVector2Array([tip, tip - back + side, tip - back - side]), Color("#b9aef5").lerp(Color("#ffd93b"), clampf(lit + idle, 0.0, 1.0)))
