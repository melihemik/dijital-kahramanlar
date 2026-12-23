extends Node
## Kendi ürettiğimiz 3B modellerin, simgelerin ve ortak malzemelerin deposu.
## GLB'lerdeki malzemeler yalnızca bir yüzey adı taşır ("m_satin" gibi); gerçek malzeme
## burada bir kez kurulur ve bütün modeller tarafından paylaşılır.

const MODEL_DIR := "res://assets/models/"
const PICTURE_DIRS: Array[String] = ["res://assets/images/ui/", "res://assets/images/cards/"]
## Uzaktan bakınca öbürleri kadar sadeleştirilmeyen modeller: yüzler (çocuk onları yüzünden tanır), kabarık
## ağaç tepeleri ve büyük gövdesinde küçük yuvarlak parçalar taşıyanlar (ampul, düğme); yoksa köşeli görünürler.
const DETAILED := [
	"hero_a", "hero_b", "friend", "teddy", "worm_head", "vault", "mail_robot", "crab", "car",
	"virus_chase", "virus_patrol", "virus_ambush", "virus_corner",
	"pal_tablet", "pal_phone", "pal_laptop", "pal_console", "pal_watch",
	"stage_arch", "valance", "match_board", "balloon", "mushroom", "magic_cup", "power_shield", "tool_fan", "toy_rocket", "rainbow",
	"tree_a", "tree_b", "tree_pink", "tree_apple",
	"door_house", "room_window", "tent_a", "tent_b", "puzzle_frame", "clinic_bed", "claw", "magic_hat",
]
## Üçgeni bundan az olan modeller de ayrıntılı kalır: sadeleştirmek az kazandırır, çok bozar.
const LIGHT := 4000
const DETAIL := 3.0

var _scenes := {}
## Ayrıntılı kalacak modeller (ad kümesi).
var _keen := {}
var _pictures := {}
var _materials := {}
var _tinted := {}
## Arka planda yüklenen dosyalar ve bunlardan depoya alınanların sayısı.
var _wanted: Array[String] = []
var _stored := 0


## Modelin yeni bir kopyasını verir.
func model(model_name: String) -> Node3D:
	var scene := _scene(model_name)
	if scene == null:
		push_error("Model bulunamadı: " + model_name)
		return Node3D.new()
	var copy := scene.instantiate() as Node3D
	if _keen.has(model_name):
		for part in _mesh_nodes(copy):
			part.lod_bias = DETAIL
	return copy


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
	var scene := _loaded(MODEL_DIR + model_name + ".glb") as PackedScene
	if scene != null and (_dress(scene) < LIGHT or model_name in DETAILED or model_name.begins_with("hat_")):
		_keen[model_name] = true
	_scenes[model_name] = scene
	return scene


## Simge ya da kart resmi (yoksa null). Bir kez yüklenir ve bellekte kalır; ekran açılırken yüklenmesi beklenmez.
func picture(picture_name: String) -> Texture2D:
	if not _pictures.has(picture_name):
		_pictures[picture_name] = null
		for folder in PICTURE_DIRS:
			var found := _loaded(folder + picture_name + ".png") as Texture2D
			if found != null:
				_pictures[picture_name] = found
				break
	return _pictures[picture_name]


## Arka planda yüklenen dosyayı alır; istenmemişse hemen yükler.
func _loaded(path: String) -> Resource:
	var status := ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS or status == ResourceLoader.THREAD_LOAD_LOADED:
		return ResourceLoader.load_threaded_get(path)
	return load(path) if ResourceLoader.exists(path) else null


## İçe aktarılan ağların yüzeylerine ortak malzemeleri takar (ağ kaynağı paylaşıldığı için bir kez yeterli).
## Modelin üçgen sayısını verir.
func _dress(scene: PackedScene) -> int:
	var root := scene.instantiate()
	var corners := 0
	for node in _mesh_nodes(root):
		var target := node.mesh
		for surface in target.get_surface_count():
			var current := target.surface_get_material(surface)
			var kind := String(current.resource_name).trim_prefix("m_") if current else "satin"
			target.surface_set_material(surface, material(kind))
			corners += (target as ArrayMesh).surface_get_array_index_len(surface)
	root.free()
	return int(corners / 3.0)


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

## Bütün modelleri ve simgeleri yüklemeye başlar.
func preload_all() -> void:
	for folder: String in [MODEL_DIR] + PICTURE_DIRS:
		for file in ResourceLoader.list_directory(folder):
			if file.get_extension() in ["glb", "png"] and ResourceLoader.load_threaded_request(folder + file) == OK:
				_wanted.append(folder + file)


## Yüklenme oranı (0..1). Her karede çağrılır; bitenleri, açılış takılmasın diye azar azar depoya alır.
func preload_progress() -> float:
	var began := Time.get_ticks_usec()
	while _stored < _wanted.size() and Time.get_ticks_usec() - began < 5000:
		var path := _wanted[_stored]
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			break
		if path.begins_with(MODEL_DIR):
			_scene(path.get_file().get_basename())
		else:
			picture(path.get_file().get_basename())
		_stored += 1
	return 1.0 if _wanted.is_empty() else float(_stored) / float(_wanted.size())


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
		"cloth", "drape", "leaf":
			return _shader_material("res://shaders/%s.gdshader" % kind)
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
		"gloss", "shine":
			# "shine" gölge almaz: dik ışığın altındaki dik duvarda kendi gölgesinin kenarı yırtık görünürdü.
			m.disable_receive_shadows = kind == "shine"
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
