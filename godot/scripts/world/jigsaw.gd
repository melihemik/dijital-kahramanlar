class_name Jigsaw
## Çalışma anında kesilen gerçek yapboz parçaları: komşu kenarlar birbirine tam oturur.

## Bir kenarın dişi (x: kenar boyunca, y: dışarı doğru; kenar uzunluğu 1).
const TOOTH := [
	Vector2(0, 0), Vector2(0.20, -0.012), Vector2(0.34, -0.010), Vector2(0.415, 0.010), Vector2(0.430, 0.055), Vector2(0.400, 0.105),
	Vector2(0.378, 0.165), Vector2(0.400, 0.230), Vector2(0.455, 0.268), Vector2(0.5, 0.275), Vector2(0.545, 0.268), Vector2(0.600, 0.230),
	Vector2(0.622, 0.165), Vector2(0.600, 0.105), Vector2(0.570, 0.055), Vector2(0.585, 0.010), Vector2(0.66, -0.010), Vector2(0.80, -0.012), Vector2(1, 0),
]
const DETAIL := 4

static var _curve := PackedVector2Array()


static func _tooth() -> PackedVector2Array:
	if _curve.is_empty():
		for i in TOOTH.size() - 1:
			var a: Vector2 = TOOTH[maxi(0, i - 1)]
			var b: Vector2 = TOOTH[i]
			var c: Vector2 = TOOTH[i + 1]
			var d: Vector2 = TOOTH[mini(TOOTH.size() - 1, i + 2)]
			for k in DETAIL:
				_curve.append(b.cubic_interpolate(c, a, d, float(k) / DETAIL))
	return _curve


## Parça çerçeveleri (saat yönünün tersine, merkezi 0): sırası satır satır, soldan sağa.
static func outlines(cols: int, rows: int, cell: float, seed_value: int) -> Array[PackedVector2Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# Dikey ve yatay iç kenarların diş yönleri
	var upright := {}
	var level := {}
	for y in rows:
		for x in cols:
			upright[Vector2i(x, y)] = 1.0 if rng.randf() < 0.5 else -1.0
			level[Vector2i(x, y)] = 1.0 if rng.randf() < 0.5 else -1.0
	var result: Array[PackedVector2Array] = []
	for y in rows:
		for x in cols:
			var points := PackedVector2Array()
			var h := cell * 0.5
			var bottom: float = 0.0 if y == rows - 1 else level[Vector2i(x, y)]
			var right: float = 0.0 if x == cols - 1 else upright[Vector2i(x, y)]
			var top: float = 0.0 if y == 0 else -level[Vector2i(x, y - 1)]
			var left: float = 0.0 if x == 0 else -upright[Vector2i(x - 1, y)]
			_edge(points, Vector2(-h, -h), Vector2(1, 0), Vector2(0, -1), cell, bottom)
			_edge(points, Vector2(h, -h), Vector2(0, 1), Vector2(1, 0), cell, right)
			_edge(points, Vector2(h, h), Vector2(-1, 0), Vector2(0, 1), cell, top)
			_edge(points, Vector2(-h, h), Vector2(0, -1), Vector2(-1, 0), cell, left)
			result.append(points)
	return result


## Köşeden başlayıp along yönünde giden kenarı ekler; way: 1 dişli, -1 yuvalı, 0 düz.
static func _edge(points: PackedVector2Array, from: Vector2, along: Vector2, outward: Vector2, cell: float, way: float) -> void:
	if way == 0.0:
		points.append(from)
		points.append(from + along * cell * 0.5)
		return
	for p in _tooth():
		points.append(from + (along * p.x + outward * p.y * way) * cell)


## Resmin ortadan kare kırpılmış hâlini gösteren yüz malzemesi.
static func picture_material(texture: Texture2D, glow: float = 0.16) -> StandardMaterial3D:
	var size := texture.get_size()
	var side := minf(size.x, size.y)
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture
	m.uv1_scale = Vector3(side / size.x, side / size.y, 1)
	m.uv1_offset = Vector3((size.x - side) * 0.5 / size.x, (size.y - side) * 0.5 / size.y, 0)
	m.roughness = 0.42
	m.metallic_specular = 0.35
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.emission_enabled = true
	m.emission_texture = texture
	m.emission = Color.BLACK
	m.emission_energy_multiplier = glow
	m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	return m


## Tek parça: ön yüzünde resmin kendi bölümü, yanlarında karton rengi.
static func piece(outline: PackedVector2Array, column: int, row: int, cols: int, rows: int, cell: float, depth: float, face: Material, side: Material) -> MeshInstance3D:
	var middle := Vector2((column + 0.5) * cell, (rows - row - 0.5) * cell)
	var node := MeshInstance3D.new()
	# Pah, dişin boynundan ince kalmalı; yoksa küçük parçaların yüzü üçgenlenemez.
	node.mesh = Shapes.slab(outline, depth, minf(minf(0.05, depth * 0.35), cell * 0.028), Rect2(-middle, Vector2(cols, rows) * cell), 2)
	node.set_surface_override_material(0, face)
	node.set_surface_override_material(1, side)
	return node


## Birleştirilmiş, ayakta duran küçük resim (zorluk seçiminde kullanılır).
static func picture(texture: Texture2D, cols: int, rows: int, side: float, depth: float = 0.16, seed_value: int = 5) -> Node3D:
	var root := Node3D.new()
	var cell := side / cols
	var face := picture_material(texture)
	var edge := Assets.tinted("matte", Color("#f3dcb8"))
	var shapes := outlines(cols, rows, cell, seed_value)
	for y in rows:
		for x in cols:
			var node := piece(shapes[y * cols + x], x, y, cols, rows, cell, depth, face, edge)
			node.position = Vector3((x + 0.5) * cell - side * 0.5, side * 0.5 - (y + 0.5) * cell, 0)
			node.scale = Vector3(0.985, 0.985, 1.0)
			root.add_child(node)
	return root


## Oyuncu resimleri: res:// ya da kullanıcının eklediği dosya.
static func load_picture(group_key: String) -> Texture2D:
	var pool := Game.puzzle_image_pool(group_key)
	var path := String(pool[randi() % pool.size()]) if not pool.is_empty() else String(QuestionBank.PUZZLE_IMAGE_POOLS.A[0])
	var texture: Texture2D = null
	if path.begins_with("res://"):
		texture = load(path)
	else:
		var image := Image.load_from_file(path)
		if image != null and not image.is_empty():
			image.generate_mipmaps()
			texture = ImageTexture.create_from_image(image)
	return texture if texture != null else load(QuestionBank.PUZZLE_IMAGE_POOLS.A[0])
