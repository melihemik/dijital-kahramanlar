class_name CameraRig
extends Camera3D
## Bakış noktası olan kamera: yumuşak geçiş, sarsıntı, hafif salınım.
## Geniş ya da dar ekranda oyun alanının tamamı görünür kalır.

const WIDE := 16.0 / 9.0

var eye := Vector3(0, 4, 10)
var target := Vector3.ZERO
var base_fov := 40.0
## Kameranın kendi kendine süzülme miktarı (sahne canlı dursun diye).
var sway := 0.0

var _time := 0.0
var _shake := 0.0
var _shake_fade := 3.0
var _tween: Tween


func _ready() -> void:
	current = true
	near = 0.1
	far = 400.0
	get_viewport().size_changed.connect(_fit)
	_fit()
	_apply()


func place(new_eye: Vector3, new_target: Vector3, new_fov: float = -1.0) -> void:
	if _tween != null:
		_tween.kill()
	eye = new_eye
	target = new_target
	if new_fov > 0.0:
		base_fov = new_fov
		_fit()
	_apply()


func glide(new_eye: Vector3, new_target: Vector3, seconds: float, new_fov: float = -1.0, trans: Tween.TransitionType = Tween.TRANS_SINE) -> Tween:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "eye", new_eye, seconds).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "target", new_target, seconds).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	if new_fov > 0.0:
		_tween.tween_method(_set_fov, base_fov, new_fov, seconds).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	return _tween


func shake(strength: float = 0.25, seconds: float = 0.35) -> void:
	_shake = maxf(_shake, strength)
	_shake_fade = _shake / maxf(seconds, 0.05)


func _set_fov(value: float) -> void:
	base_fov = value
	_fit()


func _fit() -> void:
	if not is_inside_tree():
		return
	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y, 1.0)
	if aspect >= WIDE:
		keep_aspect = Camera3D.KEEP_HEIGHT
		fov = base_fov
	else:
		keep_aspect = Camera3D.KEEP_WIDTH
		fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(base_fov) * 0.5) * WIDE))


func _process(delta: float) -> void:
	_time += delta
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - _shake_fade * delta)
	_apply()


func _apply() -> void:
	if not is_inside_tree():
		return
	var offset := Vector3.ZERO
	if sway > 0.0:
		offset = Vector3(sin(_time * 0.42), sin(_time * 0.31 + 1.0) * 0.5, cos(_time * 0.37) * 0.4) * sway
	var from := eye + offset
	var up := Vector3.UP if absf((target - from).normalized().y) < 0.995 else Vector3.FORWARD
	look_at_from_position(from, target, up)
	if _shake > 0.0:
		translate_object_local(Vector3(sin(_time * 61.0), sin(_time * 73.0 + 2.0), 0) * _shake * 0.5)
		rotate_object_local(Vector3.BACK, sin(_time * 53.0) * _shake * 0.04)


## Dünya noktasının ekrandaki yeri (arayüz koordinatı).
func to_screen(point: Vector3) -> Vector2:
	return unproject_position(point)


## Ekrandaki noktadan çıkan ışının yatay düzlemle kesişimi (yoksa null).
func on_ground(screen_point: Vector2, height: float = 0.0) -> Variant:
	return Plane(Vector3.UP, height).intersects_ray(project_ray_origin(screen_point), project_ray_normal(screen_point))


## Ekrandaki noktadan çıkan ışının, kameraya bakan dik düzlemle (z = depth) kesişimi.
func on_wall(screen_point: Vector2, depth: float = 0.0) -> Vector3:
	var from := project_ray_origin(screen_point)
	var way := project_ray_normal(screen_point)
	return from + way * ((depth - from.z) / way.z)
