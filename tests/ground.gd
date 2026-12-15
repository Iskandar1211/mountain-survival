extends SceneTree
func _initialize() -> void:
	var scene := preload("res://scripts/core/main.gd").new()
	scene.testing=true
	root.add_child(scene)
	await process_frame
	scene.start(731,{})
	for i in 70: await physics_frame
	print("Floor ",scene.player.is_on_floor()," ",scene.player.position," objects ",scene.world.nodes.size())
	assert(scene.player.is_on_floor())
	# Identity snapshot of the 0.1 map on Godot 4.5.1 / Apple Silicon.
	var data := []
	for id: int in scene.world.nodes:
		if id>=scene.world.Groves.FIRST: continue
		var obj: Node3D=scene.world.nodes[id]
		data.append([id,obj.position,obj.get_meta("kind"),obj.scale])
	assert(var_to_bytes(data).hex_encode().sha256_text()=="37954d4c34642b8a4004da4c1f5c2871ec17ee8b2b8e341bf704702171fbf642")
	assert(data.size()==3371)
	assert(scene.world.nodes.size()>data.size()+200)
	print("PASS original seed 731 resources plus ",scene.world.nodes.size()-data.size()," new trees")
	scene.shutdown()
