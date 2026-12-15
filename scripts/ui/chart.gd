extends "res://scripts/ui/ink.gd"
const Ink = preload("res://scripts/ui/ink.gd")
const G = preload("res://scripts/world/geometry.gd")
var paper := TextureRect.new()
var mat := ShaderMaterial.new()
var center := Vector2.ZERO
var zoom := 0
var side := 512.
var source: int=0

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_STOP
	clip_contents=true
	paper.show_behind_parent=true
	paper.mouse_filter=MOUSE_FILTER_IGNORE
	paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.material=mat
	mat.shader=preload("res://shaders/chart.gdshader")
	mat.set_shader_parameter("fibers",G.NOISE)

func preview(field: RefCounted) -> void:
	g=null
	zoom=0
	source=0
	var blank := Image.create(1,1,false,Image.FORMAT_L8)
	mat.set_shader_parameter("stands",ImageTexture.create_from_image(blank))
	mat.set_shader_parameter("elevations",field.texture)
	paper.texture=field.texture
	focus(Vector2.ZERO)
	show()

func open(game: Node) -> void:
	g=game
	if source!=g.world.get_instance_id():
		source=g.world.get_instance_id()
		zoom=0
		var forest := Image.create(257,257,false,Image.FORMAT_L8)
		for obj: Node3D in g.world.nodes.values():
			if obj.get_meta("kind")!="tree": continue
			var x := roundi((obj.position.x+256.)*.5)
			var y := roundi((obj.position.z+256.)*.5)
			for a in range(-2,3):
				for b in range(-2,3):
					var tint := clampf(1.0-.33*Vector2(a,b).length(),0.,1.)
					forest.set_pixel(x+a,y+b,Color.WHITE*maxf(tint,forest.get_pixel(x+a,y+b).r))
		mat.set_shader_parameter("elevations",g.world.field.texture)
		mat.set_shader_parameter("stands",ImageTexture.create_from_image(forest))
		paper.texture=g.world.field.texture
	focus(g.bearing.origin)
	show()

func focus(target: Vector2) -> void:
	side=512./pow(2.,zoom)
	var limit := Vector2.ONE*(256.-side*.5)
	center=target.clamp(-limit,limit)
	mat.set_shader_parameter("center",center)
	mat.set_shader_parameter("span",side)
	queue_redraw()

func project(point: Vector2) -> Vector2:
	return size*((point-center)/side+Vector2.ONE*.5)

func unproject(pos: Vector2) -> Vector2:
	return center+(pos/size-Vector2.ONE*.5)*side

func _gui_input(event: InputEvent) -> void:
	if not g or not visible or not event is InputEventMouseButton or not event.pressed: return
	match event.button_index:
		MOUSE_BUTTON_LEFT: g.bearing.mark(unproject(event.position))
		MOUSE_BUTTON_RIGHT: g.bearing.marked=false
		MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
			var point := unproject(event.position)
			var step := 1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1
			zoom=clampi(zoom+step,0,2)
			focus(point-(event.position/size-Vector2.ONE*.5)*512./pow(2.,zoom))
	queue_redraw()
	accept_event()

