class_name PhotoScene
extends SubViewport
## Foto Dedektifi'nin minik 3B sahneleri. Aynı liste iki kez kurulur; ikincisinde seçilen nesneler
## değişir (kaybolur, boyanır, büyür, küçülür, döner). Sonra bir kez fotoğrafı çekilir.

const SIZE := Vector2i(1120, 840)
const NAMES := ["garden", "beach", "room", "fair"]

## Işık, kamera (göz, hedef, açı).
const VIEWS := {
	"garden": ["garden", Vector3(0, 4.3, 12.2), Vector3(0, 1.85, -1.0), 37.0],
	"beach": ["sea", Vector3(0, 4.6, 12.2), Vector3(0, 1.55, -1.0), 37.0],
	"room": ["room", Vector3(0, 4.4, 11.6), Vector3(0, 2.15, -1.0), 38.0],
	"fair": ["sunset", Vector3(0, 4.2, 13.0), Vector3(0, 2.45, -1.0), 38.0],
}

## Model, yer, açı, boy, olabilecek değişiklikler (sonda isteğe bağlı boya rengi).
## "gone" yok olur, "flip" döner, "big"/"small" boyu değişir, "hue:x" rengi değişir,
## "swap:model" başkasıyla değişir, "dress" arkadaşın giysisi değişir.
const ITEMS := {
	"garden": [
		["rainbow", Vector3(3.0, -1.0, -20.0), 0, 1.25, ["gone"]],
		["cloud_a", Vector3(-6.4, 6.6, -14.0), 0, 1.5, ["gone", "small"]],
		["cloud_b", Vector3(0.6, 7.6, -15.0), 0, 1.2, []],
		["house", Vector3(-3.3, 0, -3.9), 24, 1.22, ["hue:0.55", "hue:0.33"]],
		["tree_apple", Vector3(3.7, 0, -3.3), 0, 1.24, ["swap:tree_pink", "swap:tree_a"]],
		["tree_b", Vector3(6.6, 0, -6.2), 0, 1.3, []],
		["pine", Vector3(-7.4, 0, -6.4), 0, 1.6, []],
		["fence_wood", Vector3(0.1, 0, -2.6), 0, 1.0, []],
		["fence_wood", Vector3(1.9, 0, -2.6), 0, 1.0, []],
		["bird", Vector3(2.35, 0.72, -2.6), -20, 1.1, ["gone", "hue:0.5"]],
		["sunflower", Vector3(5.3, 0, -0.9), -10, 1.25, ["gone", "small"]],
		["bush_a", Vector3(-5.6, 0, -1.0), 20, 1.3, []],
		["friend", Vector3(0.1, 0, -0.1), 6, 1.05, ["dress"]],
		["pumpkin", Vector3(-3.2, 0, 1.7), 0, 1.35, ["hue:0.72", "gone", "swap:mushroom"]],
		["watering_can", Vector3(-1.5, 0, 2.3), 20, 1.0, ["hue:0.45", "gone"]],
		["mushroom", Vector3(3.5, 0, 1.6), 0, 1.7, ["hue:0.6", "gone"]],
		["ladybug", Vector3(1.6, 0, 2.6), 40, 1.7, ["hue:0.33", "gone"]],
		["butterfly", Vector3(1.7, 2.75, 1.4), 30, 1.9, ["gone", "hue:0.45"]],
		["flower_a", Vector3(-4.3, 0, 2.4), 0, 1.6, []],
		["flower_b", Vector3(4.25, 0, 2.7), 0, 1.6, []],
		["flower_c", Vector3(-0.1, 0, 3.4), 0, 1.5, []],
		["grass_tuft", Vector3(2.8, 0, 3.4), 0, 1.4, []],
	],
	"beach": [
		["cloud_b", Vector3(5.2, 7.6, -16.0), 0, 1.4, ["gone", "small"]],
		["cloud_a", Vector3(-3.4, 8.4, -17.0), 0, 1.1, []],
		["lighthouse", Vector3(4.3, 0.1, -6.4), -10, 1.25, ["hue:0.6", "hue:0.35"]],
		["boat", Vector3(-2.7, 0.05, -5.6), 65, 1.25, ["hue:0.45", "gone"]],
		["buoy", Vector3(1.6, 0.05, -3.9), 0, 0.9, ["gone", "hue:0.35"]],
		["bird", Vector3(-3.9, 5.0, -4.0), 40, 1.5, ["gone", "hue:0.5"]],
		["palm_a", Vector3(-4.9, 0.25, -0.9), 10, 1.35, []],
		["palm_b", Vector3(5.2, 0.25, -0.6), 0, 1.2, ["small"]],
		["friend", Vector3(-0.2, 0.25, 0.3), 4, 1.05, ["dress"]],
		["chest", Vector3(3.1, 0.25, 0.6), -24, 0.95, ["hue:0.5", "gone"]],
		["toy_ball", Vector3(-3.1, 0.25, 1.7), 0, 1.35, ["hue:0.4", "gone", "small"]],
		["crab", Vector3(1.4, 0.25, 2.4), -8, 1.35, ["hue:0.55", "gone"]],
		["starfish", Vector3(3.7, 0.28, 2.8), 20, 1.9, ["hue:0.5", "gone"]],
		["shell", Vector3(-1.5, 0.28, 3.1), 20, 2.1, ["hue:0.4", "gone"]],
		["rock_b", Vector3(6.6, 0.0, -3.0), 0, 1.3, []],
	],
	"room": [
		["room_window", Vector3(-3.5, 4.05, -3.35), 0, 0.95, []],
		["wall_shelf", Vector3(3.5, 4.35, -3.35), 0, 1.0, ["hue:0.4"]],
		["bunting", Vector3(0.35, 6.35, -3.3), 0, 0.85, ["gone", "hue:0.5"]],
		["rug", Vector3(0, 0.01, 1.2), 0, 0.92, ["hue:0.4"]],
		["toy_cabinet", Vector3(3.6, 0, -2.6), 0, 1.0, ["hue:0.35"]],
		["teddy", Vector3(2.8, 2.07, -2.5), 8, 0.85, ["gone", "hue:0.55"]],
		["desk_lamp", Vector3(4.5, 2.07, -2.5), -30, 0.72, ["hue:0.45", "gone"]],
		["plant_pot", Vector3(-5.6, 0, -2.2), 0, 1.5, ["gone"]],
		["toy_rocket", Vector3(-3.6, 0, -2.0), 0, 1.4, ["hue:0.33", "gone"]],
		["friend", Vector3(-0.2, 0.05, -0.6), 0, 1.05, ["dress"]],
		["toy_train", Vector3(-3.3, 0.05, 2.3), 52, 1.0, ["hue:0.4", "flip"]],
		["toy_blocks", Vector3(2.2, 0.05, 0.9), -14, 1.1, ["hue:0.35", "gone"]],
		["toy_ball", Vector3(0.4, 0.05, 2.6), 0, 0.95, ["hue:0.45", "gone"]],
		["book_stack", Vector3(4.15, 0, 2.0), -16, 1.1, ["gone", "hue:0.3"]],
	],
	"fair": [
		["cloud_b", Vector3(-6.0, 9.4, -18.0), 0, 1.4, []],
		["cloud_a", Vector3(6.6, 9.0, -18.0), 0, 1.3, ["gone"]],
		["hot_air_balloon", Vector3(1.7, 5.1, -10.0), 0, 1.3, ["hue:0.5", "gone"]],
		["ferris_wheel", Vector3(-3.7, 0, -5.4), 16, 1.35, ["hue:0.55"]],
		["tent_a", Vector3(4.1, 0, -4.2), -12, 1.3, ["hue:0.6", "swap:tent_b"]],
		["tent_b", Vector3(0.6, 0, -6.4), 0, 1.1, []],
		["lamp_post", Vector3(-1.3, 0, -1.9), 0, 1.3, []],
		["lamp_post", Vector3(2.2, 0, -1.9), 0, 1.3, []],
		["bunting", Vector3(0.45, 3.2, -1.9), 0, 0.88, ["gone", "hue:0.4"]],
		["friend", Vector3(0.4, 0, 0.1), 0, 1.05, ["dress"]],
		["car", Vector3(-4.0, 0, 1.1), 58, 1.8, ["hue:0.35", "hue:0.6"], Color("#ff5a5f")],
		["gift", Vector3(2.4, 0, 1.9), 14, 1.35, ["hue:0.4", "gone"]],
		["teddy", Vector3(4.5, 0, 0.5), -18, 1.2, ["hue:0.6", "gone"]],
		["trophy", Vector3(-1.15, 0, 2.4), 0, 0.85, ["gone", "hue:0.4"]],
		["toy_ball", Vector3(4.2, 0, 2.9), 0, 0.9, ["hue:0.45", "gone"]],
		["bush_b", Vector3(-6.4, 0, -0.6), 0, 1.4, []],
		["flower_a", Vector3(-4.4, 0, 3.0), 0, 1.6, []],
	],
}
const OUTFITS := {
	"garden": [{"ears": "Bunny", "fur": Color("#fff2e6"), "shirt": Color("#ff6f8f"), "wear": "Bow", "wear_color": Color("#8f63ff")}, {"shirt": Color("#3fa4ff")}, {"ears": "Bear"}, {"wear": "Glasses", "wear_color": Color("#35c98a")}],
	"beach": [{"ears": "Frog", "fur": Color("#7fd46a"), "shirt": Color("#ffc22e"), "wear": "Glasses", "wear_color": Color("#ff5a7a")}, {"shirt": Color("#ff6fa8")}, {"wear": "Scarf", "wear_color": Color("#3fa4ff")}, {"fur": Color("#ffb25c"), "ears": "Cat"}],
	"room": [{"ears": "Dog", "fur": Color("#f3d3a0"), "shirt": Color("#35c98a"), "wear": "Beanie", "wear_color": Color("#ff5a7a")}, {"shirt": Color("#a45bff")}, {"wear": "", "wear_color": Color.WHITE}, {"ears": "Bunny", "wear": ""}],
	"fair": [{"ears": "Cat", "fur": Color("#ffb25c"), "shirt": Color("#5b9dff"), "wear": "Scarf", "wear_color": Color("#ff5a7a")}, {"shirt": Color("#ffc22e")}, {"wear": "Beanie", "wear_color": Color("#35c98a")}, {"ears": "Chick", "fur": Color("#ffe05c")}],
}

