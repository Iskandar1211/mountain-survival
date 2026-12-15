extends SceneTree
## Fixed points for comparing the actual renderer on multiple settings and maps.
## This test never writes the player's slot or sends key presses.
var game := preload("res://scripts/core/main.gd").new()
var args := OS.get_cmdline_user_args()
var out_dir := "res://.tools/shots/"
var names := PackedStringArray()

func _initialize() -> void:
	for arg: String in args:
		if arg.begins_with("--take="):
			names = arg.trim_prefix("--take=").split(",")
		if arg.begins_with("--path-tag="):
			out_dir += arg.trim_prefix("--path-tag=").validate_filename()+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	game.testing = true
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.player.active = false
	AudioServer.set_bus_mute(0, true)
	if args.has("--large"):
		game.settings["Разрешение"]="1920×1080"
		game.apply_settings()
	if args.has("--profile"): DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await shot("title")
	var new_seed := 731
	for arg: String in args:
		if arg.begins_with("--seed="):
			new_seed=int(arg.trim_prefix("--seed="))
	if new_seed!=game.key: game.start(new_seed,{})
	game.set_mode("play")
	game.held_model.visible=true
	game.player.active=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if args.has("--medium"):
		game.settings["Графика"]="Средняя"
		game.apply_settings()
	if args.has("--low"):
		game.settings["Графика"]="Низкая"
		game.settings["Тени"]="Выкл"
		game.apply_settings()
	game.ui.visible=args.has("--hud")
	await view_at("start",0,0,-11.63,-3.9,15)
	await view_at("valley",0,0,-19,-2,15)
	await view_at("bank",6.3,-2,-24,-7,15.8)
	await view_at("lake",1,-37,7,-4,14.8)
	await view_at("ground",0,0,0,-31,14.5)
	await view_at("woods",-9,8,119,-4,16.2)
	await view_at("ruin",-19,-21,17,-2,15.9)
	for i in 4:
		var site := game.world.sites.places[i]
		var pos := site.to_global(Vector3(-1.6,0,8.75 if i in [0,3] else 10.27))
		var label: String=["lodge","grotto","grotto2","lodge2"][i]
		await view_at(label,pos.x,pos.z,rad_to_deg(site.rotation.y)-10.,4. if i==0 else 10.,14.7)
	if names.is_empty() or "chest" in names:
		var site := game.world.sites.places[1]
		var pos := site.to_global(Vector3(-.2,0,1.24))
		await view_at("chest",pos.x,pos.z,rad_to_deg(site.rotation.y)-19.,-33.,14.7)
	await view_at("atop",-180,38,-82,-18,14)
	await view_at("sunset",0,0,44,3,17.5)
	await view_at("twilight",0,0,-16,-6,18.3)
	await view_at("night",0,0,-16,8,22)
	await view_at("mist",0,0,-19,-5,13,4)
	await view_at("snow",0,0,-19,-5,14,3)
	await view_at("rain",0,0,-19,-5,12,2)
	await view_at("storm",0,0,-19,-5,12,6)
	# Cut from storm to clear weather. Ordinary play lets the flakes fall out.
	game.sky.rain.emitting=false
	game.sky.rain.restart(true)
	game.sky.rain.emitting=false
	game.sky.snow_pack=0.
	for i in 4:
		var name_tag: String=["hare","stag","wolf","bear"][i]
		if name_tag not in names and not names.is_empty(): continue
		var animal := game.wildlife[i]
		var saved := animal.transform
		var z: float=[-1.1,-3.65,-2.51,-3.23][i]
		animal.position=Vector3(0,game.world.surface(0,z)+.02,z)
		animal.rotation.y=-2.31
		animal.model.pose(game.world.field,0.,0.,false,false)
		game.player.eye.position.y=[.59,1.48,.93,1.21][i]
		await view_at(name_tag,0,0,0,-12 if i==0 else -6,13.8)
		game.player.eye.position.y=1.61
		animal.transform=saved
	for item: String in ["pick","hammer","berry","mushroom","water","torch"]:
		if item not in names and not names.is_empty(): continue
		game.held_model.update_item(item,.38,0.)
		game.torch.visible=item=="torch"
		await view_at(item,0,0,-14,-9,19.7 if item=="torch" else 14.5)
	game.torch.visible=false
	game.bag.add("axe")
	game.held_model.update_item("axe",.3,0.0)
	if names.is_empty() or names.has("impact"):
		var tree: Node3D=game.world.nodes[4006]
		for i in 4:
			game.held_model.swing=1.-[.128,.36,.57,.78][i]
			game.held_model.update_item("axe",0.,0.)
			await view_at(["lift","impact","follow","lower"][i],tree.position.x,tree.position.z+2.36,0.,-8.,15.)
		game.held_model.update_item("axe",.4,0.)
	game.camp.spawn(["shelter",game.world.point(0,-3)+Vector3.UP*.13,0.0,false])
	game.camp.spawn(["fire",game.world.point(1.86,-.56)+Vector3.UP*.045,0.0,true])
	await view_at("tools",2.2,3.62,5,-7,15)
	await view_at("camp",2.9,3.14,12,-8,20)
	game.held_model.update_item("water",.4,0.)
	game.held_model.use_food=.50
	game.held_model.update_item("water",0.,0.)
	await view_at("drink",2.9,3.14,12,-8,14.6)
	game.held_model.use_food=0.
	game.held_model.update_item("",.4,0.)
	await view_at("inside",.25,-1.91,27,-34,15)
	if names.is_empty() or names.has("bag") or names.has("map") or names.has("craft") or names.has("panels"):
		await panels()
	game.shutdown()

