class_name LogoStage
extends SubViewport
## Noirlang logosunun 3B sahnesi: kendi ışığı ve kamerası vardır, zemini saydamdır.
## Açılış ekranı ve art_src/render_brand.gd (motorun ilk resmi) aynı sahneyi çizer; geçiş bu yüzden görünmez.

const SIDE := 960

## Salınan taşıyıcı ve içinde kendi çevresinde dönebilen logo.
var holder := Node3D.new()
var logo: Node3D
var letters := ShaderMaterial.new()


func _init() -> void:
	size = Vector2i(SIDE, SIDE)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e6e0ff")
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -30, 0)
	sun.light_color = Color("#fff2d6")
	sun.light_energy = 0.5 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.0
	add_child(sun)
	logo = Assets.model("noirlang_logo")
	holder.add_child(logo)
	add_child(holder)
	letters.shader = load("res://shaders/logo_fill.gdshader")
	(logo.find_child("Letters", true, false) as MeshInstance3D).material_override = letters
	var cam := Camera3D.new()
	cam.fov = 24.0
	add_child(cam)
	cam.position = Vector3(0, 0, 8.4)
	cam.current = true