var camera: Camera3D
var _root: Node3D


## changes: nesne sırası -> değişiklik. Boşsa gerçek fotoğraftır.
static func create(scene: String, changes: Dictionary = {}) -> PhotoScene:
	var shot := PhotoScene.new()
	shot.size = SIZE
	shot.own_world_3d = true
	shot.msaa_3d = Viewport.MSAA_4X
	shot.render_target_update_mode = SubViewport.UPDATE_DISABLED
	shot._build(scene, changes)
	return shot


## Bir sahneden, birbirine karışmayacak kadar uzak "count" fark seçer.
## Dönen her fark: {item, way, at (0..1), radius (genişliğe oranı)}.
static func plan(scene: String, count: int) -> Array[Dictionary]:
	var order: Array[int] = []
	for i in (ITEMS[scene] as Array).size():
		if not (ITEMS[scene][i][4] as Array).is_empty():
			order.append(i)
	order.shuffle()
	var chosen: Array[Dictionary] = []
	for i in order:
		var spot := _spot_of(scene, ITEMS[scene][i])
		var free := chosen.all(func(other: Dictionary) -> bool:
			var gap: Vector2 = (other.at - spot.at) * Vector2(1.0, float(SIZE.y) / SIZE.x)
			return gap.length() > 0.17
		)
		if not free:
			continue
		chosen.append({"item": i, "way": (ITEMS[scene][i][4] as Array).pick_random(), "at": spot.at, "radius": spot.radius})
		if chosen.size() >= count:
			break
	return chosen


