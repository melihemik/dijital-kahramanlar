class_name Playroom
## Çocuk odası: parke, yıldızlı duvar, pencere, kitap rafı, oyuncak dolabı, halı.


static func build(world: Node3D, wall_z: float = -3.4) -> void:
	Decor.plane(world, Vector2(60, 40), Vector3(0, 0, 8), Decor.shader("stage_floor", {
		"color_a": Color("#f2b877"), "color_b": Color("#e8a662"), "gap": Color("#b06a35"), "plank": Vector2(0.95, 5.5), "gloss": 0.45,
	}))
	var wall := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(60, 18)
	wall.mesh = sheet
	wall.material_override = Decor.shader("wallpaper")
	wall.position = Vector3(0, 9, wall_z)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(wall)
	var trim := Decor.solid(Color("#ffffff"), 0.45)
	for strip: Array in [[2.4, 0.16, 0.14], [0.16, 0.32, 0.12]]:
		var bar := BoxMesh.new()
		bar.size = Vector3(60, strip[1], strip[2])
		Shapes.instance(world, bar, trim, Vector3(0, strip[0], wall_z + 0.05))


static func furnish(world: Node3D, wall_z: float = -3.4) -> void:
	Decor.put(world, "room_window", Vector3(-7.7, 5.5, wall_z + 0.05), 0, 1.25)
	Decor.put(world, "wall_shelf", Vector3(7.5, 5.3, wall_z + 0.05), 0, 1.15)
	Decor.put(world, "toy_cabinet", Vector3(8.0, 0, wall_z + 0.75), 0, 1.15)
	Decor.put(world, "teddy", Vector3(7.0, 2.38, wall_z + 0.8), -8, 1.05)
	Decor.put(world, "toy_rocket", Vector3(9.0, 2.38, wall_z + 0.75), 0, 1.0)
	Decor.put(world, "plant_pot", Vector3(-10.4, 0, wall_z + 0.9), 0, 1.7)
	Decor.put(world, "toy_blocks", Vector3(-7.2, 0, wall_z + 1.2), 16, 1.5)
	Decor.put(world, "rug", Vector3(0, 0.01, 4.2), 0, 1.5)
