extends SceneTree
## Uygulama simgelerini, açılış görselini ve ek yapboz resimlerini oyunun kendi modelleriyle işler.
##   godot --path godot -s godot/art_src/render_brand.gd [-- icon splash puzzles]

const BRAND := "res://assets/images/brand/"
const INNER := Color("#5fd0ff")
const OUTER := Color("#6a35e8")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var jobs := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BRAND))
	if jobs.is_empty() or jobs.has("icon"):
		await _icons()
	if jobs.is_empty() or jobs.has("splash"):
		await _splash()
	if jobs.is_empty() or jobs.has("puzzles"):
		await _puzzles()
	quit()


func _shoot(view: SubViewport, frames: int) -> Image:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	view.queue_free()
	return image


# ---------------------------------------------------------------------------
# Simgeler
# ---------------------------------------------------------------------------

## Kahramanın gülen portresi (saydam zemin).
func _portrait(side: int, zoom: float, lift: float) -> Image:
	var view := SubViewport.new()
	view.size = Vector2i(side, side)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e6ecff")
	env.ambient_light_energy = 0.92
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = env
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -34, 0)
	sun.light_color = Color("#fff2d6")
	sun.light_energy = 0.46 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.0
	view.add_child(sun)
	var hero: Node3D = (load("res://scripts/world/hero.gd") as GDScript).create("hero_a")
	view.add_child(hero)
	hero.rotation_degrees = Vector3(0, 14, 3)
	hero.mood("happy")
	var cam := Camera3D.new()
	cam.fov = 26.0
	view.add_child(cam)
	cam.position = Vector3(0, lift + 0.12, zoom)
	cam.look_at(Vector3(0, lift, 0))
	cam.current = true
	return await _shoot(view, 26)


## Ortadan dönen yumuşak ışınlar.
func _rays(p: Vector2, reach: float) -> Color:
	var from := p - Vector2(0, reach * 0.12)
	var ray := smoothstep(-0.16, 0.16, sin(from.angle() * 9.0 + 0.4))
	var color := INNER.lerp(OUTER, smoothstep(0.0, 1.0, from.length() / reach))
	return color.lerp(Color.WHITE, 0.13 * ray)


func _icons() -> void:
	# Kare tam zemin: iOS ve mağaza simgesi (saydamlık yok)
	var big := await _portrait(1024, 3.95, 1.42)
	var store := Image.create_empty(1024, 1024, false, Image.FORMAT_RGB8)
	for y in 1024:
		for x in 1024:
			var over := big.get_pixel(x, y)
			var color := _rays(Vector2(x - 512.0, y - 512.0), 720.0)
			store.set_pixel(x, y, color.lerp(Color(over.r, over.g, over.b), over.a))
	store.save_png(BRAND + "store_1024.png")
	# Masaüstü ve proje simgesi: yuvarlak köşeli oyuncak karo
	var base := store.duplicate() as Image
	base.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	var tile := Image.create_empty(512, 512, false, Image.FORMAT_RGBA8)
	var corner := 118.0
	for y in 512:
		for x in 512:
			var q := (Vector2(x - 255.5, y - 255.5)).abs() - Vector2.ONE * (250.0 - corner)
			var away := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) - corner
			var inside := clampf(0.5 - away, 0.0, 1.0)
			if inside > 0.0:
				var color := base.get_pixel(x, y).lerp(Color.WHITE, clampf(away + 16.5, 0.0, 1.0))
				tile.set_pixel(x, y, Color(color.r, color.g, color.b, inside))
	tile.save_png("res://icon.png")
	var launcher := tile.duplicate() as Image
	launcher.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	launcher.save_png(BRAND + "android_192.png")
	# Android uyarlanır simge: ön katman (güvenli alan ortadaki 2/3), arka katman, tek renk
	var front := await _portrait(1296, 6.2, 1.36)
	front.resize(432, 432, Image.INTERPOLATE_LANCZOS)
	front.save_png(BRAND + "android_front.png")
	var back := Image.create_empty(432, 432, false, Image.FORMAT_RGB8)
	var mono := Image.create_empty(432, 432, false, Image.FORMAT_RGBA8)
	for y in 432:
		for x in 432:
			back.set_pixel(x, y, _rays(Vector2(x - 216.0, y - 216.0), 290.0))
			var over := front.get_pixel(x, y)
			# Koyu yüz ekranı delik kalır; gerisi beyaz silüet olur.
			var solid := over.a * smoothstep(0.42, 0.56, over.v)
			mono.set_pixel(x, y, Color(1, 1, 1, solid))
	back.save_png(BRAND + "android_back.png")
	mono.save_png(BRAND + "android_mono.png")
	print("simgeler yazıldı")


# ---------------------------------------------------------------------------
# Açılış görseli: SplashScreen'in ilk karesiyle aynı yerde, henüz dolmamış 3B Noirlang logosu
# ---------------------------------------------------------------------------

func _splash() -> void:
	var stage: SubViewport = (load("res://scripts/ui/logo_stage.gd") as GDScript).new()
	root.add_child(stage)
	var logo := await _shoot(stage, 8)
	# Saydam sahnenin kenar renkleri saydamlıkla çarpılmış gelir; açılış resmi düz ister.
	for y in logo.get_height():
		for x in logo.get_width():
			var c := logo.get_pixel(x, y)
			if c.a > 0.0 and c.a < 1.0:
				logo.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
	var image := Image.create_empty(1920, 1080, false, Image.FORMAT_RGBA8)
	image.blit_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), (image.get_size() - logo.get_size()) / 2)
	image.save_png("res://assets/images/splash.png")
	print("açılış görseli yazıldı")


# ---------------------------------------------------------------------------
# Yapboz resimleri: Foto Dedektifi sahnelerinin gerçek hâlleri
# ---------------------------------------------------------------------------

func _puzzles() -> void:
	var kit: GDScript = load("res://scripts/games/photo_scene.gd")
	for scene: String in ["garden", "beach", "room", "fair"]:
		var shot: SubViewport = kit.create(scene)
		shot.size = Vector2i(1350, 1080)
		root.add_child(shot)
		var picture: Texture2D = await shot.shoot()
		var image := picture.get_image()
		image.clear_mipmaps()
		image.convert(Image.FORMAT_RGB8)
		image.save_jpg("res://assets/images/puzzles/c_%s.jpg" % scene, 0.92)
	print("yapboz resimleri yazıldı")
