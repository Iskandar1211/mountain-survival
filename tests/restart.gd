extends SceneTree

func _initialize() -> void:
	var g := preload("res://scripts/core/main.gd").new()
	g.testing=true
	root.add_child(g)
	await process_frame
	g.store.path="user://test-restart.dat"
	if OS.get_cmdline_user_args().has("--write"):
		g.start(123456,{})
		g.bag.add("berry",7)
		g.camp.spawn(["fire",g.world.point(1,-3),0.0,true])
		g.sky.hour=20.25
		assert(g.save_game())
		print("PASS write exit")
	else:
		g.action("continue")
		assert(g.key==123456 and g.bag.count("berry")==7 and g.camp.records[1][3] and g.sky.hour==20.25)
		print("PASS fresh process continue")
	g.shutdown()
