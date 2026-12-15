extends SceneTree
## Exercises the window, the Control hit regions and real 3D physics. This
## script injects Godot events into its own window, never the desktop.
var game := preload("res://scripts/core/main.gd").new()
var output := "res://.tools/shots/controls/"
var skip_files := false
var checks := 0

func frames(n: int) -> void:
	for i in n: await process_frame

func physics(n: int) -> void:
	for i in n: await physics_frame

func verify(ok: bool,label: String) -> void:
	if not ok:
		push_error(label)
		quit(1)
		assert(ok,label)
	print("PASS ",label)
	checks+=1

func capture(id: String) -> void:
	await frames(6)
	if skip_files: return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	assert(frame.save_png(output+id+".png")==OK)

func mouse(pos: Vector2,button: MouseButton,pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index=button
	event.position=pos
	event.pressed=pressed
	root.push_input(event,true)

func tap(pos: Vector2,button:=MOUSE_BUTTON_LEFT) -> void:
	mouse(pos,button,true)
	mouse(pos,button,false)

func click(id: String) -> void:
	if not game.ui.zones.has(id):
		verify(false,"missing GUI target "+id+" in "+game.mode)
		return
	tap(game.ui.zones[id].get_center())
	await frames(4)

func key(code: Key,pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	# Deliver synthetic key transitions before measuring a fixed count of
	# physics ticks, including the first tick after a synchronous capture.
	Input.flush_buffered_events()

func press(code: Key) -> void:
	key(code,true)
	key(code,false)
	await frames(4)

func select(id: String) -> void:
	for i in 9:
		if game.bag.slots[i].get("id")==id:
			await press(KEY_1+i)
			return
	verify(false,"Missing hotbar item "+id)

func _initialize() -> void:
	game.testing=true
	skip_files=OS.get_cmdline_user_args().has("--no-files")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			output="res://.tools/shots/"+arg.substr(6).validate_filename()+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	root.title="Pamir · Проверка управления"
	root.add_child(game)
	await frames(5)
	game.store.path="user://test-window-v2.dat"
	await capture("menu")
	await click("settings")
	verify(game.mode=="settings","menu to settings")
	await click("opt_Качание камеры")
	verify(not game.player.bob,"head bob setting")
	await click("opt_Качание камеры")
	await click("opt_Поле зрения")
	verify(game.player.rest_fov==72,"field of view")
	await click("prev_Поле зрения")
	await click("opt_Разрешение")
	await frames(8)
	verify(game.get_window().size==Vector2i(1440,900),"resize and redraw 1440x900")
	await capture("settings")
	await click("prev_Разрешение")
	await frames(8)
	await click("back")
	await click("new")
	var plan := game.ui.expedition
	verify(game.mode=="setup" and plan.valid() and game.ui.chart.visible,"new expedition relief preview")
	await press(KEY_BACKSPACE)
	verify(not plan.valid() and not game.ui.zones.has("depart"),"empty seed disables start")
	await click("reroll")
	verify(plan.valid() and plan.displayed==plan.digits.to_int(),"generate another preview")
	await press(KEY_7)
	await press(KEY_3)
	await press(KEY_1)
	await frames(16)
	verify(plan.displayed==731 and game.ui.chart.visible,"type seed 731")
	await capture("setup")
	await click("depart")
	await physics(24)
	verify(game.mode=="play" and game.player.active and game.live and game.key==731,"click new expedition")
	verify(plan.field.values==game.world.field.values,"map and terrain match exactly")
	verify(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"mouse captured")
	var p := game.player
	# Preserve the fixed route while measuring keyboard input. Re-enable
	# mouse routing for the jump, crouch and mouse-look checks below.
	p.set_process_input(false)
	p.rotation.y=-.203
	p.eye.rotation.x=-.101
	await physics(36)
	await capture("valley")
	var start := p.position
	key(KEY_W,true)
	verify(Input.is_physical_key_pressed(KEY_W),"W received")
	var samples := 0
	for i in 25:
		await physics_frame
		if Input.is_physical_key_pressed(KEY_W): samples+=1
	key(KEY_W,false)
	await physics(11)
	var progress := p.position.distance_to(start)
	print("W held ",samples,"/25, distance ",progress," m, position ",p.position," grounded ",p.is_on_floor()," focus ",root.has_focus())
	verify(samples==25 and not Input.is_physical_key_pressed(KEY_W),"W down and up")
	verify(progress>1.16,"move with W")
	verify(p.is_on_floor(),"stop on terrain")
	p.set_process_input(true)
	key(KEY_SPACE,true)
	await physics(12)
	key(KEY_SPACE,false)
	verify(p.position.y>game.world.surface(p.position.x,p.position.z)+.44,"jump")
	await physics(39)
	key(KEY_CTRL,true)
	await physics(15)
	verify(p.crouching and p.eye.position.y<1.28,"crouch")
	key(KEY_CTRL,false)
	await physics(10)
	var look := InputEventMouseMotion.new()
	look.relative=Vector2(126,-86)
	look.screen_relative=look.relative
	var yaw := p.rotation.y
	root.push_input(look,true)
	verify(absf(p.rotation.y-yaw)>.13 and p.eye.rotation.x>.0,"mouse yaw and pitch")
	p.set_process_input(false)
	p.position=game.world.point(0,0)+Vector3.UP*.08
	p.rotation.y=0
	p.eye.rotation.x=-.19
	await physics(17)
	await press(KEY_I)
	verify(game.mode=="bag" and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"bag releases pointer")
	await capture("empty")
	for item: String in ["stick","stone","berry","wood","grass","water","mushroom"]:
		game.bag.add(item,8 if item!="water" else 3)
	await frames(4)
	mouse(game.ui.zones.s1.get_center(),MOUSE_BUTTON_RIGHT,true)
	mouse(game.ui.zones.s7.get_center(),MOUSE_BUTTON_RIGHT,false)
	verify(game.bag.slots[7].get("n")==4 and game.bag.slots[1].n==4,"right drag halves stack")
	mouse(game.ui.zones.s7.get_center(),MOUSE_BUTTON_LEFT,true)
	mouse(game.ui.zones.s1.get_center(),MOUSE_BUTTON_LEFT,false)
	verify(game.bag.slots[7].is_empty() and game.bag.slots[1].n==8,"left drag merges stack")
	await click("tab_craft")
	await click("pick_axe")
	await capture("craft")
	await click("make_axe")
	verify(game.bag.count("axe")==1 and game.bag.count("stone")==6,"craft by mouse")
	await click("pick_rope")
	await click("make_rope")
	await click("tab_bag")
	await click("s7")
	await capture("bag")
	await click("use")
	await physics(19)
	verify(game.bag.held()=="axe" and game.held_model.model.visible,"equip item with click")
	await press(KEY_M)
	verify(game.mode=="map","open map")
	var chart := game.ui.chart
	var pin := Vector2(-45,-69)
	tap(chart.position+chart.project(pin))
	await frames(4)
	verify(game.bearing.marked and game.bearing.pin.distance_to(pin)<1.1,"map pin")
	await capture("map")
	tap(chart.position+chart.project(pin),MOUSE_BUTTON_WHEEL_UP)
	await frames(3)
	verify(chart.zoom==1 and chart.unproject(chart.project(pin)).distance_to(pin)<.5,"wheel zoom")
	tap(chart.position+chart.project(pin),MOUSE_BUTTON_RIGHT)
	verify(not game.bearing.marked,"clear pin")
	p.position=game.world.point(0.,2.67)+Vector3.UP*.04
	p.eye.rotation.x=-.194
	await press(KEY_B)
	await click("pick_shelter")
	await capture("build")
	await click("make_shelter")
	await physics(3)
	verify(game.mode=="play" and game.camp.valid,"valid shelter preview")
	await capture("preview")
	var before := game.camp.ghost.position
	tap(root.size*.5,MOUSE_BUTTON_WHEEL_UP)
	await physics(3)
	verify(game.camp.ghost.position.distance_to(before)>2.9 and game.bag.held()=="axe","adjust distance without switching items")
	tap(root.size*.5,MOUSE_BUTTON_WHEEL_DOWN)
	await physics(3)
	verify(game.camp.valid and game.camp.ghost.position.is_equal_approx(before),"return placement to snap point")
	tap(root.size*.5)
	await physics(5)
	verify(game.camp.records.size()==1,"place shelter by click")
	p.position=game.world.point(1.86,3.14)+Vector3.UP*.08
	p.rotation.y=0.
	p.eye.rotation.x=-.31
	await physics(18)
	await press(KEY_B)
	await click("pick_fire")
	await click("make_fire")
	await physics(3)
	verify(game.camp.valid,"valid hearth preview "+game.camp.reason)
	tap(root.size*.5)
	await physics(7)
	verify(game.camp.records.size()==2,"place fire by click")
	p.eye.look_at(game.camp.records[2][1]+Vector3.UP*.18)
	await press(KEY_E)
	await physics(6)
	verify(game.camp.records[2][3] and game.camp.heat,"light by E")
	var fuel: float=game.camp.records[2][4]
	await press(KEY_F)
	verify(game.camp.records[2][4]>fuel,"add wood by F")
	p.rotation.y=.19
	p.eye.rotation=Vector3(-.122,0,0)
	game.sky.hour=19.7
	await physics(25)
	await capture("camp")
	await press(KEY_ESCAPE)
	await click("save")
	verify(game.has_save and game.mode=="pause","manual save")
	await click("home")
	await frames(4)
	verify(game.mode=="menu","save and exit to menu")
	await click("continue")
	await physics(17)
	verify(game.mode=="play" and game.camp.records.size()==2 and game.bag.held()=="axe","continue by click")
	p=game.player
	p.set_process_input(false)
	p.position=game.camp.records[1][1]+Vector3.UP*.17
	p.rotation.y=0.
	p.eye.rotation.x=-.24
	await physics(10)
	await press(KEY_T)
	verify(game.mode=="rest","open shelter rest panel")
	await capture("rest")
	await click("dawn")
	verify(game.mode=="sleep","sleep until dawn")
	await physics(240)
	verify(game.mode=="play" and game.sky.day==2 and game.sky.hour>6.46,"wake the next day")
	p.position=game.world.point(0,0)+Vector3.UP*.06
	var tree: Node3D=game.world.nodes[4006]
	p.position=game.world.point(tree.position.x,tree.position.z+2.36)+Vector3.UP*.04
	p.rotation.y=0.
	p.eye.rotation=Vector3(-.14,0,0)
	await physics(15)
	p.eye.look_at(tree.position+Vector3.UP*1.32)
	game.gather.aim(game)
	print("After dawn  ",p.position," gaze ",-p.eye.global_basis.z," tree ",tree.position," prompt ",game.gather.prompt)
	verify(game.gather.target==tree,"eye ray targets tree")
	var before_wood := game.bag.count("wood")
	for hit in 3:
		tap(root.size*.5)
		if hit==0:
			await physics(6)
			await capture("strike")
		await physics(28)
	verify(game.bag.count("wood")==before_wood+game.vitals.B.harvest_yield and game.world.removed.has(4006),"LMB harvest timed impacts, chips and felled trunk")
	print("WINDOW PASS ",checks," checks")
	game.shutdown()
