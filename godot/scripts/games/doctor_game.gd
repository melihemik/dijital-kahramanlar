class_name DoctorGame
extends Level
## Tablet Doktoru: hasta cihazlar sırayla sedyeye çıkar ve derdini söyler. Çocuk doğru aleti
## seçer, sonra küçük bir hareketle iyileştirir: siler, şarja takar, virüslere dokunur,
## serinletir, bantlar ya da çarkı çevirip günceller.

## low: alet modelinin en alt noktası (tezgâhta gömülmesin diye).
const CARES := {
	"dirt": {"tool": "cloth", "words": "Ekranım kirlendi!", "act": "Ekranı ov!", "size": 1.0, "low": -0.5},
	"power": {"tool": "plug", "words": "Pilim bitti!", "act": "Fişi tak!", "size": 0.98, "low": -0.6},
	"virus": {"tool": "shield", "words": "İçime virüs girdi!", "act": "Virüslere dokun!", "size": 1.05, "low": -0.5},
	"heat": {"tool": "fan", "words": "Çok ısındım!", "act": "Basılı tut!", "size": 0.98, "low": -0.62},
	"crack": {"tool": "bandage", "words": "Ah, düştüm!", "act": "Yaralara dokun!", "size": 1.1, "low": -0.42},
	"update": {"tool": "gear", "words": "Güncelleme zamanı!", "act": "Çarkı çevir!", "size": 1.05, "low": -0.52},
}
## Zorluğa göre üç hastanın dert sayısı.
const PLAN := [[1, 1, 2], [1, 2, 2], [2, 2, 2], [2, 2, 3], [2, 3, 3]]
const TOOL_COUNT := [3, 3, 4, 4, 5]
const BED := Vector3(0.7, 0, -0.4)
const BED_TOP := 0.80
const SIZE := 1.62
const COUNTER_Z := 3.6
const COUNTER_Y := 0.56
const VIRUSES := ["virus_chase", "virus_patrol", "virus_corner", "virus_ambush"]
const GERM_SIZE := 0.46

class Tool:
	var id := ""
	var node: Node3D
	var pad: Node3D
	var home := Vector3.ZERO
	var shake := 0.0
	var pulse := 0.0
	var size := 1.0

class Germ:
	var node: Node3D
	var angle := 0.0
	var speed := 1.0
	var far := 1.0
	var gone := false


## "arrive", "choose", "act", "cured", "over"
var _phase := "arrive"
var _patients: Array[Gadget] = []
var _patient: Gadget
var _index := -1
var _todo: Array[String] = []
var _shuffled_cares: Array = []
var _plan: Array = []
var _care := ""
## Aletlerin altındaki yuvarlak altlık (hepsi aynı ağı kullanır).
var _pad_mesh: ArrayMesh
var _tools: Array[Tool] = []
var _tool: Tool
var _tries := 0
var _mess: Node3D
var _spots: Array[Dictionary] = []
var _germs: Array[Germ] = []
var _heat := 0.0
var _charge := 0.0
var _turned := 0.0
var _last_angle := 0.0
var _holding := false
var _finger := Vector2.ZERO
var _last_wall := Vector3.ZERO
var _rub := 0.0
var _glow: OmniLight3D
var _target_ring: MeshInstance3D
var _ring_on := false
var _ring_size := 0.0
var _gauge: RingGauge
var _prompt: Prompt
var _time := 0.0
var _puff := 0.0
var _dust: Material


func setup() -> void:
	follows_finger = true
	_plan = PLAN[skill - 1]
	goal = 0.0
	for count: int in _plan:
		goal += count


