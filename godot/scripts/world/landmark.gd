class_name Landmark
extends Node3D
## Gezegendeki yer işareti: her oyunun küçük dünyası. Ekrandan çıkınca (visible=false) durur.

const R := 10.0

var game_id := ""
var _spinning: Array = []
var _bobbing: Array = []
var _time := randf() * 10.0


static func create(id: String) -> Landmark:
	var mark := Landmark.new()
	mark.game_id = id
	mark._build()
	return mark


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	for item: Array in _spinning:
		(item[0] as Node3D).rotate_object_local(item[1], float(item[2]) * delta)
	for item: Array in _bobbing:
		var node: Node3D = item[0]
		node.position.y = float(item[1]) + sin(_time * float(item[3]) + float(item[4])) * float(item[2])


## Kürenin yüzeyine oturan yerleştirme (kenarda alçalır ve dışa yatar).
func _put(model_name: String, x: float, z: float, yaw: float = 0.0, size: float = 1.0, lift: float = 0.0) -> Node3D:
	var node := Decor.put(self, model_name, _ground(x, z) + Vector3(0, lift, 0), yaw, size)
	node.rotation.z = -x / R
	return node


func _tint(model_name: String, x: float, z: float, color: Color, yaw: float = 0.0, size: float = 1.0, lift: float = 0.0) -> Node3D:
	var node := _put(model_name, x, z, yaw, size, lift)
	Assets.tint_model(node, color)
	return node


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, sqrt(R * R - x * x - z * z) - R - 0.03, z)


func _bob(node: Node3D, height: float = 0.1, speed: float = 1.6) -> Node3D:
	_bobbing.append([node, node.position.y, height, speed, randf() * TAU])
	return node


func _spin(node: Node3D, speed: float, axis: Vector3 = Vector3.UP) -> Node3D:
	if node != null:
		_spinning.append([node, axis, speed])
	return node


