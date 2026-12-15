extends Node3D
const Joinery = preload("res://scripts/building/joinery.gd")
const Soil = preload("res://scripts/world/soil.gd")
const B = preload("res://resources/balance.tres")
const EDGE := ["door","wall"]
var soil: Soil
var choice := ""
var ghost: Node3D
var material := ShaderMaterial.new()
var turns := 0
var offset := 0.
var valid := false
var reason := ""
var records: Dictionary={}
var serial := 0
var heat := false
var sheltered := false
var box := BoxShape3D.new()
var query := PhysicsShapeQueryParameters3D.new()

func _init() -> void:
	material.shader=preload("res://shaders/ghost.gdshader")
	query.shape=box
	query.collision_mask=4

func hint() -> String:
	if not valid: return reason+"    ·    Колесо  Дальность     R  Повернуть     ПКМ  Отмена"
	return "ЛКМ  Поставить     R  Повернуть     Колесо  Дальность     ПКМ  Отмена"

func model(id: String,preview_mode: bool) -> Node3D:
	var obj := Node3D.new()
	add_child(obj)
	obj.set_meta("building",id)
	Joinery.model(obj,id,preview_mode)
	if preview_mode:
		for part: MeshInstance3D in obj.find_children("*","MeshInstance3D",true,false):
			part.material_override=material
	return obj

func select(id: String) -> void:
	if is_instance_valid(ghost):
		ghost.visible=false
		ghost.queue_free()
	ghost=null
	choice=id
	offset=0.
	valid=false
	reason=""
	if id!="": ghost=model(id,true)

func adjust(step: int) -> void:
	var stride := .52 if choice=="fire" else 1.51
	offset=clampf(offset+stride*step,-4.53,4.53)

func preview(g: Node) -> void:
	if choice=="": return
	var before := valid
	reason=placement_error(g)
	valid=reason==""
	if before!=valid or not ghost.has_meta("painted"):
		material.set_shader_parameter("tint",Color("50edaf") if valid else Color("ff5540"))
		ghost.set_meta("painted",true)

func placement_error(g: Node) -> String:
	var maximum := 5.75 if choice=="shelter" else 3.7
	var gaze := clampf(1.58/maxf(.01,tan(-g.player.eye.rotation.x)),1.86,maximum)
	var range_m := clampf(gaze+offset,1.51,5.25 if choice=="fire" else 7.9)
	var pos: Vector3=g.player.position-g.player.basis.z*range_m
	if choice!="fire":
		pos.x=snappedf(pos.x,3)
		pos.z=snappedf(pos.z,3)
	ghost.rotation.y=turns*PI/2
	var edge := choice in EDGE
	var radius := .53 if choice=="fire" else (1.61 if choice=="shelter" else 1.48)
	var lo := INF
	var hi := -INF
	for x in range(-2,3):
		for z in range(-2,3):
			var h: float=g.world.surface(pos.x+radius*x*.5,pos.z+radius*z*.5)
			lo=minf(lo,h)
			hi=maxf(hi,h)
	pos.y=hi+.012
	var floor_found := false
	for d: Array in records.values():
		if d[0]=="floor" and Vector2(pos.x-d[1].x,pos.z-d[1].z).length()<.1:
			floor_found=true
			pos.y=d[1].y+.16
			break
	var center := pos
	if edge: pos+=ghost.basis.z*1.5
	ghost.position=pos
	if g.bag.count(choice)<1: return "Сначала создайте предмет"
	if maxf(absf(pos.x),absf(pos.z))>251: return "За пределами долины"
	if not floor_found:
		if edge or choice=="roof": return "Требуется основание"
		if lo<.04: return "Нужна сухая земля"
		if hi-lo>(.22 if choice=="fire" else .61): return "Слишком крутой склон"
	if choice in ["shelter","floor","fire"]:
		var sight := PhysicsRayQueryParameters3D.create(g.player.eye.global_position,center+Vector3.UP*.84,1,[g.player.get_rid()])
		var obstacle := get_world_3d().direct_space_state.intersect_ray(sight)
		if not obstacle.is_empty(): return "Препятствие перед вами"
	if choice=="roof" and support_count(center)<2: return "Нужны две стены"
	for d: Array in records.values():
		if d[1].distance_to(pos)<.5 and (d[0]==choice or not (d[0]=="floor" or choice=="roof" or d[0]=="roof")):
			return "Место занято"
	# Mask 4 includes the hiker, trees, boulders and construction, never the terrain.
	# The foundation samples the terrain above so adjoining edges can meet exactly.
	var size := Vector3(3.26,3.37,3.26)
	if edge: size=Vector3(2.77,2.58,.13)
	if choice=="fire": size=Vector3(1.17,.66,1.17)
	if choice=="floor": size=Vector3(2.79,.14,2.79)
	if choice=="roof": size=Vector3(2.96,.14,2.96)
	box.size=size
	var mid := 2.75 if choice=="roof" else size.y/2+.018
	query.transform=Transform3D(ghost.basis,pos+Vector3.UP*mid)
	if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): return "Место занято"
	return ""

func support_count(center: Vector3) -> int:
	var count := 0
	for item: Array in records.values():
		var local: Vector3=item[1]-center
		if item[0] in EDGE and absf(local.y)<.25 and absf(Vector2(local.x,local.z).length()-1.5)<.05:
			count+=1
	return count