func build_world() -> void:
	Look.apply(world, "room", {
		"shadow_distance": 26.0, "sun_rot": Vector3(-52, -28, 0), "sun": "#fff6e6", "fill": "#f4fbff", "horizon": "#e8fbff", "mid": "#d3f4f2", "top": "#b6e8e6",
	})
	_build_room()
	_build_counter()
	_dust = Assets.tinted("gloss", Color("#8a5a2b"))
	hero = Hero.mine()
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.42
	hero.position = Vector3(-3.7, 0, 1.0)
	hero.rotation.y = 0.4
	var kinds: Array = Gadget.KINDS.keys()
	kinds.shuffle()
	for i in _plan.size():
		var pal := Gadget.create(kinds[i])
		world.add_child(pal)
		pal.scale = Vector3.ONE * SIZE
		pal.position = _queue_spot(i)
		pal.rotation.y = -0.35
		pal.anim = "sick"
		pal.mood("sad")
		_patients.append(pal)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("#ff5a3c")
	_glow.light_energy = 0.0
	_glow.omni_range = 5.0
	world.add_child(_glow)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.46
	torus.rings = 32
	torus.ring_segments = 10
	_target_ring = Shapes.instance(world, torus, Assets.glowing("gloss", Color("#ffd23e"), 0.7))
	_target_ring.rotation.x = PI * 0.5
	_target_ring.visible = false
	cam.place(Vector3(0.2, 2.9, 11.4), Vector3(0.2, 2.0, 0), 36)
	cam.sway = 0.08


func _queue_spot(i: int) -> Vector3:
	return Vector3(5.0 + 2.9 * i, 0, -2.0 - 0.25 * i)


func _build_room() -> void:
	Decor.plane(world, Vector2(60, 40), Vector3(0, 0, 8), Decor.shader("stage_floor", {
		"color_a": Color("#b4e6de"), "color_b": Color("#98d9cf"), "gap": Color("#7cc5ba"), "plank": Vector2(1.5, 1.5), "gloss": 0.35,
	}))
	var wall := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(60, 18)
	wall.mesh = sheet
	wall.material_override = Decor.shader("wallpaper", {
		"base": Color("#9fe3da"), "stripe": Color("#8edacf"), "mark": Color("#d3fbf4"), "panel": Color("#f3fffc"), "groove": Color("#bfe6e0"), "dado": 2.0,
	})
	wall.position = Vector3(0, 9, -5.0)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(wall)
	for strip: Array in [[2.0, 0.16, 0.14, Color("#ff8fb0")], [0.16, 0.32, 0.12, Color.WHITE]]:
		var bar := BoxMesh.new()
		bar.size = Vector3(60, strip[1], strip[2])
		Shapes.instance(world, bar, Decor.solid(strip[3], 0.45), Vector3(0, strip[0], -4.95))
	# Duvarda büyük kalp, pencere ve ilaç rafı
	var plaque := Shapes.instance(world, Shapes.slab(Shapes.circle(1.15), 0.16, 0.05), Assets.tinted("satin", Color.WHITE), Vector3(0.7, 4.55, -4.86))
	plaque.name = "Plaque"
	Decor.put(world, "heart", Vector3(0.7, 4.5, -4.62), 0, 1.7)
	Decor.put(world, "room_window", Vector3(-5.4, 4.7, -4.95), 0, 1.2)
	Decor.put(world, "wall_shelf", Vector3(6.4, 4.7, -4.95), 0, 1.05)
	Decor.put(world, "plant_pot", Vector3(-7.8, 0, -3.9), 0, 1.7)
	Decor.put(world, "plant_pot", Vector3(8.8, 0, -4.0), 40, 1.5)
	Decor.put(world, "toy_cabinet", Vector3(-4.4, 0, -4.1), 0, 0.95)
	Decor.put(world, "teddy", Vector3(-4.05, 1.98, -4.0), 10, 0.8)
	Decor.put(world, "tool_bandage", Vector3(-3.7, 2.42, -4.0), 0, 0.72)
	Decor.put(world, "rug", Vector3(BED.x, 0.01, BED.z + 0.6), 0, 1.05)
	Decor.put(world, "clinic_bed", BED, 0, 1.28)


## Öndeki alet tezgâhı.
func _build_counter() -> void:
	for layer: Array in [[Vector2(13.4, 2.3), 0.20, -0.10, Color("#a58cff")], [Vector2(13.0, 1.9), 1.2, -0.8, Color("#6f4fe0")]]:
		var slab := Shapes.instance(world, Shapes.slab(Shapes.rounded(layer[0].x, layer[0].y, layer[0].y * 0.48), layer[1], 0.05), Assets.tinted("satin", layer[3]), Vector3(BED.x, COUNTER_Y + layer[2], COUNTER_Z))
		slab.rotation.x = -PI * 0.5
		# Üst tablanın gölgesi yalnızca tezgâhın dar ön yüzüne düşer ve orada dişli bir çizgi olurdu.
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	cam.glide(Vector3(BED.x, 3.9, 10.9), Vector3(BED.x, 2.12, 0), seconds + 0.4, 35)
	after(0.25, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(Vector3(-3.35, 0, -0.6), 1.0, 0.6, Vector3(0.55, 0, 1))
	)


