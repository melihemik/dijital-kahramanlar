class_name Warmup
## Ekran kartı bir malzemeyi ilk çizdiği karede derler; oyunun ortasında olursa telefonda bir an takılma demektir.
## Perde kapalıyken oyunda görünebilecek her malzemeden küçücük bir örnek çizilir ve derleme orada biter.

## Malzemenin ayrı derlenmesine yol açan özellikler.
const TRAITS: Array[String] = [
	"transparency", "shading_mode", "blend_mode", "cull_mode", "diffuse_mode", "specular_mode", "depth_draw_mode", "billboard_mode", "texture_filter",
	"vertex_color_use_as_albedo", "emission_enabled", "emission_operator", "rim_enabled", "clearcoat_enabled",
]

## Son sahnede hazırlanan malzemelerin anahtarları; duman denemesi eksik kalanı bununla yakalar.
static var prepared := {}


## Sahnedeki (gizli olanlar da) ve oyun sürerken ortaya çıkacak malzemeleri çizdirir. Perde kapalıyken beklenir.
static func run(screen: Node) -> void:
	var tree := screen.get_tree()
	var cam := screen.get_viewport().get_camera_3d()
	if cam == null or not screen.is_ancestor_of(cam):
		return
	var paints := _paints(screen)
	# Işığın değdiği yüzey ayrıca derlenir: lambası olan sahnede örnekler hem uzakta hem kendi küçük lambasının altında durur.
	var lamps := {}
	for light: Light3D in screen.find_children("*", "Light3D", true, false):
		if not light is DirectionalLight3D:
			lamps[light.get_class()] = true
	var groups: Array[Node3D] = [_group(cam, 1.0 if lamps.is_empty() else cam.far * 0.5)]
	for kind: String in lamps:
		var group := _group(cam, 1.0)
		var lamp := ClassDB.instantiate(kind) as Light3D
		lamp.light_energy = 0.0
		lamp.set("omni_range" if kind == "OmniLight3D" else "spot_range", 0.4)
		lamp.position.z = 0.2
		group.add_child(lamp)
		groups.append(group)
	var batch := 8
	var done := 0
	while done < paints.size():
		var began := Time.get_ticks_msec()
		for paint: Array in paints.slice(done, done + batch):
			for group in groups:
				group.add_child(_sample(paint, done))
			done += 1
		await tree.process_frame
		# Derleme uzun sürüyorsa azar azar gidilir; perdedeki simge zıplamayı sürdürür.
		batch = 8 if Time.get_ticks_msec() - began < 40 else 2
	await tree.process_frame
	for group in groups:
		group.queue_free()


## Arayüzün özel boyaları (panel, buzlu cam, desen); açılışta bir kez, verilen düzlemin arkasında çizilir.
static func flat(cover: Control) -> void:
	for path: String in ["ui_panel", "frost", "pattern_back"]:
		var speck := ColorRect.new()
		var paint := ShaderMaterial.new()
		paint.shader = load("res://shaders/%s.gdshader" % path)
		speck.material = paint
		speck.size = Vector2(4, 4)
		speck.show_behind_parent = true
		speck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cover.add_child(speck)


static func _group(cam: Camera3D, distance: float) -> Node3D:
	var group := Node3D.new()
	cam.add_child(group)
	group.position.z = -distance
	group.scale = Vector3.ONE * distance * 0.01
	return group


## Örnek düğümü: çoklu çizilen (parçacık, çim) malzemeler ayrı derlendiği için öyle çizilir.
static func _sample(paint: Array, index: int) -> Node3D:
	var node: Node3D
	if paint[0] is Callable:
		node = (paint[0] as Callable).call()
	else:
		var quad := QuadMesh.new()
		if paint[1]:
			var crowd := MultiMesh.new()
			crowd.transform_format = MultiMesh.TRANSFORM_3D
			crowd.use_colors = true
			crowd.use_custom_data = true
			crowd.mesh = quad
			crowd.instance_count = 1
			crowd.set_instance_transform(0, Transform3D.IDENTITY)
			node = MultiMeshInstance3D.new()
			(node as MultiMeshInstance3D).multimesh = crowd
		else:
			node = MeshInstance3D.new()
			(node as MeshInstance3D).mesh = quad
		(node as GeometryInstance3D).material_override = paint[0]
	@warning_ignore("integer_division")
	node.position = Vector3(index % 9 - 4, index / 9 - 4, 0) * 1.4
	return node


## Sahnedeki yüzeylerin malzemeleri: anahtar -> [malzeme, çoklu mu]. shown: yalnızca şu an görünenler.
static func paints_in(screen: Node, shown: bool = false) -> Dictionary:
	var found := {}
	for node: GeometryInstance3D in screen.find_children("*", "GeometryInstance3D", true, false):
		if shown and not node.is_visible_in_tree():
			continue
		var many := node is MultiMeshInstance3D or node is CPUParticles3D
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
			mesh = (node as MultiMeshInstance3D).multimesh.mesh
		elif node is CPUParticles3D:
			mesh = (node as CPUParticles3D).mesh
		if mesh == null:
			continue
		if node.material_override != null:
			_want(found, node.material_override, many)
			continue
		for i in mesh.get_surface_count():
			_want(found, (node as MeshInstance3D).get_active_material(i) if node is MeshInstance3D else mesh.surface_get_material(i), many)
	return found


static func _paints(screen: Node) -> Array:
	var found := paints_in(screen)
	# Oyun sürerken eklenen modeller, parçacıklar, halkalar, simgeler ve yazılar
	for kind: String in ["satin", "matte", "gloss", "metal", "emit", "glass"]:
		_want(found, Assets.material(kind))
	for kind: String in ["satin", "matte", "gloss"]:
		_want(found, Assets.glowing(kind, Color.WHITE))
	for lit: bool in [true, false]:
		_want(found, Fx.paint(lit), true)
	_want(found, Fx.paper(), true)
	_want(found, Fx.ring_paint())
	_want(found, Decor.solid(Color.WHITE))
	if screen.has_method("later_paints"):
		for paint: Material in screen.call("later_paints"):
			_want(found, paint)
	prepared = found
	var list := found.values()
	list.append([Stickers.sprite.bind("star", 1.0), false])
	list.append([TextBoard.written.bind("a", 1.0, Color.WHITE), false])
	return list


static func _want(found: Dictionary, paint: Material, many: bool = false) -> void:
	if paint == null:
		return
	var key := str(many)
	if paint is ShaderMaterial:
		key += (paint as ShaderMaterial).shader.resource_path
	else:
		for item in TRAITS:
			key += "," + str(paint.get(item))
		for item: String in ["albedo_texture", "emission_texture"]:
			key += "," + str(paint.get(item) != null)
	if not found.has(key):
		found[key] = [paint, many]
