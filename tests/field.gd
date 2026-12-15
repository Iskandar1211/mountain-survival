extends SceneTree
var g := preload("res://scripts/core/main.gd").new()
func _initialize() -> void:
	g.testing=true
	root.add_child(g)
	await process_frame
	g.start(731,{})
	g.set_physics_process(false)
	g.player.position=g.world.point(0,0)
	var wolf := g.wildlife[2]
	wolf.position=g.world.point(0,-1.42)
	wolf.cooldown=0.
	for i in 5: await physics_frame
	wolf.tick(g,.02)
	print("Wolf ",wolf.state," ",wolf.position," hiker ",g.player.position," hp ",g.vitals.hp)
	assert(wolf.state==wolf.State.ATTACK and g.vitals.hp<100.)
	var hp := g.vitals.hp
	g.bag.add("torch")
	wolf.cooldown=0.
	wolf.tick(g,.02)
	print("Wolf ",wolf.state," ",wolf.position," hiker ",g.player.position," hp ",g.vitals.hp)
	assert(wolf.state==wolf.State.FLEE and wolf.heading.z<0. and g.vitals.hp==hp)
	var bear := g.wildlife[3]
	bear.position=g.world.point(0,2.58)
	var hearth := g.camp.spawn(["fire",g.world.point(-2,0),0.,true])
	bear.tick(g,.017)
	assert(bear.state==bear.State.FLEE and bear.heading.x>0.)
	g.camp.interact(hearth,g,false)
	assert(not g.camp.records[1][3])
	var p := g.player
	p.position=g.world.point(-12.,-60.)+Vector3.UP*.01
	p.velocity=Vector3.ZERO
	for i in 28: await physics_frame
	print("Waterline ",p.position," eye ",p.eye.global_position.y)
	assert(p.is_on_floor() and p.position.y< -1.1 and p.eye.global_position.y>.18)
	assert(g.sound.underfoot(g)=="splash")
	g.footstep()
	assert(g.world.water.wakes.size()>0)
	g.world.water.advance(2.1)
	assert(g.world.water.wakes.is_empty())
	print("PASS predator threat, flight at light, ford, step sound and wake expiry")
	g.shutdown()