func start_play() -> void:
	_prompt = Prompt.new()
	play_ui.add_child(_prompt)
	_gauge = RingGauge.create("fan", 190)
	_gauge.visible = false
	play_ui.add_child(_gauge)
	_next_patient()


func stop_play() -> void:
	_phase = "over"
	_prompt.say("")
	Toy.pop_out(_gauge)
	_ring_on = false
	_clear_tools()
	if _patient != null:
		_patient.anim = "happy"
	frame_hero(8.0, 0.12, 1.1, 5.4)


func _next_patient() -> void:
	_index += 1
	_phase = "arrive"
	_prompt.say("")
	_patient = _patients[_index]
	_todo.clear()
	for i in int(_plan[_index]):
		if _shuffled_cares.is_empty():
			_shuffled_cares = CARES.keys()
			_shuffled_cares.shuffle()
		_todo.append(_shuffled_cares.pop_back())
	# Hasta yürüyüp sedyeye zıplar, bekleyenler bir adım ilerler.
	_patient.anim = "walk"
	_patient.mood("sad")
	_walk(_patient, BED + Vector3(2.5, 0, 0.1), 0.7)
	for i in range(_index + 1, _patients.size()):
		_walk(_patients[i], _queue_spot(i - _index - 1), 0.8, true)
	after(0.72, func() -> void:
		Sound.play_sfx("boing", 1.1, -4.0)
		_leap(_patient, BED + Vector3(0, BED_TOP, 0.1), 1.1, 0.5)
	)
	after(1.3, func() -> void:
		Sound.play_sfx("land", 1.1, -6.0)
		_patient.anim = "sick"
		_next_care()
	)


func _walk(pal: Gadget, to: Vector3, seconds: float, sick: bool = false) -> void:
	pal.anim = "walk"
	var tween := pal.create_tween()
	tween.tween_property(pal, "position", to, seconds)
	if sick:
		tween.tween_callback(func() -> void: pal.anim = "sick")


func _leap(pal: Gadget, to: Vector3, height: float, seconds: float) -> void:
	var from := pal.position
	var turn := pal.rotation.y
	pal.create_tween().tween_method(func(t: float) -> void:
		pal.position = from.lerp(to, t) + Vector3(0, 4.0 * height * t * (1.0 - t), 0)
		pal.rotation.y = lerpf(turn, 0.0, t)
	, 0.0, 1.0, seconds)


func _next_care() -> void:
	if not playing():
		return
	_care = _todo.pop_back()
	_tries = 0
	_tool = null
	_phase = "choose"
	patience = 8.0
	_show_trouble()
	_patient.anim = "sick"
	_patient.mood("dizzy" if _care == "heat" else "sad")
	_patient.face.talk(tell("doctor_" + _care))
	_prompt.say(CARES[_care].words, "cream", "ask")
	_lay_tools()


# ---------------------------------------------------------------------------
# Dertler
# ---------------------------------------------------------------------------

func _frame() -> Vector2:
	return Gadget.KINDS[_patient.kind].frame


func _show_trouble() -> void:
	_spots.clear()
	_germs.clear()
	var face := _patient.rig.find_child("Face", true, false) as MeshInstance3D
	var box := face.get_aabb()
	_mess = Node3D.new()
	face.add_child(_mess)
	_mess.position = box.get_center() + Vector3(0, 0, box.size.z * 0.5 + 0.03)
	var room := _frame() * 0.5
	match _care:
		"dirt":
			var count := 5 if skill < 3 else 7
			for i in count:
				var at := Vector2.from_angle(TAU * i / count + randf() * 0.5) * Vector2(room.x, room.y) * randf_range(0.42, 0.78)
				_add_mud(at, randf_range(0.15, 0.22))
		"virus":
			for i in 4 + skill:
				var germ := Germ.new()
				germ.node = Decor.put(world, VIRUSES[i % 4], _patient.middle(), 0, GERM_SIZE)
				germ.angle = TAU * i / (4 + skill)
				germ.speed = randf_range(0.45, 0.75) * (1.0 if i % 2 == 0 else -1.0)
				germ.far = randf_range(0.82, 1.2)
				_germs.append(germ)
				_float_germ(germ)
				Toyland.grow(germ.node, 0.06 * i, GERM_SIZE)
		"heat":
			_heat = 1.0
		"power":
			_charge = 0.06
			_patient.face.material.set_shader_parameter("energy", 0.5)
		"crack":
			for i in 3 if skill < 4 else 4:
				_add_crack(Vector2.from_angle(TAU * i / 3.0 + 0.7) * room * 0.62)
		"update":
			_turned = 0.0


