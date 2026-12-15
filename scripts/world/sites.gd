extends RefCounted
## Exploration state is keyed by the persistent site index, never a Node ID.
const G = preload("res://scripts/world/geometry.gd")
const F = preload("res://scripts/world/forms.gd")
const Outpost = preload("res://scripts/world/outpost.gd")
const Grotto = preload("res://scripts/world/grotto.gd")
const TITLES := ["Дом у озера","Грот у реки","Каменный свод","Старая застава"]
const SUPPLIES := [
	{"rope":1,"water":2}, {"torch":1,"mushroom":2},
	{"pick":1,"water":1}, {"fire":1,"berry":4}]
var places: Array[Node3D]=[]
var boxes: Array[Node3D]=[]
var discovered: Dictionary={}
var searched: Dictionary={}

func add(world: Node3D,center: Vector3) -> void:
	var i := places.size()
	var cave := i in [1,2]
	var site := Node3D.new()
	world.add_child(site)
	site.name="Site%d"%i
	site.position=center
	site.position.y=world.surface(center.x,center.z)
	places.append(site)
	if cave: Grotto.new().build(site,i)
	else: Outpost.build(site,i)
	# Rotate on steep terrain so the entrance remains accessible from below.
	var downhill := Vector2(
		world.height(center.x-2.,center.z)-world.height(center.x+2.,center.z),
		world.height(center.x,center.z-2.)-world.height(center.x,center.z+2.))
	if downhill.length()>.7:
		site.rotation.y=atan2(downhill.x,downhill.y)
		if not world.extended: site.position.y+=minf(.97,downhill.length()*.31)
	world.soil.add(site.get_instance_id(),"refuge",center,site.rotation.y,1.18 if cave else 1.)
	var chest := Node3D.new()
	site.add_child(chest)
	chest.name="Supplies"
	boxes.append(chest)
	chest.set_meta("cache_id",i)
	chest.position=Vector3(.54,0,-.81) if cave else Vector3(1.35,0,.39)
	chest.rotation.y=-.44
	var p := chest.global_position
	chest.position.y=world.surface(p.x,p.z)-site.position.y+.025
	crate(chest)

func crate(root: Node3D) -> void:
	for is_lid: bool in [false,true]:
		var key := "chest_lid" if is_lid else "chest"
		if not G.cache.has(key):
			var g := G.new()
			var center := Vector3(0,.06,.263) if is_lid else Vector3(0,.197,0)
			var height := .115 if is_lid else .4
			var wood := Color("775134")
			var iron := Color("433f40")
			var brass := Color("ebad4a")
			if not is_lid:
				for s: int in [-1,1]:
					g.box(Vector3(s*.384,.13,0),Vector3(.077,.526,.531),wood,G.WOOD)
					g.box(Vector3(0,.159,s*.227),Vector3(.838,.47,.074),wood,G.WOOD)
				g.box(Vector3(0,.119,0),Vector3(.828,.239,.521),Color("392b22"),G.WOOD)
				g.box(Vector3(0,.228,.277),Vector3(.247,.158,.016),Color("a73f2b"),G.WOOD)
				g.box(Vector3(0,.228,.293),Vector3(.076,.076,.018),brass,G.METAL,Basis(Vector3.BACK,PI*.25))
			else:
				g.box(center,Vector3(.86,height,.53),wood.lightened(.12),G.WOOD)
				g.box(center+Vector3(.0,-.074,.29),Vector3(.109,.172,.027),brass,G.METAL)
			for side: int in [-1,1]:
				var c := center+Vector3.RIGHT*.323*side
				for edge: int in [-1,1]:
					g.box(c+Vector3.BACK*.273*edge,Vector3(.072,height,.023),iron,G.METAL)
					g.ellipsoid(c+Vector3.BACK*.289*edge,Vector3(.012,.012,.008),brass,G.METAL,6,3)
				if is_lid: g.box(c+Vector3.UP*.061,Vector3(.073,.017,.559),iron,G.METAL)
			g.finish(key)
		var mesh := G.put(root,G.cache[key],50.)
		if is_lid:
			mesh.name="Lid"
			mesh.position=Vector3(0,.401,-.263)
	F.solid(root,Vector3.UP*.26,Vector3(.86,.53,.54))

func restore(data: Dictionary) -> void:
	discovered=data.get("discovered",{})
	searched=data.get("searched",{})
	for i in boxes.size():
		if searched.has(i): boxes[i].get_node("Lid").rotation.x=-1.89

func collect(i: int,g: Node) -> void:
	if searched.has(i):
		g.notify("Тайник уже пуст")
		return
	var rewards: Dictionary=SUPPLIES[i]
	if not g.bag.add_all(rewards):
		g.notify("Освободите место в рюкзаке")
		return
	searched[i]=true
	discovered[i]=true
	var lid: Node3D=boxes[i].get_node("Lid")
	lid.create_tween().tween_property(lid,"rotation:x",-1.89,.48).set_trans(Tween.TRANS_SINE)
	g.sound.play("pickup",lid.global_position)
	var items := PackedStringArray()
	for key: String in rewards: items.append("%s ×%d"%[g.bag.items[key].title,rewards[key]])
	g.notify("Тайник   ·   "+",  ".join(items))

func visit(g: Node) -> void:
	for i in places.size():
		var here := places[i].to_local(g.player.global_position)
		if here.length_squared()>10.*10.: continue
		if not discovered.has(i):
			discovered[i]=true
			g.notify(TITLES[i]+"   ·   Отмечено на карте")
		var cave := i in [1,2]
		var width := 1.57 if cave else 2.24
		if absf(here.x)<width and absf(here.z)<2.12 and here.y<2.4 and here.y> -3.:
			g.camp.sheltered=true
