extends SceneTree
var g := preload("res://scripts/core/main.gd").new()

func check(ok: bool,msg: String) -> void:
	if not ok:
		push_error(msg)
		quit(1)
		assert(ok,msg)
	print("PASS ",msg)

func _initialize() -> void:
	g.testing=true
	root.add_child(g)
	await process_frame
	check(g.mode=="menu","menu")
	g.start(731,{})
	for i in 46: await physics_frame
	var b := g.bag
	var w := g.world
	for kind: String in ["stick","stick","stone","stone","stone","stone","stone","wood","wood","grass","grass"]:
		for obj: Node3D in w.nodes.values():
			if obj.get_meta("kind")!=kind or obj.position.length()>35: continue
			g.player.position=w.point(obj.position.x,obj.position.z+1.7)+Vector3.UP*0.2
			g.player.eye.look_at(obj.position+Vector3.UP*0.34)
			g.gather.aim(g)
			if g.gather.target!=obj: continue
			g.gather.collect(g,false)
			break
	check(b.craft("axe"),"collect and craft axe")
	check(b.craft("fire"),"craft fire")
	for i in 9:
		if b.slots[i].get("id")=="axe": b.selected=i
	for obj: Node3D in w.nodes.values():
		if obj.get_meta("kind")=="tree" and obj.position.length()<35:
			g.player.position=w.point(obj.position.x,obj.position.z+2)
			g.player.eye.look_at(obj.position+Vector3.UP*1.4)
			g.gather.aim(g)
			if g.gather.target!=obj: continue
			for i in 3: g.gather.collect(g,true)
			break
	check(b.count("wood")==5 and b.craft("rope") and b.craft("shelter"),"chop and craft hut")
	g.player.position=w.point(0,0)+Vector3.UP*0.05
	g.player.rotation.y=0
	g.player.eye.rotation.x=-0.4
	g.camp.select("fire")
	g.camp.place(g)
	check(g.camp.records.size()==1,"place fire")
	await physics_frame
	g.player.eye.look_at(g.camp.records[1][1]+Vector3.UP*0.18)
	g.gather.aim(g)
	g.gather.collect(g,false)
	g.vitals.temp=34
	for i in 20: await physics_frame
	check(g.camp.heat and g.vitals.temp>34,"light and warm")
	g.player.rotation.y=PI
	g.camp.select("shelter")
	g.camp.place(g)
	check(g.camp.records.size()==2,"place shelter")
	b.add("shelter")
	g.camp.select("shelter")
	g.camp.place(g)
	check(g.camp.records.size()==2 and b.count("shelter")==1,"block overlap")
	g.camp.select("")
	g.player.position=g.camp.records[2][1]
	g.camp.tick(g)
	check(g.camp.sheltered,"cover")
	g.sky.tick(245,g.player.position,true)
	check(g.sky.hour>=23,"night")
	g.set_mode("pause")
	check(g.save_game() and g.save_game(),"two saves")
	var file := FileAccess.open(g.store.path,FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	g.action("continue")
	check(g.key==731 and g.world.removed.size()==12 and g.bag.count("axe")==1 and g.camp.records[1][3] and g.sky.hour>=23,"restore backup")
	g.vitals.hp=0
	g.vitals.hunger=0
	for i in 3: await physics_frame
	check(g.mode=="dead","death")
	g.shutdown()