func _draw() -> void:
	if not g:
		var p := size*.5
		draw_line(p,p+Vector2(22,-22),INK,2.,true)
		draw_rect(Rect2(p+Vector2(21,-36),Vector2(83,29)),INK)
		tag("Старт",p+Vector2(63,-17),PAPER,1,12)
		diamond(p,11.,INK)
		diamond(p,6.,GOLD)
		draw_rect(Rect2(Vector2.ZERO,size),Color(PAPER,.77),false,2.)
		return
	var site_list: RefCounted=g.world.sites
	for i: int in site_list.discovered:
		var n: Node3D=site_list.places[i]
		var here := project(Vector2(n.position.x,n.position.z))
		draw_circle(here,11,Color(INK,.94),true,-1,true)
		txt(str(i+1),here+Vector2(0,5),14,PAPER,1,bold)
	for d: Array in g.camp.records.values():
		if d[0] not in ["roof","shelter","fire"]: continue
		var at := project(Vector2(d[1].x,d[1].z))
		diamond(at,10,INK)
		diamond(at,7,MINT if d[0]!="fire" else GOLD)
	var player := project(g.bearing.origin)
	if g.bearing.marked:
		var mark := project(g.bearing.pin)
		draw_dashed_line(player,mark,Color(INK,.84),2.,6.,true,true)
		diamond(mark,11,INK)
		diamond(mark,8,GOLD)
		diamond(mark,4,INK)
	var dir := Vector2.UP.rotated(-g.player.rotation.y)
	draw_circle(player,10,INK,true,-1,true)
	var left := Vector2(-dir.y,dir.x)
	var outline := PackedVector2Array([player+dir*17,player-left*7-dir*6,player-dir*3,player+left*7-dir*6,player+dir*17])
	draw_polyline(outline,INK,3.,true)
	draw_colored_polygon(outline,Color("fff5dd"))
	var north := Vector2(size.x-34,40)
	rule(north,north+Vector2.DOWN*20,INK,2)
	diamond(north,5,INK)
	txt("С",north+Vector2.UP*10,15,INK,1,bold)
	var length_m := 64./pow(2.,zoom)
	var p := Vector2(22,size.y-24)
	rule(p,p+Vector2.RIGHT*(size.x/8),INK,2)
	for end: float in [0.,1.]:
		var tick := p+Vector2(end*size.x/8,0)
		rule(tick,tick+Vector2.UP*7,INK,2)
	txt("%d м"%int(length_m),p+Vector2(size.x/16.,-8),12,INK,1,bold)
	draw_rect(Rect2(Vector2.ZERO,size),Color(PAPER,.77),false,2.)

func legend(c: Ink,p: Vector2) -> void:
	var b: RefCounted=c.g.bearing
	var sites: RefCounted=c.g.world.sites
	c.tag("Долина Памира",p+Vector2(0,24),GOLD)
	c.txt("День %d  ·  %s"%[c.g.sky.day,c.g.sky.readout()],p+Vector2(0,64),19,PAPER)
	c.rule(p+Vector2(0,96),p+Vector2(481,96))
	c.tag("Найдено   %d / 4"%sites.discovered.size(),p+Vector2(0,132),GOLD)
	for i in 4:
		var target := p+Vector2(11,171+i*38)
		var seen: bool=sites.discovered.has(i)
		c.draw_circle(target,11,Color(PAPER,.81 if seen else .19),true,-1,true)
		c.txt(str(i+1),target+Vector2(0,5),14,INK,1,c.bold)
		c.txt(sites.TITLES[i] if seen else "Не исследовано",target+Vector2(26,6),17,PAPER if seen else FAINT)
		if seen:
			var n: Node3D=sites.places[i]
			var pos := Vector2(n.position.x,n.position.z)
			var distance := "%.0f м"%pos.distance_to(b.origin)
			var box := Rect2(target-Vector2(11,18),Vector2(482,36))
			if c.active("site_"+str(i),box): c.draw_rect(box,Color(GOLD,.1))
			c.txt("Пусто" if sites.searched.has(i) else "Припасы",target+Vector2(290,6),14,FAINT if sites.searched.has(i) else MINT)
			c.txt(distance,target+Vector2(466,6),16,GOLD,2,c.bold)
	c.rule(p+Vector2(0,319),p+Vector2(481,319))
	if b.marked:
		c.diamond(p+Vector2(11,356),7,GOLD)
		c.txt("До метки   %d м"%roundi(b.origin.distance_to(b.pin)),p+Vector2(37,362),18,GOLD)
	else:
		c.txt("Выберите точку на карте",p+Vector2(0,362),18,PAPER)
	if b.has_home:
		c.diamond(p+Vector2(11,395),7,MINT)
		c.txt("Лагерь   %d м"%roundi(b.origin.distance_to(b.home)),p+Vector2(37,401),18,MINT)
	c.txt("ЛКМ   Отметить      ПКМ   Удалить метку",p+Vector2(0,461),16,PAPER)
	c.txt("Колесо   Масштаб     ·     Мир %d"%c.g.key,p+Vector2(0,495),15,FAINT)