func _build() -> void:
	match game_id:
		"balloon":
			_put("tent_b", 0.75, -1.35, -14, 1.22)
			var colors: Array = Pal.CONFETTI
			for i in 6:
				var row := floorf(i / 3.0)
				var ball := _tint("balloon", -1.25 + 0.42 * (i % 3) + 0.15 * row, -0.7 - 0.25 * (i % 2), colors[i % colors.size()], 0, 0.9, 1.75 + 0.55 * row + 0.22 * (i % 2))
				_bob(ball, 0.08, 1.3)
			_put("gift", -1.0, -0.55, 20, 0.95)
			_put("bush_a", 1.85, -0.35, 0, 0.6)
			_put("flower_a", -1.75, -0.2, 0, 1.2)
			_put("flower_c", 1.35, 0.1, 0, 1.2)
		"doctor":
			_put("clinic", 0.1, -1.45, 0, 0.98)
			_put("bush_b", 1.75, -0.5, 0, 0.8)
			_put("tree_b", -1.85, -1.9, 0, 0.62)
			var pal := Gadget.create("pal_phone")
			add_child(pal)
			pal.position = _ground(-1.55, -0.25)
			pal.scale = Vector3.ONE * 0.62
			pal.rotation.y = 0.35
			pal.mood("happy")
			var help := _put("tool_bandage", 1.45, -0.1, -20, 0.75, 1.0)
			_bob(help)
		"maze":
			_put("tower_b", -1.15, -1.5, 20, 0.66)
			_put("tower_c", 0.25, -1.75, -8, 0.98)
			_put("tower_a", 1.5, -1.9, 0, 0.56)
			_put("lamp_post", -0.45, -0.4, 0, 0.62)
			_bob(_put("virus_chase", 1.05, -0.2, -24, 0.95, 0.35), 0.12, 2.2)
			_bob(_put("virus_corner", -1.7, -0.3, 28, 0.85, 0.25), 0.12, 2.6)
			_spin(_bob(_put("power_shield", 0.15, 0.05, 0, 1.15, 0.75)), 1.6)
		"secret":
			_put("vault", 0.1, -1.1, 0, 0.94)
			_put("chest", 1.75, -0.45, -24, 0.62)
			for i in 5:
				var coin := _put("coin", -1.35 + 0.16 * (i % 3), -0.35 + 0.28 * floorf(i / 3.0), 30 * i, 0.55, 0.12 + 0.10 * (i % 2))
				coin.rotation.x = 1.35
			_spin(_bob(_put("star", -1.35, -0.6, 0, 0.7, 1.15)), 1.4)
			_put("bush_a", -1.95, -1.4, 0, 0.75)
		"worm":
			_put("tree_apple", 1.25, -1.8, 0, 0.86)
			_put("sunflower", -1.65, -1.2, 10, 1.2)
			_put("sunflower", -0.95, -1.7, -10, 1.0)
			_put("mushroom", 1.75, -0.3, 0, 1.35)
			var body := [[0.15, 0.0, "worm_head", 26.0], [-0.55, -0.25, "worm_seg", 60.0], [-1.15, 0.0, "worm_seg", 90.0], [-1.72, 0.2, "worm_tail", 100.0]]
			for item: Array in body:
				_put(String(item[2]), float(item[0]), float(item[1]) - 0.35, float(item[3]), 0.86)
			_put("fruit_red", 0.95, 0.0, 0, 0.62)
		"door":
			_put("door_house", 0.05, -1.75, 0, 0.47)
			_put("tree_pink", 1.95, -2.1, 0, 0.62)
			_put("bush_b", -1.75, -0.6, 0, 0.75)
			var guest := Friend.create({"ears": "Bunny", "fur": Color("#ffd9ea"), "shirt": Color("#4aa8ff"), "wear": "Bow", "wear_color": Color("#ff4f86")})
			add_child(guest)
			guest.position = _ground(1.05, -0.25)
			guest.scale = Vector3.ONE * 0.6
			guest.rotation.y = -0.5
		"tower":
			var tints := [Color("#ff5a6e"), Color("#2f9dff"), Color("#ffc21f"), Color("#35c95f"), Color("#9a5cff")]
			var signs := "A7?K9"
			for i in 5:
				var cube := _letter_block(signs[i], tints[i], 0.62)
				cube.position = _ground(0.1, -1.0) + Vector3([0.0, 0.06, -0.05, 0.04, -0.02][i], 0.31 + 0.625 * i, 0)
				cube.rotation.y = [0.15, -0.1, 0.12, -0.16, 0.08][i]
			for i in 2:
				var loose := _letter_block("B3"[i], tints[(i + 2) % 5], 0.55)
				loose.position = _ground(-1.35 + 2.75 * i, -0.45) + Vector3(0, 0.27, 0)
				loose.rotation.y = 0.5 - i
			_bob(_put("claw", 0.1, -1.0, 0, 0.95, 3.75), 0.1, 1.2)
			_put("tree_b", -1.7, -1.9, 0, 0.66)
		"match":
			_put("toy_cabinet", 0.0, -2.05, 0, 0.82)
			for i in 3:
				var card := _put("card", -0.95 + 0.95 * i, -0.7 + 0.12 * (i % 2), 14.0 - 14.0 * i, 0.78, 0.62)
				card.rotation.z += 0.16 - 0.16 * i
			_put("teddy", 1.65, -0.9, -22, 0.78)
			_put("toy_ball", -1.75, -0.5, 0, 0.72)
		"trap":
			_bob(_put("popup_bad", 0.05, -1.1, 0, 1.12, 1.35), 0.12, 1.8)
			_bob(_put("popup", -1.55, -1.5, 22, 0.66, 0.85), 0.10, 1.5)
			_bob(_put("popup", 1.6, -1.35, -22, 0.62, 1.0), 0.10, 1.4)
			_put("rock_moss", -0.95, -0.3, 0, 0.7)
			_bob(_put("virus_patrol", 1.45, -0.15, -20, 0.72, 0.2), 0.1, 2.4)
		"bridge":
			_put("lighthouse", -1.15, -1.75, 0, 0.88)
			_put("palm_a", 1.45, -1.6, 40, 0.88)
			_put("chest", 0.35, -0.55, -12, 0.86)
			_put("crab", -0.8, -0.05, 20, 0.62)
			_put("starfish", 1.5, 0.05, 0, 0.8)
			_put("shell", -1.7, 0.0, 0, 0.9)
		"photo":
			_put("camera_toy", 0.15, -1.05, -12, 1.12)
			_put("tree_a", -1.7, -2.0, 0, 0.62)
			_put("pine", 1.85, -2.0, 0, 0.72)
			var tint := [Color("#ffb02e"), Color("#5fc4ff")]
			for i in 2:
				var frame := _put("photo_card", -1.5 + 3.05 * i, -0.75, 24.0 - 48.0 * i, 0.44, 0.75)
				Assets.tint_model(frame, tint[i])
				frame.add_child(_sticker("cat" if i == 0 else "school", 1.6))
				_bob(frame, 0.05, 1.4)
		"dance":
			_put("boombox", 0.0, -1.25, 0, 0.98)
			var tones := [Color("#ff5f8f"), Color("#ffd23f"), Color("#35d0a0"), Color("#4aa8ff")]
			for i in 4:
				_tint("dance_pad", -1.45 + 0.97 * i, 0.0, tones[i], 0, 0.42)
			for i in 2:
				var note := _sticker("song", 0.8)
				add_child(note)
				note.position = Vector3(-1.75 + 3.5 * i, 2.1, -0.9)
				_bob(note, 0.16, 2.4)
		"cup":
			_put("magic_hat", 1.35, -1.6, 0, 1.0)
			_put("magic_table", -0.05, -0.75, 0, 0.42)
			for i in 3:
				_put("magic_cup", -1.0 + 0.95 * i, -0.75, 0, 0.56, 0.52)
			_put("curtain", -1.75, -1.95, 0, 0.36)
			_spin(_bob(_put("star", -0.05, -0.75, 0, 0.55, 1.95)), 1.6)
		"puzzle":
			var picture := Jigsaw.picture(load("res://assets/images/puzzles/a1.png") as Texture2D, 3, 3, 2.3)
			add_child(picture)
			picture.position = _ground(0, -1.2) + Vector3(0, 1.45, 0)
			picture.rotation_degrees.x = -8
			_put("paint_set", -1.35, -0.3, 24, 0.75)
			_put("crayons", 1.35, -0.25, -30, 0.5)
			_put("bush_a", 1.85, -1.5, 0, 0.8)
			_put("flower_b", -1.8, -1.0, 0, 1.4)


func _letter_block(letter: String, color: Color, size: float) -> Node3D:
	var cube := Blocks.create(letter, color)
	add_child(cube)
	cube.scale = Vector3.ONE * size
	return cube


func _sticker(icon_name: String, side: float) -> Sprite3D:
	return Stickers.sprite(icon_name, side)
