extends SceneTree
## Run the real CharacterBody3D into a closed leaf, then through the open doorway.
var g := preload("res://scripts/core/main.gd").new()

func key(code: Key, down:=true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=down
	Input.parse_input_event(e)

func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	g.testing=true
	root.add_child(g)
	await process_frame
	g.start(731,{})
	var p := g.player
	p.rotation.y=0.
	p.eye.rotation.x=-.2
	await frames(22)
	for id: String in ["floor","door","wall","roof"]:
		assert(g.bag.add(id))
		g.camp.select(id)
		g.camp.place(g)
		assert(g.camp.choice=="",g.camp.reason)
		if id=="door": g.camp.turns=2
		await frames(2)
	var centre: Vector3=g.camp.records[1][1]
	key(KEY_W)
	await frames(45)
	key(KEY_W,false)
	await frames(6)
	print("Closed door approach ",p.position, " floor ", centre)
	assert(p.position.z>-1.45)
	g.gather.aim(g)
	assert(g.gather.target and g.gather.target.get_meta("building")=="door")
	key(KEY_E)
	key(KEY_E,false)
	await frames(24)
	assert(g.camp.records[2][3])
	key(KEY_W)
	await frames(40)
	key(KEY_W,false)
	await frames(9)
	print("Entered ",p.position)
	assert(p.position.z<-2.15 and p.position.z>-4.45 and g.camp.sheltered and p.is_on_floor())
	var fire := g.camp.spawn(["fire",g.world.point(0,0),0.,true])
	var d: Array=g.camp.records[5]
	assert(is_equal_approx(d[4],g.vitals.B.initial_fuel))
	g.camp.tick(g,g.vitals.B.initial_fuel+.5)
	assert(not d[3] and not fire.get_node("Flame").visible and not g.camp.heat)
	g.camp.interact(fire,g,false)
	assert(not d[3])
	g.bag.add("wood")
	g.camp.fuel(fire,g)
	assert(g.bag.count("wood")==0 and is_equal_approx(d[4],g.vitals.B.fuel_seconds.wood))
	g.camp.interact(fire,g,false)
	g.camp.tick(g,4.)
	assert(d[3] and g.camp.heat)
	var fuel: float=d[4]
	assert(g.save_game())
	g.action("continue")
	assert(is_equal_approx(g.camp.records[5][4],fuel))
	assert(is_equal_approx(g.camp.get_child(1).get_node("Hinge").rotation.y,PI/2))
	print("PASS door collision, step, warmth, spent fuel, refill and restore")
	g.shutdown()
