extends SceneTree
var g := preload("res://scripts/core/main.gd").new()

func _initialize() -> void:
	g.testing=true
	root.add_child(g)
	await process_frame
	g.start(731,{})
	for i in 50: await physics_frame
	print("fauna ",g.wildlife[0].state," pos ",g.wildlife[0].position)
	assert(g.wildlife[0].state==g.Animal.State.FLEE)
	assert(g.wildlife.size()==8)
	for kind: String in ["floor","wall","door","wall","wall","roof"]:
		g.bag.add(kind)
		g.camp.select(kind)
		g.camp.place(g)
		print("part ",kind," count ",g.camp.records.size())
		if kind=="wall" or kind=="door": g.camp.turns+=1
	assert(g.camp.records.size()==6)
	for weather in 7:
		g.sky.weather=weather
		g.sky.tick(0,g.player.position,false)
		assert(g.sky.rain.emitting==(weather in [2,3,6]))
	g.bag.add("berry",2)
	g.gather.drop(g,0)
	assert(g.gather.drops.size()==1)
	g.autosave=90
	for i in 3: await physics_frame
	assert(g.store.read().drops.size()==1)
	g.action("home")
	assert(g.mode=="menu")
	g.action("continue")
	assert(g.mode=="play" and g.camp.records.size()==6)
	var initial := g.sky.hour
	var seen_night := false
	for second in int(g.vitals.B.day_seconds):
		g.sky.tick(1,g.player.position,true)
		g.vitals.tick(1,false,g.sky.air,false,true)
		if g.sky.hour<5: seen_night=true
		if second%180==0: g.vitals.eat("water")
	assert(seen_night and absf(g.sky.hour-initial)<0.01 and g.vitals.hp>0)
	print("PASS full sheltered day with water")
	g.shutdown()
	print("PASS wildlife, modular construction, precipitation, drop, autosave and continue")
