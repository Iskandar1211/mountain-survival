extends RefCounted
## Run inside the exported app using a disposable world. Keep the HUD,
## survival, animal AI, collision world and audio active. Drive only the camera.
const FRAMES := 210
const VIEWS := ["valley","river","grove","pass","blizzard","camp"]
var times := PackedInt64Array()

func run(g: Node) -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--unlocked"): g.settings["VSync"]=false
	if args.has("--1080"): g.settings["Разрешение"]="1920×1080"
	if args.has("--medium"): g.settings["Графика"]="Средняя"
	if args.has("--low"):
		g.settings["Графика"]="Низкая"
		g.settings["Тени"]="Выкл"
	var start := Time.get_ticks_usec()
	g.start(731,{})
	var load_ms := (Time.get_ticks_usec()-start)/1000.
	g.player.active=false
	g.player.set_physics_process(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	g.bag.add("axe")
	g.bag.add("stone",4)
	g.bag.add("water",3)
	g.bag.add("berry",4)
	g.bag.add("torch")
	g.camp.spawn(["shelter",g.world.point(0,-3)+Vector3.UP*.137,0.,false])
	g.camp.spawn(["fire",g.world.point(1.86,-.56)+Vector3.UP*.045,0.,true])
	g.world.soil.refresh()
	for i in 40: await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var framebuffer: Vector2i=g.get_viewport().get_texture().get_image().get_size()
	for i in 35: await g.get_tree().process_frame
	print("TRAIL seed 731  load %.0f ms"%load_ms,"  window ",g.get_window().size,
		"  framebuffer ",framebuffer,"  scale ",g.get_viewport().scaling_3d_scale,
		"  VSync ",g.settings["VSync"],"  quality ",g.settings["Графика"])
	for label: String in VIEWS:
		var t: float=20.37 if label=="camp" else (16.5 if label=="grove" else 14.95)
		g.sky.hour=t
		g.sky.next=90.
		g.sky.weather=6 if label=="blizzard" else 0
		g.sky.tick(0.,g.player.position,false)
		g.bag.selected=4 if label=="camp" else 0
		frame(g,label,0.)
		for i in (74 if label=="blizzard" else 21): await g.get_tree().process_frame
		var sample := PackedInt64Array()
		var pipelines := counts()
		var stalls := PackedStringArray()
		var before := Time.get_ticks_usec()
		for j in FRAMES:
			frame(g,label,float(j)/(FRAMES-1))
			await g.get_tree().process_frame
			var now := Time.get_ticks_usec()
			sample.append(now-before)
			if now-before>25000:
				var obj: Node3D=g.gather.target
				var target := str(obj.get_meta("kind",obj.get_meta("building","other"))) if is_instance_valid(obj) else "-"
				stalls.append("%s frame %d %.2f ms at %s target %s pipelines %s" % [label,j,(now-before)*.001,g.player.position,target,counts()-pipelines])
			before=now
		times.append_array(sample)
		report(label,sample)
		var compiled := counts()-pipelines
		if compiled!=Vector4i.ZERO: print("pipelines added (canvas, mesh, draw, specialized) ",compiled)
		for entry in stalls: print("slow ",entry)
	report("TOTAL",times)
	print("TRAIL DONE")
	g.shutdown()

func counts() -> Vector4i:
	return Vector4i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION))

func frame(g: Node,label: String,t: float) -> void:
	var x := .0
	var z := .0
	var turn := .0
	var tilt := -.089
	var lift := .0
	match label:
		"valley":
			x=3.81
			z=6.69
			lift=6.31
			turn=lerpf(-.8,.88,t)
		"river":
			z=lerpf(-6.,-28.,t)
			x=g.world.river(z)-6.48
			turn=-.52+.29*sin(4.1*t)
			tilt=-.164
		"grove":
			x=lerpf(-10.,-24.,t)
			z=8.04
			turn=1.61+.6*sin(4.1*t)
		"pass":
			x=lerpf(-184.,-171.,t)
			z=33.
			lift=3.25
			turn=lerpf(-.69,-2.5,t)
			tilt=-.31
		"blizzard":
			x=lerpf(1.1,6.13,t)
			z=lerpf(8.,-5.,t)
			turn=-.24+.1*cos(t*PI)
		"camp":
			x=lerpf(3.14,-1.82,t)
			z=3.21
			turn=atan2(x-1.1,5.83)
			tilt=-.126
	g.player.position=Vector3(x,g.world.surface(x,z)+lift,z)
	g.player.rotation.y=turn
	g.player.eye.rotation.x=tilt

func report(label: String,data: PackedInt64Array) -> void:
	data.sort()
	var elapsed := 0
	var slow := 0
	for dt in data:
		elapsed+=dt
		if dt>18000: slow+=1
	var n := data.size()
	var rate := n*1e6/float(elapsed)
	var high := data[ceili(n*.95)-1]*.001
	var worst := data[ceili(n*.99)-1]*.001
	print("%s | %d frames | %.2f FPS | p95 %.2f ms | p99 %.2f ms | max %.2f ms | >18ms %d"%[label,n,rate,high,worst,data[-1]*.001,slow])
