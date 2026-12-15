extends SceneTree
var game := preload("res://scripts/core/main.gd").new()
func capture(id: String) -> void:
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/"+id+".png")

func click(key: String,pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=game.ui.zones[key].get_center()
	e.pressed=pressed
	root.push_input(e,true)

func keypress(code: Key,pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)

func _initialize() -> void:
	game.testing=true
	root.add_child(game)
	await process_frame
	await capture("menu")
	click("new",true)
	click("new",false)
	print("New click ",game.mode)
	game.start(731,{})
	for i in 45: await physics_frame
	game.player.rotation.y=0
	game.player.eye.rotation.x=-0.09
	await capture("valley")
	keypress(KEY_W,true)
	var start := game.player.position
	for i in 50: await physics_frame
	keypress(KEY_W,false)
	print("walk ",game.player.position-start)
	keypress(KEY_SPACE,true)
	for i in 10: await physics_frame
	keypress(KEY_SPACE,false)
	print("jump ",game.player.position.y-game.world.height(game.player.position.x,game.player.position.z))
	var look := InputEventMouseMotion.new()
	look.relative=Vector2(170,-100)
	var yaw := game.player.rotation.y
	root.push_input(look,true)
	print("yaw change ",game.player.rotation.y-yaw)
	for id: String in ["axe","wood","stone","berry","fire","shelter"]: game.bag.add(id)
	keypress(KEY_I,true)
	keypress(KEY_I,false)
	await capture("bag")
	print("I key ",game.mode)
	if game.mode=="bag":
		click("s1",true)
		click("s7",false)
		print("drag ",game.bag.slots[7])
	game.set_mode("play")
	game.sky.hour=17.7
	game.player.position=game.world.point(0,0)+Vector3.UP*0.1
	game.player.rotation.y=0.0
	game.player.eye.rotation.x=-0.12
	await capture("sunset")
	game.camp.select("fire")
	game.camp.place(game)
	if game.camp.records.size()==1:
		game.player.eye.look_at(game.camp.records[1][1]+Vector3.UP*0.22)
		for i in 8: await physics_frame
		game.player.eye.look_at(game.camp.records[1][1]+Vector3.UP*0.17)
		game.gather.aim(game)
		print("target ",game.gather.prompt)
		keypress(KEY_E,true)
		keypress(KEY_E,false)
		await process_frame
		await physics_frame
		print("E ignition ",game.camp.records[1][3])
	var hut := game.world.point(-3,-6)
	game.camp.spawn(["shelter",hut,0.0,false])
	game.sky.hour=19.3
	game.player.eye.rotation.x=-0.19
	await capture("camp")
	game.sky.hour=14.5
	game.player.eye.rotation.x=-0.06
	var stamp := Time.get_ticks_msec()
	for i in 300:
		game.player.rotation.y=i*TAU/300
		await process_frame
	print("FPS 300 frames ",300000.0/(Time.get_ticks_msec()-stamp)," viewport ",root.size," scale ",root.scaling_3d_scale)
	game.shutdown()
