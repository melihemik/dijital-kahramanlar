extends SceneTree
## Uygulama simgesini (icon.png) ve açılış görselini (assets/images/splash.png)
## oyunun kendi modelleriyle işler.
##   godot --path godot -s godot/art_src/render_brand.gd

const ICON := 512


func _initialize() -> void:
	_run.call_deferred()


func _stage(size: Vector2i) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#dfe9ff")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = env
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_color = Color("#fff2d6")
	view.add_child(sun)
	return view


func _camera(view: SubViewport, eye: Vector3, target: Vector3, fov: float) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	view.add_child(cam)
	cam.position = eye
	cam.look_at(target)
	cam.current = true


func _shoot(view: SubViewport, frames: int) -> Image:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	view.queue_free()
	return image


func _run() -> void:
	await process_frame
	var hero_script: GDScript = load("res://scripts/world/hero.gd")
	var view := _stage(Vector2i(1024, 1024))
	for i in 2:
		var hero: Node3D = hero_script.create("hero_b" if i else "hero_a")
		view.add_child(hero)
		hero.position = Vector3(0.60 if i else -0.56, -0.10 if i else 0.0, -0.45 if i else 0.2)
		hero.rotation_degrees.y = -16 if i else 18
		hero.mood("happy")
	_camera(view, Vector3(0, 1.55, 5.05), Vector3(0, 1.32, 0), 30.0)
	_write_icon(await _shoot(view, 24))

	view = _stage(Vector2i(1500, 640))
	var logo: Node3D = (load("res://scripts/autoload/assets.gd") as GDScript).new().model("logo3d")
	view.add_child(logo)
	var box := AABB()
	for node: MeshInstance3D in logo.find_children("*", "MeshInstance3D", true, false):
		var part: AABB = node.global_transform * node.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	var middle := box.get_center()
	_camera(view, middle + Vector3(0, 0.5, 13.0), middle, rad_to_deg(2.0 * atan(maxf(box.size.y * 0.56, box.size.x * 0.54 * 640.0 / 1500.0) / 13.0)))
	var splash := await _shoot(view, 4)
	splash.save_png("res://assets/images/splash.png")
	print("simge ve açılış görseli yazıldı")
	quit()


## Yuvarlak köşeli, ışınlı zemin + iki kahraman.
func _write_icon(heroes: Image) -> void:
	heroes.resize(ICON, ICON, Image.INTERPOLATE_LANCZOS)
	var result := Image.create_empty(ICON, ICON, false, Image.FORMAT_RGBA8)
	var middle := Vector2(ICON, ICON) * 0.5
	var corner := 118.0
	for y in ICON:
		for x in ICON:
			var p := Vector2(x + 0.5, y + 0.5) - middle
			var q := p.abs() - (middle - Vector2(corner, corner) - Vector2(6, 6))
			var away := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) - corner
			var inside := clampf(0.5 - away, 0.0, 1.0)
			if inside <= 0.0:
				continue
			var from := p - Vector2(0, 30)
			var ray := smoothstep(-0.12, 0.12, sin(from.angle() * 9.0))
			var color := Color("#ffd23f").lerp(Color("#ff7ab8"), clampf(from.length() / 330.0, 0.0, 1.0))
			color = color.lerp(Color.WHITE, 0.16 * ray)
			var over := heroes.get_pixel(x, clampi(y - 22, 0, ICON - 1)) if y >= 22 else Color.TRANSPARENT
			color = Color(color.r, color.g, color.b).lerp(Color(over.r, over.g, over.b), over.a)
			# Beyaz oyuncak çerçeve
			color = color.lerp(Color.WHITE, clampf(away + 18.5, 0.0, 1.0))
			result.set_pixel(x, y, Color(color.r, color.g, color.b, inside))
	result.save_png("res://icon.png")
