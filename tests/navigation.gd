extends SceneTree
var g := preload("res://scripts/core/main.gd").new()

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	g._input(event)

func _initialize() -> void:
	g.testing=true
	root.add_child(g)
	await process_frame
	g.action("new")
	assert(g.mode=="setup")
	var plan := g.ui.expedition
	press(KEY_0)
	assert(not plan.valid())
	press(KEY_ENTER)
	assert(g.mode=="setup")
	for i in 10: press(KEY_9)
	assert(not plan.valid())
	press(KEY_DELETE)
	for digit: Key in [KEY_KP_7,KEY_3,KEY_1,KEY_0,KEY_BACKSPACE]: press(digit)
	plan.tick(g.ui.chart,.21)
	assert(plan.valid() and plan.displayed==731)
	press(KEY_ESCAPE)
	assert(g.mode=="menu" and not g.ui.chart.visible)
	g.action("new")
	plan.choose(39)
	plan.tick(g.ui.chart,.21)
	plan.choose(731)
	plan.tick(g.ui.chart,.21)
	g.action("depart")
	assert(g.key==731 and g.world.field.values==plan.field.values)
	print("PASS custom seed, overflow, keypad, cancellation, re-roll and preview match")
	g.set_physics_process(false)
	g.player.active=false
	for mode: Key in [KEY_I,KEY_C,KEY_B,KEY_M]:
		press(mode)
	assert(g.mode=="map")
	var chart := g.ui.chart
	chart.size=Vector2.ONE*516
	var point := Vector2(133,-81)
	for i in 3:
		chart.zoom=i
		chart.focus(point)
		assert(chart.unproject(chart.project(point)).is_equal_approx(point))
	var b := g.bearing
	assert(is_equal_approx(b.heading(b.origin+Vector2.UP*10),0.))
	assert(is_equal_approx(b.heading(b.origin+Vector2.RIGHT*2),90.))
	assert(is_equal_approx(b.heading(b.origin+Vector2.LEFT*55),-90.))
	var mouse := InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	mouse.position=chart.project(point)
	chart._gui_input(mouse)
	assert(b.marked and b.pin.is_equal_approx(point))
	g.sky.hour=23.8
	g.sky.tick(10.,g.player.position,false)
	assert(g.sky.day==2)
	assert(g.save_game())
	g.action("continue")
	assert(g.sky.day==2 and g.bearing.marked and g.bearing.pin.is_equal_approx(point))
	g.player.position=g.world.point(point.x,point.y)
	g.bearing.update(g)
	assert(not g.bearing.marked)
	press(KEY_F1)
	assert(g.mode=="help")
	press(KEY_ESCAPE)
	assert(g.mode=="play")
	press(KEY_ESCAPE)
	g.action("settings")
	g.action("prev_Поле зрения")
	assert(g.player.rest_fov==64)
	g.action("opt_Поле зрения")
	assert(g.player.rest_fov==68)
	press(KEY_ESCAPE)
	assert(g.mode=="pause")
	g.action("resume")
	assert(g.bag.add("wood",2) and g.bag.add("stone",3))
	press(KEY_B)
	g.action("make_fire")
	assert(g.mode=="play" and g.camp.choice=="fire" and g.bag.count("fire")==1)
	press(KEY_ESCAPE)
	assert(g.mode=="play" and g.camp.choice=="" and g.bag.count("fire")==1)
	print("PASS map zoom, bearings, marker, day, preferences, mode switching and craft to build")
	g.shutdown()
