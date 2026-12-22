class_name TeamBadge
extends Control
## Takım rozeti: kahramanın yüzü, takım adı ve sayarak artan puan.

const SIZE := Vector2(372, 104)

var group_key := "A"
var active := false

var _panel: ToyPanel
var _avatar: TextureRect
var _ring: ToyPanel
var _score: Label
var _shown := 0.0
var _target := 0
var _count_tween: Tween
var _face_left := 0.0


static func create(key: String, value: int) -> TeamBadge:
	var badge := TeamBadge.new()
	badge.group_key = key
	badge._target = value
	badge._shown = value
	return badge


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var mirrored := group_key == "B"
	pivot_offset = Vector2(SIZE.x if mirrored else 0.0, 0.0)
	_panel = ToyPanel.create(Pal.team_paint(group_key), {"radius": 46.0, "depth": 9.0, "border": 5.0, "shadow": 16.0, "gloss": 0.28})
	_panel.position = Vector2(0 if mirrored else 34, 12)
	_panel.size = Vector2(SIZE.x - 34, 82)
	add_child(_panel)
	var team_name := GameInfo.upper(Game.group_name(group_key))
	var letters := clampf(floorf(34.0 * 124.0 / maxf(1.0, Toy.widest_line(team_name, 34))), 18.0, 34.0)
	var name_label := Toy.label(team_name, letters, Color.WHITE)
	name_label.label_settings.outline_color = Pal.team(group_key, "deep")
	name_label.label_settings.outline_size = 7
	name_label.position = Vector2(24 if mirrored else 122, 12)
	name_label.size = Vector2(130, 72)
	add_child(name_label)
	var well := ToyPanel.create("cream", {"radius": 30.0, "depth": 0.0, "border": 0.0, "shadow": 0.0, "gloss": 0.0})
	well.position = Vector2(150 if mirrored else 250, 24)
	well.size = Vector2(106, 50)
	well.shadow = 0.0
	add_child(well)
	well.param("shadow_color", Color(0, 0, 0, 0))
	well.param("top_color", Pal.team(group_key, "deep"))
	well.param("bottom_color", Pal.team(group_key, "dark"))
	_score = Toy.title(str(_target), 46, Pal.GOLD.lightened(0.35), Pal.team(group_key, "deep"), 0.2)
	_score.position = Vector2(150 if mirrored else 250, 12)
	_score.size = Vector2(106, 74)
	_score.pivot_offset = _score.size * 0.5
	add_child(_score)
	_ring = ToyPanel.create("white", {"radius": 56.0, "depth": 0.0, "border": 6.0, "shadow": 12.0, "gloss": 0.0})
	_ring.position = Vector2(SIZE.x - 108 if mirrored else 0.0, -4)
	_ring.size = Vector2(108, 108)
	add_child(_ring)
	_ring.param("top_color", Pal.team(group_key, "light"))
	_ring.param("bottom_color", Pal.team(group_key, "main"))
	_avatar = Toy.icon(_face_name("") , 104)
	_avatar.position = _ring.position + Vector2(2, -5)
	_avatar.size = Vector2(104, 104)
	add_child(_avatar)
	set_active(active, true)


func _face_name(mood: String) -> String:
	return "avatar_%s%s" % [group_key.to_lower(), mood]


## Sırası gelen takımın rozeti büyür ve parlar.
func set_active(value: bool, instant: bool = false) -> void:
	active = value
	if _panel == null:
		return
	var target_scale := Vector2.ONE * (1.0 if value else 0.8)
	var target_tone := Color.WHITE if value else Color(0.86, 0.84, 0.95, 0.92)
	_panel.param("glow_color", Color(1.0, 0.96, 0.62, 0.75 if value else 0.0))
	if instant:
		scale = target_scale
		modulate = target_tone
		return
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", target_scale, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate", target_tone, 0.3)


func set_score(value: int) -> void:
	var gain := value - _target
	_target = value
	if gain == 0:
		return
	if _count_tween != null:
		_count_tween.kill()
	_count_tween = create_tween()
	_count_tween.tween_method(func(shown: float) -> void:
		_shown = shown
		_score.text = str(roundi(shown))
	, _shown, float(value), clampf(absf(gain) * 0.02, 0.15, 0.6))
	Toy.bump(_score, 1.45 if gain > 0 else 0.7)
	if absi(gain) >= 5:
		_avatar.texture = Toy.icon_texture(_face_name("_happy" if gain > 0 else "_sad"))
		_face_left = 1.3
		set_process(true)
		Toy.bump(_avatar, 1.16)


func _process(delta: float) -> void:
	if _face_left > 0.0:
		_face_left -= delta
		if _face_left <= 0.0:
			_avatar.texture = Toy.icon_texture(_face_name(""))


## Uçan puanların varacağı nokta (ekran koordinatı).
func score_point() -> Vector2:
	return get_global_transform() * (_score.position + _score.size * 0.5)