## Nesnenin fotoğraftaki yeri: modelin ortası kameradan izdüşürülür.
static func _spot_of(scene: String, item: Array) -> Dictionary:
	var box := _bounds(item[0])
	var place := Transform3D(Basis(Vector3.UP, deg_to_rad(item[2])).scaled(Vector3.ONE * float(item[3])), item[1])
	var view: Array = VIEWS[scene]
	var eye := Transform3D(Basis.IDENTITY, view[1]).looking_at(view[2])
	var zoom := 1.0 / tan(deg_to_rad(float(view[3])) * 0.5)
	var low := Vector2.INF
	var high := -Vector2.INF
	for i in 8:
		var corner := eye.affine_inverse() * (place * box.get_endpoint(i))
		var flat := Vector2(corner.x * zoom / -corner.z * SIZE.y / SIZE.x, -corner.y * zoom / -corner.z) * 0.5 + Vector2(0.5, 0.5)
		low = low.min(flat)
		high = high.max(flat)
	low = low.clamp(Vector2.ZERO, Vector2.ONE)
	high = high.clamp(Vector2.ZERO, Vector2.ONE)
	var wide := maxf(high.x - low.x, (high.y - low.y) * SIZE.y / SIZE.x) * 0.5
	return {"at": (low + high) * 0.5, "radius": clampf(wide * 1.12, 0.072, 0.15)}