## Ekrandaki çamur lekesi: yamuk, kabarık bir damla.
func _add_mud(at: Vector2, radius: float) -> void:
	var outline := PackedVector2Array()
	var wave := randf() * TAU
	for i in 18:
		var a := TAU * i / 18.0
		outline.append(Vector2.from_angle(a) * radius * (1.0 + 0.18 * sin(a * 3.0 + wave) + 0.12 * sin(a * 5.0 - wave)))
	var node := Shapes.instance(_mess, Shapes.slab(outline, 0.05, 0.022), _dust, Vector3(at.x, at.y, 0))
	Shapes.instance(node, Shapes.slab(Shapes.circle(radius * 0.26, 12), 0.05, 0.02), _dust, Vector3(radius * 1.35, radius * 0.5, 0))
	_spots.append({"node": node, "left": 1.0})
	Toyland.grow(node, randf() * 0.2)


## Ekrandaki çatlak: beyaz zikzak.
func _add_crack(at: Vector2) -> void:
	var node := Node3D.new()
	_mess.add_child(node)
	node.position = Vector3(at.x, at.y, 0)
	node.rotation.z = randf_range(-0.6, 0.6)
	var paint := Assets.glowing("gloss", Color("#eaf6ff"), 0.6)
	var corners := [Vector3(-0.24, 0.10, 0), Vector3(-0.10, -0.05, 0), Vector3(0.0, 0.08, 0), Vector3(0.11, -0.06, 0), Vector3(0.25, 0.06, 0)]
	for i in corners.size() - 1:
		Shapes.rod(node, corners[i], corners[i + 1], 0.018, paint)
	Shapes.rod(node, corners[1], corners[1] + Vector3(-0.05, -0.13, 0), 0.014, paint)
	Shapes.rod(node, corners[3], corners[3] + Vector3(0.07, -0.12, 0), 0.014, paint)
	_spots.append({"node": node, "left": 1.0})
	Toyland.grow(node, randf() * 0.2)


# ---------------------------------------------------------------------------
# Aletler
# ---------------------------------------------------------------------------

func _lay_tools() -> void:
	_clear_tools()
	var ids: Array = [CARES[_care].tool]
	var others: Array = []
	for care: String in CARES:
		if care != _care:
			others.append(CARES[care].tool)
	others.shuffle()
	ids.append_array(others.slice(0, int(TOOL_COUNT[skill - 1]) - 1))
	ids.shuffle()
	var gap: float = [2.3, 2.3, 2.3, 2.0, 1.64][ids.size() - 1]
	for i in ids.size():
		var tool := Tool.new()
		tool.id = ids[i]
		var low := 0.0
		for care: String in CARES:
			if CARES[care].tool == tool.id:
				tool.size = CARES[care].size
				low = CARES[care].low
		var foot := Vector3(BED.x + (i - (ids.size() - 1) * 0.5) * gap, COUNTER_Y, COUNTER_Z)
		tool.home = foot + Vector3(0, 0.14 - low * tool.size, 0)
		tool.node = Decor.put(world, "tool_" + tool.id, tool.home, 0, tool.size)
		if _pad_mesh == null:
			_pad_mesh = Shapes.slab(Shapes.circle(0.74 if ids.size() < 5 else 0.66), 0.10, 0.035)
		tool.pad = Shapes.instance(world, _pad_mesh, Assets.tinted("satin", Color("#ffd65c")), foot + Vector3(0, 0.05, 0))
		tool.pad.rotation.x = -PI * 0.5
		Toyland.grow(tool.pad, 0.10 * i)
		Toyland.grow(tool.node, 0.10 * i, tool.size)
		_tools.append(tool)
	Sound.play_sfx("pop", 0.9)


