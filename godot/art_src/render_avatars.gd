extends SceneTree
## Takım rozetlerindeki kahraman yüzlerini oyunun kendi motoruyla saydam zemine işler.
##   godot --path godot -s godot/art_src/render_avatars.gd

const SHOTS := [
	["avatar_a", "hero_a", "normal"], ["avatar_a_happy", "hero_a", "happy"], ["avatar_a_sad", "hero_a", "sad"],
	["avatar_b", "hero_b", "normal"], ["avatar_b_happy", "hero_b", "happy"], ["avatar_b_sad", "hero_b", "sad"],
	["avatar_dede", "dede", "normal"],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var hero_script: GDScript = load("res://scripts/world/hero.gd")
	var view := SubViewport.new()
	view.size = Vector2i(640, 640)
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
	sun.light_energy = 1.0
	sun.light_color = Color("#fff2d6")
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 31.0
	view.add_child(cam)
	cam.current = true
	for shot in SHOTS:
		var hero: Node3D = hero_script.create(shot[1])
		view.add_child(hero)
		hero.rotation_degrees.y = 9.0
		hero.mood(shot[2])
		var tall: float = 1.52 if shot[1] == "dede" else 1.33
		cam.position = Vector3(0, tall + 0.30, 3.75)
		cam.look_at(Vector3(0, tall + 0.16, 0))
		for i in 24:
			await process_frame
			hero.look(Vector2.ZERO)
			hero.set("_next_blink", 3.0)
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		var used := image.get_used_rect()
		var side := maxi(used.size.x, mini(used.size.y, int(used.size.x * 1.12)))
		var from_x := clampi(used.get_center().x - floori(side / 2.0), 0, 640 - side)
		var top := maxi(0, used.position.y - 6)
		var crop := image.get_region(Rect2i(from_x, top, side, mini(side, 640 - top)))
		crop.resize(256, int(256.0 * crop.get_height() / crop.get_width()), Image.INTERPOLATE_LANCZOS)
		var target := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
		target.blit_rect(crop, Rect2i(0, 0, 256, 256), Vector2i(0, 0))
		target.save_png("res://assets/images/ui/%s.png" % shot[0])
		hero.queue_free()
		await process_frame
	print("avatarlar yazıldı")
	quit()
