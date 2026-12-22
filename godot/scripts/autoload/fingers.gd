extends Node
## Birçok parmağı tek parmağa indirir. Küçük çocuk tableti tutarken öteki elinin parmağı da ekrana
## değer. Godot fare olaylarını yalnız ilk değen parmaktan ürettiği için o sırada gezegen dönmez,
## albüm kaymaz; sürükleme oyunlarında da duran parmağın titremesi kaydırma sanılır.
## Burada sıra, en son basan ya da gerçekten kıpırdayan parmağındır; duran parmak yok sayılır.
## Sonuç fare olayları olarak yayılır. Düğmeler bunu değil, dokunuşların kendisini dinler.

## Sırası geçen parmak buraya taşınıp kaldırılır; ekranlar bunu "vazgeçildi" diye anlar.
const GONE := Vector2(-9999, -9999)
## Duran bir parmağın sırayı alması için gitmesi gereken yol.
const WAKE := 60.0
## Bundan küçük kıpırtılar, duran parmağın titremesidir.
const TREMBLE := 24.0
## Kayan parmak, son hareketinden sonra bu süre boyunca sırayı başkasına vermez.
const BUSY := 0.35

## Sırası olan parmağın numarası; ekranda parmak yoksa -1.
var lead := -1

var _rest := {}
var _still := INF


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.emulate_mouse_from_touch = false


func _process(delta: float) -> void:
	_still += delta


func _notification(what: int) -> void:
	# Uygulama arkaya gidince parmakların kalktığı haber verilmez.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_leave()
		_rest.clear()


static func is_gone(at: Vector2) -> bool:
	return at.x < -1000.0


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_down(event.index, event.position)
		else:
			_up(event.index, event.position, event.canceled)
	elif event is InputEventScreenDrag:
		_slide(event.index, event.position, event.relative)


func _down(index: int, at: Vector2) -> void:
	_rest[index] = at
	if lead >= 0 and lead != index and _still < BUSY:
		return
	_leave()
	_take(index, at)


func _up(index: int, at: Vector2, canceled: bool) -> void:
	_rest.erase(index)
	if index != lead:
		return
	if canceled:
		_leave()
		return
	lead = -1
	_button(at, false)


func _slide(index: int, at: Vector2, by: Vector2) -> void:
	if not _rest.has(index):
		_rest[index] = at
	var from: Vector2 = _rest[index]
	var far := at.distance_to(from)
	if index == lead:
		if far > TREMBLE:
			_rest[index] = at
			_still = 0.0
		_motion(at, by)
	elif far > WAKE and (lead < 0 or _still > BUSY):
		_leave()
		_take(index, from)
		_rest[index] = at
		_still = 0.0
		_motion(at, at - from)


func _take(index: int, at: Vector2) -> void:
	lead = index
	_still = INF
	_button(at, true)


## Sıradaki parmak hiçbir şeye dokunmadan ve bir şeyi savurmadan bırakır.
func _leave() -> void:
	if lead < 0:
		return
	lead = -1
	_motion(GONE, Vector2.ZERO)
	_button(GONE, false)


func _button(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	_send(event, at)


func _motion(at: Vector2, by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.relative = get_window().get_final_transform().basis_xform(by)
	_send(event, at)


func _send(event: InputEventMouse, at: Vector2) -> void:
	event.device = InputEvent.DEVICE_ID_EMULATION
	event.position = get_window().get_final_transform() * at
	event.global_position = event.position
	Input.parse_input_event(event)
