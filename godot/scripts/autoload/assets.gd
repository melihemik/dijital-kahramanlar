extends Node
## Kendi ürettiğimiz 3B modellerin ve ortak malzemelerin deposu.
## GLB'lerdeki malzemeler yalnızca bir yüzey adı taşır ("m_satin" gibi); gerçek malzeme
## burada bir kez kurulur ve bütün modeller tarafından paylaşılır.

const MODEL_DIR := "res://assets/models/"

var _scenes := {}
var _materials := {}
var _tinted := {}
var _wanted: Array[String] = []


## Modelin yeni bir kopyasını verir.
func model(model_name: String) -> Node3D:
	var scene := _scene(model_name)
	if scene == null:
		push_error("Model bulunamadı: " + model_name)
		return Node3D.new()
	return scene.instantiate() as Node3D


## Tek parçalı modellerin ağını verir (MultiMesh ve parçacıklar için).
func mesh(model_name: String, node_name: String = "") -> Mesh:
	var root := model(model_name)
	var found: Mesh = null
	for node in _mesh_nodes(root):
		if node_name == "" or node.name == node_name:
			found = node.mesh
			break
	root.free()
	return found


func has_model(model_name: String) -> bool:
	return ResourceLoader.exists(MODEL_DIR + model_name + ".glb")


func _scene(model_name: String) -> PackedScene:
	if _scenes.has(model_name):
		return _scenes[model_name]
	var path := MODEL_DIR + model_name + ".glb"
	var scene: PackedScene = null
	var status := ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS or status == ResourceLoader.THREAD_LOAD_LOADED:
		scene = ResourceLoader.load_threaded_get(path)
	elif ResourceLoader.exists(path):
		scene = load(path)
	if scene != null:
		_dress(scene)
	_scenes[model_name] = scene
	return scene


## İçe aktarılan ağların yüzeylerine ortak malzemeleri takar (ağ kaynağı paylaşıldığı için bir kez yeterli).
func _dress(scene: PackedScene) -> void:
	var root := scene.instantiate()
	for node in _mesh_nodes(root):
		var target := node.mesh
		for surface in target.get_surface_count():
			var current := target.surface_get_material(surface)
			var kind := String(current.resource_name).trim_prefix("m_") if current else "satin"
			target.surface_set_material(surface, material(kind))
	root.free()


func _mesh_nodes(root: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D and node.mesh != null:
			result.append(node)
		stack.append_array(node.get_children())
	return result


# ---------------------------------------------------------------------------
# Arka planda yükleme
# ---------------------------------------------------------------------------

func preload_models(names: Array) -> void:
	for model_name in names:
		var path := MODEL_DIR + String(model_name) + ".glb"
		if _scenes.has(model_name) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path) == OK:
			_wanted.append(model_name)


func all_model_names() -> Array[String]:
	var names: Array[String] = []
	for file in ResourceLoader.list_directory(MODEL_DIR):
		if file.ends_with(".glb"):
			names.append(file.trim_suffix(".glb"))
	return names


## İstenen modellerin yüklenme oranı (0..1); biten modeller depoya alınır.
func preload_progress() -> float:
	if _wanted.is_empty():
		return 1.0
	var done := 0
	for model_name in _wanted:
		if _scenes.has(model_name):
			done += 1
			continue
		var status := ResourceLoader.load_threaded_get_status(MODEL_DIR + model_name + ".glb")
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_scene(model_name)
			done += 1
			break
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_scenes[model_name] = null
			done += 1
	return float(done) / float(_wanted.size())


# ---------------------------------------------------------------------------
# Malzemeler
# ---------------------------------------------------------------------------

func material(kind: String) -> Material:
	if not _materials.has(kind):
		_materials[kind] = _make_material(kind)
	return _materials[kind]


## Ortak malzemenin renkle çarpılmış kopyası (aynı renk için tek kopya).
func tinted(kind: String, color: Color) -> Material:
	var key := kind + color.to_html()
	if not _tinted.has(key):
		var copy := material(kind).duplicate() as Material
		if copy is ShaderMaterial:
			copy.set_shader_parameter("tint", color)
		elif copy is StandardMaterial3D:
			copy.albedo_color = color
			if kind == "emit":
				copy.emission = color
		_tinted[key] = copy
	return _tinted[key]


## Kendi renginde hafifçe ışıyan kopya (balon, kart, işaret gibi öne çıkması gerekenler).
func glowing(kind: String, color: Color, strength: float = 0.25) -> StandardMaterial3D:
	var key := "%s*%s*%.2f" % [kind, color.to_html(), strength]
	if not _tinted.has(key):
		var copy := material(kind).duplicate() as StandardMaterial3D
		copy.albedo_color = color
		copy.emission_enabled = true
		copy.emission = color
		copy.emission_energy_multiplier = strength
		_tinted[key] = copy
	return _tinted[key]


## Bir modelin bütün parçalarını (ya da yalnızca verilen türdeki yüzeyleri) boyar.
func tint_model(root: Node, color: Color, only_kind: String = "") -> void:
	for node in _mesh_nodes(root):
		for surface in node.mesh.get_surface_count():
			var kind := kind_of(node.mesh.surface_get_material(surface))
			if only_kind == "" or kind == only_kind:
				node.set_surface_override_material(surface, tinted(kind, color))


func glow_model(root: Node, color: Color, strength: float = 0.25) -> void:
	for node in _mesh_nodes(root):
		for surface in node.mesh.get_surface_count():
			node.set_surface_override_material(surface, glowing(kind_of(node.mesh.surface_get_material(surface)), color, strength))


func kind_of(value: Material) -> String:
	for kind in _materials:
		if _materials[kind] == value:
			return kind
	return "satin"


func meshes_in(root: Node) -> Array[MeshInstance3D]:
	return _mesh_nodes(root)


func _make_material(kind: String) -> Material:
	match kind:
		"cloth":
			return _shader_material("res://shaders/cloth.gdshader")
		"leaf":
			return _shader_material("res://shaders/leaf.gdshader")
		"face":
			return _shader_material("res://shaders/face_screen.gdshader")
	var m := StandardMaterial3D.new()
	m.resource_name = kind
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.roughness = 0.45
	m.metallic_specular = 0.45
	m.rim_enabled = true
	m.rim = 0.28
	m.rim_tint = 0.65
	match kind:
		"matte":
			m.roughness = 0.88
			m.metallic_specular = 0.2
			m.rim = 0.22
			m.rim_tint = 0.8
		"gloss":
			m.roughness = 0.2
			m.metallic_specular = 0.55
			m.clearcoat_enabled = true
			m.clearcoat = 0.7
			m.clearcoat_roughness = 0.12
		"metal":
			# Yarı metal: gökyüzünü yansıtır ama altın sarısı kalır.
			m.metallic = 0.42
			m.roughness = 0.3
			m.metallic_specular = 0.7
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
			m.rim_enabled = false
		"emit":
			m.emission_enabled = true
			m.emission = Color.WHITE
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.rim_enabled = false
		"glass":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(1, 1, 1, 0.3)
			m.roughness = 0.05
			m.metallic_specular = 0.8
			m.rim = 0.9
			m.rim_tint = 0.2
	return m


func _shader_material(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m
