extends SceneTree
## Generate complete worlds through the normal entry point, using a test profile.
const KEYS := [1,731,39,19457,99,21117035,123456,452,735476344,2147483646]
var game := preload("res://scripts/core/main.gd").new()

func _initialize() -> void:
	game.testing=true
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	for key: int in KEYS:
		var now := Time.get_ticks_msec()
		game.start(key,{})
		var ms := Time.get_ticks_msec()-now
		var w := game.world
		var resources := game.Bag.new()
		var drinkable := false
		for obj: Node3D in w.nodes.values():
			var kind: String=obj.get_meta("kind")
			var p := obj.position
			assert(w.surface(p.x,p.z)>.02,"seed %d underwater %s at %s"%[key,kind,p])
			if p.length()<26. and kind not in ["tree","ore"]: assert(resources.add(kind))
		for i in w.field.values.size():
			if w.field.values[i]<0.:
				var x: int=(i%257)*2-256
				var z: int=(i/257)*2-256
				assert(x>=-48 and x<=52,"Water outside the mesh, seed %d"%key)
				if x*x+z*z<26*26: drinkable=true
		assert(drinkable)
		for pet in game.wildlife:
			assert(pet.position.y>.0,"seed %d underwater animal"%key)
		assert(resources.count("berry")>0 and resources.count("mushroom")>0)
		for item: String in ["axe","fire","rope","shelter"]:
			assert(resources.craft(item),"seed %d insufficient supplies for %s"%[key,item])
		print("Seed ",key," · ",w.nodes.size()," resources · ",ms," ms")
		await process_frame
	print("PASS 10 seeds, dry resources and animals, water, food and camp supplies in 26 m")
	game.shutdown()
