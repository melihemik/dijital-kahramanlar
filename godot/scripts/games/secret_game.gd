class_name SecretGame
extends Level


func build_world() -> void:
	Look.apply(world, "day")
	hero = Hero.mine()
	world.add_child(hero)
