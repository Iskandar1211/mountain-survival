extends RefCounted
const Effects = preload("res://scripts/world/harvest_fx.gd")
var target: Node3D
var prompt := ""
var drops: Dictionary = {}
var damage: Dictionary = {}
var serial := 10000
var pending := ""
var delay := 0.
var cooldown := 0.

func cancel() -> void:
	pending=""
	Effects.focus(target,false)
	prompt=""
	target=null

func aim(g: Node) -> void:
	var prev := target
	target=null
	prompt=""
	scan(g)
	if prev!=target:
		Effects.focus(prev,false)
		Effects.focus(target,true)

func scan(g: Node) -> void:
	var eye: Camera3D=g.player.eye
	var origin := eye.global_position
	var dir := -eye.global_basis.z
	var ray := PhysicsRayQueryParameters3D.create(origin,origin+dir*4.85,1,[g.player.get_rid()])
	var hit := eye.get_world_3d().direct_space_state.intersect_ray(ray)
	var reach := 4.72 if hit.is_empty() else minf(4.72,origin.distance_to(hit.position)+.31)
	var direct: Node3D
	if not hit.is_empty(): direct=hit.collider.get_parent() as Node3D
	if direct and direct.has_meta("cache_id"):
		target=direct
		prompt="Пустой тайник" if g.world.sites.searched.has(direct.get_meta("cache_id")) else "E   Взять припасы"
		return
	if direct and direct.name=="Hinge": direct=direct.get_parent() as Node3D
	if direct and direct.has_meta("building") and not direct.is_queued_for_deletion():
		target=direct
		var kind: String=direct.get_meta("building")
		var d: Array=g.camp.records[direct.get_meta("serial")]
		if g.bag.held()=="hammer":
			prompt="ЛКМ   Разобрать"
		elif kind=="fire": prompt=g.camp.fire_hint(d)
		elif kind=="door": prompt="E   Закрыть дверь" if d[3] else "E   Открыть дверь"
		elif kind=="shelter" and g.camp.sheltered: prompt="T   Отдохнуть"
		return
	# Allow the flame itself to be aimed at even above the ring of stones.
	for obj: Node3D in g.camp.get_children():
		if not obj.has_meta("serial") or obj.is_queued_for_deletion() or obj.get_meta("building")!="fire": continue
		var v := obj.position+Vector3.UP*.24-origin
		if v.length()<reach and v.dot(dir)>0 and v.cross(dir).length()<.55:
			target=obj
			prompt=g.camp.fire_hint(g.camp.records[obj.get_meta("serial")])
			if g.bag.held()=="hammer": prompt="ЛКМ   Разобрать"
			return
	if direct and direct.has_meta("kind") and g.world.nodes.has(direct.get_meta("id")):
		target=direct
	var best := 1.2 if target==null else .11
	for obj: Node3D in g.world.nearby(origin):
		if obj.position.distance_squared_to(origin)>34.: continue
		var kind: String=obj.get_meta("kind")
		var anchor := obj.get_child(0) as Node3D
		var y := .299
		var radius := .33
		match kind:
			"tree":
				y=1.34
				radius=.44
			"ore": radius=.54
			"stick","wood":
				y=.12
				radius=.41
			"grass","berry":
				y=.38
				radius=.54
		var v := anchor.global_position+Vector3.UP*(y*obj.scale.y)-origin
		var along := dir.dot(v)
		if along<=.05 or along>reach: continue
		var off := v.cross(dir).length()
		var score := off/(radius*obj.scale.y+along*.049)+along*.063
		if score<best:
			best=score
			target=obj
	if target:
		var kind: String=target.get_meta("kind")
		match kind:
			"tree": prompt="ЛКМ   Рубить" if g.bag.held()=="axe" else "Топор  ·  "+target.get_meta("species","Сосна")
			"ore": prompt="ЛКМ   Добыть камень" if g.bag.held()=="pick" else "Кирка  ·  Валун"
			_: prompt="E   "+g.bag.items[kind].title
	elif g.player.position.y<.65:
		prompt="E   Набрать воду"

func begin_swing(g: Node) -> void:
	if cooldown>0. or pending!="": return
	var held: String=g.bag.held()
	if held not in ["axe","pick","hammer"]: return
	pending=held
	delay=.132
	cooldown=.422
	g.held_model.swing=1.
	g.sound.play("swing",g.player.position)

func tick(g: Node,dt: float) -> void:
	cooldown=maxf(0.,cooldown-dt)
	if pending!="":
		delay-=dt
		if delay<=0.:
			if pending==g.bag.held():
				aim(g)
				collect(g,true)
			pending=""
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and target and cooldown<=0.:
		if target.has_meta("kind") and target.get_meta("kind") in ["tree","ore"]:
			begin_swing(g)

func collect(g: Node,tool: bool) -> void:
	if not target:
		if not tool and prompt!="": receive(g,"water",1)
		return
	if target.has_meta("cache_id"):
		if not tool: g.world.sites.collect(target.get_meta("cache_id"),g)
		return
	if target.has_meta("building"):
		g.camp.interact(target,g,tool)
		return
	var source: String=target.get_meta("kind")
	var kind := source
	var id: int=target.get_meta("id")
	var n := 1
	if kind in ["tree","ore"]:
		var required := "axe" if kind=="tree" else "pick"
		if not tool or g.bag.held()!=required:
			g.notify("Нужен инструмент · "+g.bag.items[required].title)
			return
		g.sound.play(kind,target.position)
		var hits := mini(g.vitals.B.harvest_hits,int(damage.get(id,0))+1)
		damage[id]=hits
		var at := target.position+Vector3.UP*(1.03 if kind=="tree" else target.scale.y*.54)
		var toward: Vector3=(g.player.position-target.position).normalized()
		Effects.debris(g.world,at+toward*.2,kind=="tree",13 if hits<3 else 27)
		if hits<g.vitals.B.harvest_hits:
			var anchor := target.get_child(0) as Node3D
			var jolt := anchor.create_tween()
			jolt.tween_property(anchor,"rotation:z",.028,.05)
			jolt.tween_property(anchor,"rotation:z",0.,.28).set_trans(Tween.TRANS_BACK)
			return
		kind="wood" if kind=="tree" else "stone"
		n=g.vitals.B.harvest_yield
	elif tool: return
	if receive(g,kind,n):
		g.world.forget(id)
		damage.erase(id)
		if drops.has(id): drops.erase(id)
		else: g.world.removed[id]=true
		if source=="tree":
			g.sound.play("fallen",target.position)
			Effects.stump(g.world,target.position,target.rotation.y,target.scale.x)
		Effects.harvest(target,g.player,source)
		target=null
		prompt=""

func receive(g: Node,id: String,n: int) -> bool:
	if not g.bag.add(id,n):
		g.notify("Рюкзак полон")
		return false
	g.notify("+%d   %s"%[n,g.bag.items[id].title])
	g.sound.play("pickup",g.player.position)
	return true

func drop(g: Node,i: int) -> void:
	if g.bag.slots[i].is_empty(): return
	var p: Vector3=g.player.position-g.player.basis.z*1.8
	p.x=clampf(p.x,-253,253)
	p.z=clampf(p.z,-253,253)
	p=g.world.point(p.x,p.z)
	var kind: String=g.bag.slots[i].id
	serial+=1
	drops[serial]=[kind,p]
	g.world.resource(serial,kind,p,1)
	g.bag.take(i)
