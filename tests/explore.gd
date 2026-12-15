extends SceneTree
var g := preload("res://scripts/core/main.gd").new()

func _initialize() -> void:
	g.testing=true
	root.add_child(g)
	await process_frame
	g.start(731,{})
	g.set_physics_process(false)
	g.player.active=false
	await physics_frame
	var sites := g.world.sites
	assert(sites.boxes.size()==4)
	for i in 4:
		var site: Node3D=sites.places[i]
		var chest: Node3D=sites.boxes[i]
		var foot := site.to_global(Vector3(-.4,0,.8))
		g.player.position=Vector3(foot.x,g.world.surface(foot.x,foot.z)+.05,foot.z)
		g.camp.tick(g)
		sites.visit(g)
		assert(sites.discovered.has(i) and g.camp.sheltered)
		g.player.eye.look_at(chest.global_position+Vector3.UP*.32)
		g.gather.aim(g)
		print("Site ",i," ",site.position," target ",g.gather.prompt)
		assert(g.gather.target==chest)
		if i==0:
			assert(g.bag.add("wood",460))
			g.gather.collect(g,false)
			assert(not sites.searched.has(i) and g.bag.count("rope")==0)
			g.bag=g.Bag.new()
		g.gather.collect(g,false)
		assert(sites.searched.has(i))
		var inventory := g.bag.slots.duplicate(true)
		g.gather.collect(g,false)
		assert(inventory==g.bag.slots)
	assert(g.save_game())
	g.action("continue")
	assert(g.world.sites.searched.size()==4 and g.world.sites.discovered.size()==4)
	assert(g.bag.count("rope")==1 and g.bag.count("water")==3)
	for box: Node3D in g.world.sites.boxes:
		assert(is_equal_approx(box.get_node("Lid").rotation.x,-1.89))
	print("PASS four visible caches, full pack rollback, discovery, no duplicate loot, restore")
	g.shutdown()