static func _bounds(model: String) -> AABB:
	var node := Assets.model(model)
	var total := AABB()
	for part in Assets.meshes_in(node):
		var place := Transform3D.IDENTITY
		var walk: Node = part
		while walk != node and walk is Node3D:
			place = (walk as Node3D).transform * place
			walk = walk.get_parent()
		var box := place * part.get_aabb()
		total = box if total.size == Vector3.ZERO else total.merge(box)
	node.free()
	return total


func _build(scene: String, changes: Dictionary) -> void:
	_root = Node3D.new()
	add_child(_root)
	var view: Array = VIEWS[scene]
	Look.apply(_root, view[0], {"shadow_distance": 34.0})
	camera = Camera3D.new()
	camera.fov = view[3]
	_root.add_child(camera)
	camera.look_at_from_position(view[1], view[2])
	match scene:
		"garden":
			Decor.ground(_root, 160.0, 0.0, Color("#7fd45f"), Color("#6cc850"), Color("#95e072"))
			_strip(Vector3(-2.0, 0.0, 1.2), Vector2(2.0, 13.0), Color("#e0bd8a"), 24)
		"beach":
			Decor.sea(_root, 0.0)
			var sand := Shapes.instance(_root, Shapes.slab(Shapes.circle(1.0, 64), 0.05, 0.02), Assets.tinted("matte", Color("#f0cd8b")), Vector3(0, 0.0, 4.4))
			sand.rotation.x = -PI * 0.5
			sand.scale = Vector3(13.0, 6.6, 10.0)
		"room":
			Playroom.build(_root, -3.4)
		"fair":
			Decor.ground(_root, 160.0, 0.0, Color("#7ccf7a"), Color("#6cc06f"), Color("#93dc88"))
			_strip(Vector3(0.0, 0.0, 1.6), Vector2(30.0, 3.4), Color("#e9b98f"), 0)
	for i in (ITEMS[scene] as Array).size():
		_place(scene, ITEMS[scene][i], String(changes.get(i, "")))


func _strip(at: Vector3, side: Vector2, color: Color, yaw: float) -> void:
	var path := Shapes.instance(_root, Shapes.slab(Shapes.rounded(side.x, side.y, 0.6), 0.06, 0.02), Assets.tinted("matte", color), at)
	path.rotation = Vector3(-PI * 0.5, deg_to_rad(yaw), 0)


func _place(scene: String, item: Array, way: String) -> void:
	if way == "gone":
		return
	var turn := float(item[2]) + (180.0 if way == "flip" else 0.0)
	var side := float(item[3]) * float({"big": 1.6, "small": 0.55}.get(way, 1.0))
	if item[0] == "friend":
		var outfit: Dictionary = (OUTFITS[scene][0] as Dictionary).duplicate()
		if way == "dress":
			outfit.merge(OUTFITS[scene][1 + randi() % 3], true)
		var pal := Friend.create(outfit)
		_root.add_child(pal)
		pal.position = item[1]
		pal.rotation.y = deg_to_rad(turn)
		pal.scale = Vector3.ONE * side
		pal.ready.connect(pal.pose.bind("wave", 0.35))
		return
	var model := way.trim_prefix("swap:") if way.begins_with("swap:") else String(item[0])
	var node := Decor.put(_root, model, item[1], turn, side)
	var base: Color = item[5] if item.size() > 5 else Color.WHITE
	if base != Color.WHITE:
		Assets.tint_model(node, base, "gloss")
	if way.begins_with("hue:"):
		var paint := ShaderMaterial.new()
		paint.shader = load("res://shaders/recolor.gdshader")
		paint.set_shader_parameter("turn", float(way.trim_prefix("hue:")))
		paint.set_shader_parameter("tint", base)
		for part in Assets.meshes_in(node):
			for i in part.mesh.get_surface_count():
				var kind := Assets.kind_of(part.mesh.surface_get_material(i))
				if not kind in ["emit", "glass", "face"] and (base == Color.WHITE or kind == "gloss"):
					part.set_surface_override_material(i, paint)


## Fotoğrafı çeker; resim hazır olunca sahneyi bırakıp kendini siler.
func shoot() -> Texture2D:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 3:
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var image := get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if image == null:
		image = Image.create(8, 6, false, Image.FORMAT_RGB8)
	image.generate_mipmaps()
	var picture := ImageTexture.create_from_image(image)
	queue_free()
	return picture
