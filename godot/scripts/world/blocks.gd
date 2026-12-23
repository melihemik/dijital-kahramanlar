class_name Blocks
## Harf / sayı / işaret küpleri (Şifre Kulesi).


static func create(letter: String, color: Color) -> Node3D:
	var cube := Assets.model("block")
	var body := cube.find_child("Cube", true, false) as MeshInstance3D
	body.set_surface_override_material(0, Assets.tinted("satin", color))
	for i in 4:
		var text := Label3D.new()
		text.text = letter
		text.font = Toy.BOLD
		text.font_size = 150
		text.pixel_size = 0.0047
		text.modulate = color.darkened(0.12)
		text.outline_size = 0
		text.double_sided = false
		text.position = Vector3(0, 0.02, 0.535).rotated(Vector3.UP, i * PI * 0.5)
		text.rotation.y = i * PI * 0.5
		cube.add_child(text)
	return cube