func supported(d: Array) -> bool:
	for item: Array in records.values():
		var local: Vector3=item[1]-d[1]
		if d[0]=="floor" and (item[0] in EDGE or item[0] in ["roof","fire"]) and absf(local.y)<.44 and maxf(absf(local.x),absf(local.z))<=1.51: return true
		if d[0] in EDGE and item[0]=="roof" and local.length()<1.55 and support_count(item[1])<=2: return true
	return false

func spawn(d: Array) -> Node3D:
	var obj := model(d[0],false)
	obj.position=d[1]
	obj.rotation.y=d[2]
	serial+=1
	records[serial]=d
	if soil: soil.add(-serial,d[0],d[1],d[2],1.0)
	obj.set_meta("serial",serial)
	if d[0]=="fire":
		if d.size()==4: d.append(B.initial_fuel)
		obj.get_node("Flame").visible=d[3]
	if d[0]=="door":
		if d.size()==4: d.append(-1.)
		if d[3]: toggle_door(obj,d,true)
	return obj

func place(g: Node) -> void:
	preview(g)
	if not valid:
		g.notify(reason)
		return
	for i in g.bag.slots.size():
		if g.bag.slots[i].get("id")==choice:
			g.bag.take(i)
			spawn([choice,ghost.position,ghost.rotation.y,false])
			g.sound.play("place",ghost.position)
			g.notify("Установлено · "+g.bag.items[choice].title)
			select("")
			g.gather.aim(g)
			return

func toggle_door(obj: Node3D,d: Array,instant:=false) -> void:
	var hinge: Node3D=obj.get_node("Hinge")
	var angle: float=d[4]*PI*.5 if d[3] else 0.
	if instant:
		hinge.rotation.y=angle
		return
	if hinge.has_meta("motion"):
		var old: Tween=hinge.get_meta("motion")
		if old.is_valid(): old.kill()
	var swing := hinge.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	swing.tween_property(hinge,"rotation:y",angle,.28).set_trans(Tween.TRANS_SINE)
	hinge.set_meta("motion",swing)

func fire_hint(d: Array) -> String:
	if d[4]<=0.: return "F   Добавить дрова"
	var s := ceili(d[4])
	return ("E   Потушить" if d[3] else "E   Зажечь костёр")+"   ·   %d:%02d   ·   F  Дрова"%[s/60,s%60]

func fuel(obj: Node3D,g: Node) -> void:
	if not is_instance_valid(obj) or obj.get_meta("building","")!="fire": return
	var d: Array=records[obj.get_meta("serial")]
	if d[4]>=B.fire_capacity-.1:
		g.notify("Костёр уже полон")
		return
	for kind: String in ["wood","stick"]:
		for i in g.bag.slots.size():
			if g.bag.slots[i].get("id")==kind:
				g.bag.take(i)
				d[4]=minf(B.fire_capacity,d[4]+B.fuel_seconds[kind])
				g.sound.play("pickup",obj.position)
				g.notify("Добавлено · "+g.bag.items[kind].title)
				return
	g.notify("Нужна древесина или ветка")

func interact(obj: Node3D,g: Node,tool: bool) -> void:
	var key: int=obj.get_meta("serial")
	var d: Array=records[key]
	if tool:
		if g.bag.held()!="hammer": return
		if supported(d):
			g.notify("Сначала снимите верхние элементы")
			return
		var used: bool=d[0]=="fire" and d[4]<B.initial_fuel
		if not g.bag.add("stone" if used else d[0],int(g.bag.recipes.fire.stone) if used else 1):
			g.notify("Рюкзак полон")
			return
		records.erase(key)
		if soil: soil.remove(-key)
		g.sound.play("tree",obj.position)
		obj.queue_free()
		g.gather.target=null
		g.notify("Камни возвращены" if used else "Разобрано · "+g.bag.items[d[0]].title)
	elif d[0] in ["fire","door"]:
		if d[0]=="fire" and d[4]<=0.:
			g.notify("Добавьте дрова клавишей F")
			return
		if d[0]=="door":
			var local := obj.to_local(g.player.global_position)
			if d[3] and absf(local.z)<.4 and absf(local.x)<.9:
				g.notify("Отойдите от двери")
				return
			if not d[3]: d[4]=1. if local.z>=0. else -1.
		d[3]=not d[3]
		if d[0]=="fire":
			obj.get_node("Flame").visible=d[3]
			g.sound.play("strike",obj.position,-1. if d[3] else -6.)
		else:
			toggle_door(obj,d)
			g.sound.play("hinge",obj.position)

func tick(g: Node,dt:=0.) -> void:
	heat=false
	sheltered=false
	for child: Node3D in get_children():
		if not child.has_meta("serial") or child.is_queued_for_deletion(): continue
		var d: Array=records[child.get_meta("serial")]
		if d[0]=="fire" and d[3]:
			d[4]=maxf(0.,d[4]-dt)
			var f: OmniLight3D=child.get_node("Flame")
			if d[4]<=0.:
				d[3]=false
				f.visible=false
				if g.player.position.distance_to(child.position)<12: g.notify("Костёр погас")
				continue
			var t := Time.get_ticks_msec()*.001
			f.light_energy=(3.42+.36*sin(t*19)+.26*cos(t*7.6))*clampf(d[4]/18.,.33,1.)
			if g.player.position.distance_to(child.position)<B.heat_radius: heat=true
		if d[0] in ["shelter","roof"]:
			var local := child.to_local(g.player.global_position)
			if absf(local.x)<1.5 and absf(local.z)<1.5 and local.y>-.38 and local.y<2.45: sheltered=true