func _clear_tools() -> void:
	for tool in _tools:
		Toyland.shrink(tool.node)
		Toyland.shrink(tool.pad)
	_tools.clear()
	if _tool != null:
		Toyland.shrink(_tool.node)
		_tool = null


func _tool_at(at: Vector2) -> Tool:
	var best: Tool = null
	var near := 190.0
	for tool in _tools:
		var far := cam.to_screen(tool.home).distance_to(at)
		if far < near:
			near = far
			best = tool
	return best


## Alet seçimi. Doğru alet hastanın yanına uçar, ötekiler kaybolur.
func use_tool(tool: Tool) -> void:
	if _phase != "choose":
		return
	if tool.id != CARES[_care].tool:
		_tries += 1
		miss()
		tool.shake = 1.0
		_patient.mood("sad")
		Voice.say("doctor_tool")
		if _tries >= 2:
			for other in _tools:
				if other.id == CARES[_care].tool:
					other.pulse = 1.0
		return
	_phase = "act"
	# Aletin nasıl kullanılacağı daha çabuk gösterilir.
	patience = 4.0
	_tool = tool
	Sound.play_sfx("correct")
	Sound.buzz(20)
	Toyland.shrink(tool.pad)
	_tools.erase(tool)
	for other in _tools:
		Toyland.shrink(other.node)
		Toyland.shrink(other.pad)
	_tools.clear()
	_prompt.say(CARES[_care].act, "yellow", "tap")
	hero.play_once(&"point", 1.0)
	_holding = false
	var side := _patient.middle()
	match _care:
		"dirt":
			_fly_tool(side + Vector3(1.0, -0.5, 1.0), 0.8)
		"power":
			_fly_tool(BED + Vector3(3.1, 1.5, 1.6), 1.05)
			_patient.face.look_to(Vector2(1, 0))
			_ring_on = true
			_meter("plug", true)
		"virus":
			_fly_tool(BED + Vector3(-2.0, 1.5, 0.7), 1.15)
		"heat":
			_fly_tool(BED + Vector3(3.1, 1.24, 0.9), 2.0, -1.0)
			_meter("fan", false)
		"crack":
			_fly_tool(BED + Vector3(2.3, 1.5, 1.2), 1.0)
		"update":
			_fly_tool(side + Vector3(0, 0, 1.05), 1.5)
			_meter("gear_color", true)


func _socket() -> Vector3:
	return _patient.global_position + Vector3(_frame().x * 0.5 * SIZE + 0.22, float(Gadget.KINDS[_patient.kind].hold) * SIZE, 0.2)


