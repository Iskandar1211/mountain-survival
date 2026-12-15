extends SceneTree
var g := preload("res://scripts/core/main.gd").new()
func _initialize() -> void:
	g.testing=true
	root.add_child(g)
	await process_frame
	g.start(731,{})
	g.set_physics_process(false)
	g.rest.open(g)
	assert(g.mode=="play")
	g.camp.spawn(["shelter",g.world.point(0,0),0.,false])
	g.camp.spawn(["fire",g.world.point(0,-3),0.,true,41.])
	g.camp.tick(g)
	g.sky.hour=21.37
	g.vitals.stamina=4
	g.vitals.water=74
	g.vitals.hunger=75
	g.rest.open(g)
	assert(g.mode=="rest")
	g.action("dawn")
	assert(g.mode=="sleep")
	g.rest.tick(g,10.)
	assert(g.mode=="play" and g.sky.day==2 and is_equal_approx(g.sky.hour,6.5))
	assert(g.vitals.stamina==100. and g.vitals.water<74 and g.vitals.hunger<75)
	assert(not g.camp.records[2][3] and g.camp.records[2][4]==0.)
	assert(g.store.read().day==2)
	g.vitals.water=9.
	g.rest.open(g)
	g.action("nap")
	g.rest.tick(g,10.)
	assert(g.mode=="play" and g.sky.hour<7. and g.vitals.water>7.)
	g.rest.open(g)
	assert(g.mode=="play")
	print("PASS sheltered sleep, fuel, dawn, saved wake, thirst interruption and denial outside")
	g.shutdown()