func panels() -> void:
	game.ui.visible=true
	game.sky.hour=15.4
	game.sky.weather=0
	game.player.position=game.world.point(0,0)
	game.player.eye.rotation.x=-.09
	game.player.rotation.y=-.203
	game.sky.tick(0.,game.player.position,false)
	game.held_model.update_item("axe",.42,0.)
	game.bag=game.Bag.new()
	var any_panels := names.has("panels")
	if any_panels: names=PackedStringArray()
	game.set_mode("bag")
	await shot("empty")
	for id: String in ["axe","wood","stick","stone","berry","mushroom","water","torch","fire","pick","grass","shelter","rope","floor","hammer"]:
		game.bag.add(id,1 if id in ["fire","floor","shelter"] or game.bag.items[id].limit==1 else 3)
	game.ui.focus_slot=0
	await shot("bag")
	game.ui.focus_slot=6
	await shot("flask")
	game.world.sites.discovered={0:true,2:true}
	game.world.sites.searched={0:true}
	game.bearing.mark(Vector2(54.,-148.))
	game.bearing.update(game)
	for mode: String in ["craft","build","map","settings","help","pause","dead"]:
		if mode=="settings": game.previous="pause"
		game.set_mode(mode)
		await shot(mode)
	game.set_mode("play")
	game.held_model.visible=true
	game.player.active=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	game.gather.aim(game)
	await shot("trail")
	game.camp.select("floor")
	game.camp.preview(game)
	await shot("preview")

func view_at(id: String, x: float, z: float, yaw: float, pitch: float, hour: float, weather:=0) -> void:
	if not names.is_empty() and id not in names: return
	game.player.position=game.world.point(x,z)
	game.player.rotation.y=deg_to_rad(yaw)
	game.player.eye.rotation.x=deg_to_rad(pitch)
	game.world.soil.refresh()
	game.sky.hour=hour
	game.sky.weather=weather
	game.sky.tick(0.0,game.player.position,false)
	game.camp.tick(game)
	game.gather.aim(game)
	await shot(id,75 if weather in [2,3,6] else 7)

func shot(id: String, frames:=10) -> void:
	if not names.is_empty() and id not in names: return
	for i in frames: await process_frame
	if args.has("--profile"):
		var start := Time.get_ticks_usec()
		for i in 80:
			await process_frame
		print(id," mean ", (Time.get_ticks_usec()-start)/80000.0," ms")
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame.save_png(out_dir+id+".png")!=OK:
		push_error("Cannot write "+id)
		quit(1)
	print("%s | calls %d | primitives %d" % [id,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