func _fly_tool(to: Vector3, size: float, yaw: float = 0.0) -> void:
	var node := _tool.node
	var from := node.position
	var small := node.scale.x
	Sound.play_sfx("whoosh", 1.2, -6.0)
	node.create_tween().tween_method(func(t: float) -> void:
		node.position = from.lerp(to, t) + Vector3(0, 1.6 * t * (1.0 - t), 0)
		node.rotation = Vector3(0, yaw * t + TAU * t, 0)
		node.scale = Vector3.ONE * lerpf(small, size, t)
	, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	after(0.45, func() -> void:
		if is_instance_valid(node):
			node.rotation.y = yaw
	)


func _meter(icon: String, good_when_full: bool) -> void:
	_gauge.set_icon(icon)
	_gauge.good_when_full = good_when_full
	_gauge.visible = true
	Toy.pop_in(_gauge)


# ---------------------------------------------------------------------------
# Dokunma
# ---------------------------------------------------------------------------

func press(_id: int, at: Vector2) -> void:
	_finger = at
	_holding = true
	_last_wall = _wall(at)
	if _phase == "choose":
		var tool := _tool_at(at)
		if tool != null:
			use_tool(tool)
		return
	if _phase != "act":
		return
	match _care:
		"virus": _hit_germ(at)
		"crack": _stick(at)
		"heat":
			_cool(0.10)
			Sound.play_sfx("whoosh", 0.8, -8.0)
		"update":
			_last_angle = _angle(at)
			_turn_gear(0.35)
		"power":
			if cam.to_screen(_socket()).distance_to(at) < 230.0:
				_plug_in()


func drag(_id: int, at: Vector2) -> void:
	_finger = at
	if _phase != "act":
		return
	match _care:
		"dirt": _wipe(at)
		"virus": _hit_germ(at)
		"update":
			var angle := _angle(at)
			var turn := wrapf(angle - _last_angle, -PI, PI)
			_last_angle = angle
			_turn_gear(absf(turn), turn)
		"power":
			_tool.node.position = _tool.node.position.lerp(_wall(at) + Vector3(0.2, -0.5, 0.3), 0.7)
			if _wall(at).distance_to(_socket() + Vector3(0, 0, 1.0)) < 1.0:
				_plug_in()


func release(_id: int, _at: Vector2) -> void:
	_holding = false


func _wall(at: Vector2) -> Vector3:
	return cam.on_wall(at, BED.z + 0.9)


func _angle(at: Vector2) -> float:
	return (at - cam.to_screen(_patient.middle())).angle()


func _wipe(at: Vector2) -> void:
	var here := _wall(at)
	var way := here.distance_to(_last_wall)
	_last_wall = here
	_tool.node.position = _tool.node.position.lerp(here + Vector3(0, -0.45, 0.15), 0.6)
	_tool.node.rotation.z = sin(_time * 18.0) * 0.2
	_rub += way
	if _rub > 0.9:
		_rub = 0.0
		Sound.play_sfx("swish", randf_range(0.9, 1.2), -7.0)
	for spot in _spots:
		if spot.left <= 0.0:
			continue
		var node: Node3D = spot.node
		var off := node.global_position - here
		if Vector2(off.x, off.y).length() < 0.62:
			spot.left -= way * 0.75
			node.scale = Vector3.ONE * clampf(0.35 + 0.65 * float(spot.left), 0.01, 1.0)
			if spot.left <= 0.0:
				Toyland.shrink(node, 0.12, true)
				Sound.play_sfx("sparkle", randf_range(1.0, 1.3), -4.0)
				Fx.stars(world, node.global_position + Vector3(0, 0, 0.3), 8, 2.4, 0.18, Color("#bff4ff"))
				_done_one()


func _hit_germ(at: Vector2) -> void:
	for germ in _germs:
		if germ.gone or cam.to_screen(germ.node.position + Vector3(0, 0.2, 0)).distance_to(at) > 115.0:
			continue
		germ.gone = true
		Sound.play_sfx("zap", randf_range(0.95, 1.2), -3.0)
		Sound.buzz(20)
		Fx.puff(world, germ.node.position + Vector3(0, 0.2, 0.2), 10, 0.3, Color("#9be8ff"), 2.4)
		Fx.ring(world, germ.node.position + Vector3(0, 0.2, 0.3), 0.8, Color("#7fe9ff"), 0.35)
		Toyland.shrink(germ.node)
		_done_one()
		return


func _stick(at: Vector2) -> void:
	for spot in _spots:
		var node: Node3D = spot.node
		if spot.left <= 0.0 or cam.to_screen(node.global_position).distance_to(at) > 130.0:
			continue
		spot.left = 0.0
		Sound.play_sfx("snap")
		Sound.buzz(20)
		var tape := Assets.model("tool_bandage")
		_mess.add_child(tape)
		tape.position = node.position + Vector3(0, -0.16, 0.05)
		tape.rotation.z = randf_range(-0.5, 0.5)
		Toyland.grow(tape, 0.0, 0.40)
		Fx.stars(world, node.global_position + Vector3(0, 0, 0.3), 7, 2.2, 0.17)
		Toyland.shrink(node, 0.2, true)
		_done_one()
		return


## Lekelerden, virüslerden ya da yaralardan biri bitti; hepsi bitince iyileşir.
func _done_one() -> void:
	for spot in _spots:
		if spot.left > 0.0:
			return
	for germ in _germs:
		if not germ.gone:
			return
	_cured()


func _cool(amount: float) -> void:
	_heat = maxf(0.0, _heat - amount)
	if _heat <= 0.0 and _phase == "act":
		_cured()


func _turn_gear(amount: float, way: float = 1.0) -> void:
	if _phase != "act":
		return
	_turned += amount
	_tool.node.rotation.z -= amount * signf(way)
	_rub += amount
	if _rub > 0.6:
		_rub = 0.0
		Sound.play_sfx("tick", 0.9 + 0.5 * _turned / 12.0, -4.0)
	if _turned >= 11.0:
		_cured()


func _plug_in() -> void:
	if _phase != "act" or _charge > 0.5:
		return
	_charge = 0.55
	_ring_on = false
	Sound.play_sfx("snap")
	Sound.play_sfx("power", 1.0, -3.0)
	Sound.buzz(40)
	var node := _tool.node
	var to := _socket() + Vector3(0.62, -0.02, 0.05)
	var tween := node.create_tween()
	tween.tween_property(node, "position", to, 0.16)
	tween.parallel().tween_property(node, "rotation:z", PI * 0.5, 0.16)
	tween.parallel().tween_property(node, "scale", Vector3.ONE * 0.8, 0.16)
	Fx.stars(world, _socket() + Vector3(0, 0, 0.4), 12, 3.0, 0.2, Color("#fff27a"))
	after(1.0, _cured)


func _cured() -> void:
	if _phase != "act":
		return
	_phase = "cured"
	Toy.pop_out(_gauge)
	_ring_on = false
	_heat = 0.0
	var at := _patient.middle()
	_patient.face.material.set_shader_parameter("energy", 1.9)
	_patient.anim = "happy"
	_patient.mood("happy", 6.0)
	Sound.play_sfx("tada", 1.0, -3.0)
	Sound.buzz(40)
	Fx.stars(world, at + Vector3(0, 0.3, 0.8), 20, 4.6, 0.24)
	Fx.ring(world, at + Vector3(0, 0, 0.6), 2.0, Color.WHITE, 0.5)
	hero.play_once(&"cheer", 1.2)
	hero.mood("happy", 1.6)
	_prompt.say("İyileşti!", "green", "check")
	var last := _todo.is_empty()
	if last:
		Voice.say("doctor_thanks")
	else:
		Voice.praise()
	gain(1.0 if _tries == 0 else (0.7 if _tries == 1 else 0.5), at)
	after(0.8, func() -> void:
		if _tool != null:
			Toyland.shrink(_tool.node)
			_tool = null
	)
	if not last:
		after(1.5, _clean_up)
		after(1.7, _next_care)
	elif _index + 1 < _patients.size():
		after(1.9, _see_off)
	else:
		finish(1.8)


## Yara bantları ve lekeler küçülüp gider.
func _clean_up() -> void:
	if not is_instance_valid(_mess):
		return
	for part: Node3D in _mess.get_children():
		Toyland.shrink(part)
	after(0.3, _mess.queue_free)
	_mess = null


## İyileşen hasta sedyeden inip el sallayarak soldan çıkar.
func _see_off() -> void:
	if not playing():
		return
	_clean_up()
	var pal := _patient
	pal.face.look_to(Vector2(-1, 0))
	_leap(pal, BED + Vector3(-2.2, 0, -1.6), 1.0, 0.45)
	after(0.48, func() -> void:
		pal.anim = "walk"
		pal.create_tween().tween_property(pal, "rotation:y", -1.2, 0.22).set_trans(Tween.TRANS_SINE)
		var tween := pal.create_tween()
		tween.tween_property(pal, "position", Vector3(-10.5, 0, -2.6), 1.9)
		tween.tween_callback(pal.hide)
	)
	after(0.25, _next_patient)


# ---------------------------------------------------------------------------
# Hareket
# ---------------------------------------------------------------------------

func tick(delta: float) -> void:
	if _phase != "act":
		return
	match _care:
		"heat":
			if _holding:
				_cool(delta * 0.42)
			_gauge.value = _heat
		"power":
			if _charge > 0.5:
				_charge = minf(1.0, _charge + delta * 0.5)
				_patient.face.material.set_shader_parameter("energy", lerpf(0.5, 1.9, _charge))
			_gauge.value = _charge
		"update":
			_gauge.value = _turned / 11.0


func ambient(delta: float) -> void:
	_time += delta
	for i in _tools.size():
		var tool := _tools[i]
		tool.shake = maxf(0.0, tool.shake - delta * 2.2)
		tool.node.position = tool.home + Vector3(sin(_time * 42.0) * 0.12 * tool.shake, 0.05 + 0.05 * sin(_time * 2.4 + i), 0)
		tool.node.rotation.y = 0.24 * sin(_time * 1.3 + i * 1.7)
		if tool.pulse > 0.0:
			tool.node.scale = Vector3.ONE * tool.size * (1.0 + 0.14 * absf(sin(_time * 5.0)))
	if _patient == null:
		return
	for germ in _germs:
		if germ.gone:
			continue
		germ.angle += germ.speed * delta
		_float_germ(germ)
	_glow.position = _patient.position + Vector3(0, 1.2, 1.8)
	var hot := _heat if _care == "heat" and _phase in ["choose", "act"] else 0.0
	_glow.light_energy = lerpf(_glow.light_energy, 1.6 * hot, 1.0 - exp(-delta * 6.0))
	# Isınan cihazın ekranı kor gibi kızarır.
	_patient.face.material.set_shader_parameter("screen_color", (Gadget.KINDS[_patient.kind].screen as Color).lerp(Color("#c8240c"), 0.85 * _glow.light_energy / 1.6))
	if _phase in ["choose", "act"] and _care == "heat":
		_puff -= delta
		if _puff <= 0.0:
			_puff = 0.42
			Fx.puff(world, _patient.position + Vector3(randf_range(-0.7, 0.7), 2.7, 0), 3, 0.34, Color("#ffab8f"), 0.9)
	if _tool != null and _phase == "act":
		match _care:
			"heat": _blow(delta)
			"virus": _tool.node.rotation.y = 0.25 * sin(_time * 3.0)
	_ring_size = move_toward(_ring_size, 1.0 if _ring_on else 0.0, delta * 6.0)
	_target_ring.visible = _ring_size > 0.01
	_target_ring.scale = Vector3.ONE * (1.0 + 0.16 * sin(_time * 7.0)) * maxf(0.001, _ring_size)
	_target_ring.position = _socket()
	if _gauge != null and _gauge.visible:
		_gauge.position = cam.to_screen(_patient.middle() + Vector3(-_frame().x * 0.5 * SIZE - 0.75, 0.35, 0.4)) - _gauge.size * 0.5


## Virüs, cihazın çevresinde süzülür.
func _float_germ(germ: Germ) -> void:
	var size := _frame() * SIZE * 0.5 + Vector2(0.34, 0.24)
	germ.node.position = _patient.middle() + Vector3(cos(germ.angle) * size.x * germ.far, sin(germ.angle) * size.y * germ.far - 0.2, 0.75 + 0.12 * sin(_time * 3.0 + germ.angle))
	germ.node.rotation.z = 0.2 * sin(_time * 7.0 + germ.angle * 3.0)


## Vantilatör: basılı tutunca hızlanır, rüzgâr çizgileri hastaya doğru uçar.
func _blow(delta: float) -> void:
	var blades := _tool.node.find_child("Blades", true, false) as Node3D
	if blades != null:
		blades.rotation.z += delta * (26.0 if _holding else 5.0)
	if not _holding:
		return
	_rub += delta
	if _rub < 0.07:
		return
	_rub = 0.0
	var from := _tool.node.position + Vector3(-0.4, 0.3 + randf_range(-0.6, 0.6), randf_range(-0.2, 0.5))
	var gust := Shapes.rod(world, Vector3.ZERO, Vector3(-0.7, 0, 0), 0.02, Assets.glowing("gloss", Color("#e9fbff"), 0.8))
	gust.position += from
	var tween := gust.create_tween()
	tween.tween_property(gust, "position:x", gust.position.x - 2.6, 0.34)
	tween.parallel().tween_property(gust, "scale", Vector3(0.2, 0.2, 0.2), 0.34).set_ease(Tween.EASE_IN)
	tween.tween_callback(gust.queue_free)


func hint_spot() -> Variant:
	if _phase == "choose":
		for tool in _tools:
			if tool.id == CARES[_care].tool:
				return cam.to_screen(tool.home)
	elif _phase == "act":
		var circle := Vector2.from_angle(_time * 4.0) * 110.0
		match _care:
			"dirt", "crack":
				for spot in _spots:
					if spot.left > 0.0:
						return cam.to_screen((spot.node as Node3D).global_position) + (circle * 0.4 if _care == "dirt" else Vector2.ZERO)
			"virus":
				for germ in _germs:
					if not germ.gone:
						return cam.to_screen(germ.node.position)
			"heat": return cam.to_screen(_tool.node.position)
			"power": return cam.to_screen(_socket().lerp(_tool.node.position, 0.5 + 0.5 * cos(_time * 2.0)))
			"update": return cam.to_screen(_patient.middle()) + circle * 1.3
	return null
