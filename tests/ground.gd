extends SceneTree

func signature(w: Node3D,limit: int) -> String:
	var data := []
	for id: int in w.nodes:
		if id>=limit: continue
		var obj: Node3D=w.nodes[id]
		data.append([id,obj.position,obj.get_meta("kind"),obj.scale])
	return var_to_bytes(data).hex_encode().sha256_text()

func _initialize() -> void:
	var scene := preload("res://scripts/core/main.gd").new()
	scene.testing=true
	root.add_child(scene)
	await process_frame
	var first := signature(scene.world,10000)
	var first_height := scene.world.field.values.duplicate()
	scene.start(731,{})
	for i in 25: await physics_frame
	print("Floor ",scene.player.is_on_floor()," ",scene.player.position," objects ",scene.world.nodes.size())
	assert(scene.player.is_on_floor())
	assert(signature(scene.world,10000)==first)
	assert(first_height==scene.world.field.values)
	assert(scene.world.nodes.size()>3500)
	for node: Node3D in scene.world.nodes.values():
		var p := node.position
		assert(scene.world.surface(p.x,p.z)>.02,"Submerged resource %d"%node.get_meta("id"))
	print("PASS deterministic 0.3 map, dry harvestables and grounded player ",first)
	var legacy := scene.World.new()
	root.add_child(legacy)
	legacy.generate(731,{},false)
	# Identity snapshot of seed 731 in 0.1 and 0.2 on Godot 4.5.1 Apple Silicon.
	assert(signature(legacy,5000)=="37954d4c34642b8a4004da4c1f5c2871ec17ee8b2b8e341bf704702171fbf642")
	assert(legacy.nodes.size()==3371)
	assert(legacy.field.values==legacy.field.original)
	assert(first_height!=legacy.field.values)
	print("PASS legacy river and all 3371 original resources")
	legacy.queue_free()
	scene.shutdown()
