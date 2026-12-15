extends SceneTree
var g := preload("res://scripts/core/main.gd").new()

func frames(n: int) -> void:
	for i in n: await physics_frame

func tap() -> void:
	for state: bool in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=state
		root.push_input(e,true)

func _initialize() -> void:
	g.testing=true
	root.add_child(g)
	await process_frame
	g.start(731,{})
	g.bag.add("axe")
	g.bag.add("pick")
	g.camp.spawn(["shelter",g.world.point(0,-3)+Vector3.UP*.137,0.,false])
	g.camp.spawn(["fire",g.world.point(1.86,-.56)+Vector3.UP*.045,0.,true,412.])
	var p := g.player
	var tree: Node3D=g.world.nodes[4006]
	p.position=g.world.point(tree.position.x,tree.position.z+2.36)+Vector3.UP*.04
	p.rotation.y=0.
	p.eye.rotation=Vector3(-.14,0,0)
	await frames(15)
	g.gather.aim(g)
	print("Tree ",tree.position," ",p.position," gaze ",-p.eye.global_basis.z," prompt ",g.gather.prompt)
	assert(g.gather.target==tree)
	tap()
	await frames(4)
	assert(g.gather.damage.is_empty())
	await frames(15)
	assert(g.gather.damage[4006]==1)
	await frames(10)
	for i in 2:
		tap()
		await frames(29)
	assert(g.bag.count("wood")==g.vitals.B.harvest_yield and g.world.removed.has(4006))
	g.bag.selected=1
	var ore_id := -1
	for id: int in g.world.nodes:
		var obj: Node3D=g.world.nodes[id]
		if obj.get_meta("kind")!="ore" or obj.position.length()>52.: continue
		p.position=g.world.point(obj.position.x,obj.position.z+3.)+Vector3.UP*.04
		p.eye.look_at(obj.position+Vector3.UP*.71)
		g.gather.aim(g)
		if g.gather.target==obj:
			ore_id=id
			break
	assert(ore_id>=0)
	for i in 3:
		tap()
		await frames(28)
	assert(g.bag.count("stone")==g.vitals.B.harvest_yield and g.world.removed.has(ore_id))
	print("PASS timed axe and pick swings, ore, wood and one impact per strike")
	g.shutdown()
