extends Control
const Icons = preload("res://scripts/ui/icons.gd")
const WHITE := Color("f9f6e9")
const GOLD := Color("ffc97b")
const DARK := Color("102027eb")
const MUTED := Color("a4baba")
var g: Node
var zones: Dictionary={}
var drag := -1
var split := false
var focus_slot := 0
var message := ""
var timer := 0.0

func _process(dt: float) -> void:
	timer-=dt
	queue_redraw()

func txt(s: String,p: Vector2,px := 18,col := WHITE,center := false) -> void:
	var f := ThemeDB.fallback_font
	if center: p.x-=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/2
	draw_string(f,p+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(0,0,0,0.48))
	draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func button(id: String,s: String,p: Vector2,w := 300.0,enabled := true,h := 46.0) -> void:
	var box := Rect2(p,Vector2(w,h))
	var hover := enabled and box.has_point(get_local_mouse_position())
	if enabled: zones[id]=box
	draw_rect(box,Color("dcac6c") if hover else Color("233940ee"))
	txt(s,p+Vector2(17,h/2+6),17,DARK if hover else (WHITE if enabled else MUTED.darkened(0.3)))

func slot(i: int,p: Vector2,small := false) -> void:
	var box := Rect2(p,Vector2.ONE*(56 if small else 72))
	var active: bool=i==(g.bag.selected if small else focus_slot)
	draw_rect(box,Color("122328cb") if small else DARK)
	if active: draw_rect(Rect2(box.position,Vector2(box.size.x,3)),GOLD)
	draw_rect(box,GOLD if active else Color("ffffff36"),false,2 if active else 1)
	if not small: zones["s"+str(i)]=box
	var s: Dictionary=g.bag.slots[i]
	if i<9: txt(str(i+1),p+Vector2(4,14),12,MUTED)
	if not s.is_empty():
		Icons.draw(self,box.get_center(),s.id,g.bag.items[s.id].tint)
		txt(str(s.n),box.end-Vector2(15 if s.n<10 else 23,5),14)

func _draw() -> void:
	if not g: return
	zones.clear()
	var mid := size/2
	var p := mid-Vector2(400,260)
	var mode: String=g.mode
	if mode=="play":
		vitals_panel()
		compass(mid.x)
		for i in 9: slot(i,Vector2(mid.x-268+i*60,size.y-81),true)
		draw_rect(Rect2(24,22,281,41),Color("102027b0"))
		draw_rect(Rect2(24,22,3,41),GOLD)
		txt(g.sky.readout(),Vector2(41,49),18)
		var keys := ["I","C","B"]
		var titles := ["Рюкзак","Крафт","Стройка"]
		draw_rect(Rect2(size.x-343,size.y-65,319,40),Color("102027b0"))
		for i in 3:
			var pos := Vector2(size.x-331+i*99,size.y-55)
			draw_rect(Rect2(pos,Vector2(21,21)),Color("f8ead3"),false,1)
			txt(keys[i],pos+Vector2(10,16),14,GOLD,true)
			txt(titles[i],pos+Vector2(27,16),15)
		draw_circle(mid,4,Color.BLACK)
		draw_circle(mid,2.5,WHITE)
		if g.camp.choice!="" or g.gather.prompt!="":
			var w := 450 if g.camp.choice!="" else 246
			draw_rect(Rect2(mid+Vector2(-w*0.5,23),Vector2(w,38)),Color("0b1c22b0"))
		txt(g.camp.hint() if g.camp.choice!="" else g.gather.prompt,mid+Vector2(0,49),18,WHITE,true)
		if g.bag.held()!="": txt(g.bag.items[g.bag.held()].title,Vector2(mid.x,size.y-101),16,GOLD,true)
	else:
		if mode!="menu": draw_rect(Rect2(Vector2.ZERO,size),Color(0.015,0.045,0.065,0.38))
		if mode in ["menu","pause","dead"]:
			menu_panel(mode,mid.y)
		else:
			draw_rect(Rect2(p-Vector2(32,40),Vector2(864,600)),DARK)
			txt({"bag":"Рюкзак","craft":"Мастерская","build":"Строительство","settings":"Настройки"}[mode],p,29,GOLD)
			button("back","Esc   Назад",p+Vector2(660,-30),138)
			match mode:
				"bag":
					for i in 24: slot(i,p+Vector2(i%6*80,47+floori(i/6.0)*80))
					var s: Dictionary=g.bag.slots[focus_slot]
					if not s.is_empty():
						var item: Resource=g.bag.items[s.id]
						txt(item.title,p+Vector2(500,89),24)
						txt(item.info,p+Vector2(500,127),14,MUTED)
						button("use","Использовать",p+Vector2(500,177))
						button("drop","Выбросить  ×1",p+Vector2(500,235))
					txt("Перетащить мышью   /   ПКМ и перетаскивание разделяет стопку",p+Vector2(0,413),17,MUTED)
					txt("Первые девять ячеек доступны по клавишам 1–9",p+Vector2(0,452))
					if drag>=0 and not g.bag.slots[drag].is_empty():
						var id: String=g.bag.slots[drag].id
						Icons.draw(self,get_local_mouse_position(),id,g.bag.items[id].tint)
				"craft","build":
					var y := 34
					for id: String in g.bag.recipes:
						if mode=="build" and not id in g.bag.BUILD: continue
						var req := PackedStringArray()
						for mat: String in g.bag.recipes[id]:
							req.append("%s %d/%d"%[g.bag.items[mat].title,g.bag.count(mat),g.bag.recipes[id][mat]])
						var ready: bool=g.bag.enough(id) if mode=="craft" else g.bag.count(id)>0
						button("make_"+id,g.bag.items[id].title,p+Vector2(0,y),261,ready,38)
						txt("    ".join(req) if mode=="craft" else "В рюкзаке ×%d"%g.bag.count(id),p+Vector2(282,y+26),16,WHITE if ready else MUTED)
						y+=43
					if mode=="build": txt("Сначала изготовьте предмет в мастерской [C]",p+Vector2(0,366))
				"settings":
					var y := 31
					for k: String in g.settings:
						button("opt_"+k,k+"     /     "+str(g.settings[k]),p+Vector2(0,y),576,true,39)
						y+=45
	if timer>0: txt(message,Vector2(mid.x,72),19,GOLD,true)
	if g.settings["FPS"]: txt("%d FPS"%Engine.get_frames_per_second(),Vector2(size.x-105,42))

func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouseButton or g.mode=="play": return
	for key: String in zones:
		if not zones[key].has_point(e.position): continue
		if key.begins_with("s") and key.substr(1).is_valid_int():
			var i := key.substr(1).to_int()
			focus_slot=i
			if e.pressed:
				drag=i
				split=e.button_index==MOUSE_BUTTON_RIGHT
			elif drag>=0:
				g.bag.move(drag,i,split)
		elif e.pressed and e.button_index==MOUSE_BUTTON_LEFT: g.action(key)
		break
	if not e.pressed: drag=-1

func fade_box(box: Rect2,left: Color,right: Color) -> void:
	var a := box.position
	var b := box.end
	draw_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),PackedColorArray([left,right,right,left]))

func menu_panel(mode: String,cy: float) -> void:
	var x := size.x*0.085
	fade_box(Rect2(0,0,size.x*0.71,size.y),Color("071820f7"),Color("07182000"))
	var logo := Vector2(x,cy-194)
	var ridge := PackedVector2Array([Vector2(0,10),Vector2(13,-8),Vector2(19,-1),Vector2(29,-16),Vector2(49,10),Vector2(0,10)])
	for i in ridge.size(): ridge[i]+=logo
	draw_polyline(ridge,GOLD,2,true)
	draw_line(logo+Vector2(12,10),logo+Vector2(20,-2),GOLD,2,true)
	txt("M O U N T A I N    S U R V I V A L",logo+Vector2(68,6),15,GOLD)
	var title: String={"menu":"Lost in Pamir","pause":"Пауза","dead":"Экспедиция окончена"}[mode]
	for i in 2: txt(title,Vector2(x-4+i,cy-101),75 if mode=="menu" else 56)
	fade_box(Rect2(x,cy-72,402,1),GOLD,Color("ffc97b00"))
	var rows: Dictionary=g.menu_rows()
	var y := cy-37
	for key: String in rows:
		var area := Rect2(x,y,322,49)
		var enabled := key!="continue" or bool(g.has_save)
		if enabled: zones[key]=area
		var hover := enabled and area.has_point(get_local_mouse_position())
		if hover:
			fade_box(area,Color("ffc97bf2"),Color("ffc97b80"))
			draw_line(Vector2(x+282,y+19),Vector2(x+289,y+25),DARK,2,true)
			draw_line(Vector2(x+289,y+25),Vector2(x+282,y+31),DARK,2,true)
		else:
			fade_box(area,Color("0d242bab"),Color("0d242b26"))
			draw_rect(Rect2(x,y+8,2,33),GOLD if enabled else MUTED.darkened(0.5))
		txt(rows[key],Vector2(x+21,y+31),20,DARK if hover else (WHITE if enabled else MUTED.darkened(0.22)))
		y+=58

func compass(cx: float) -> void:
	var bearing := fposmod(-rad_to_deg(g.player.rotation.y),360.0)
	var directions := ["С","СВ","В","ЮВ","Ю","ЮЗ","З","СЗ"]
	fade_box(Rect2(cx-195,22,195,41),Color("10202700"),Color("102027b8"))
	fade_box(Rect2(cx,22,195,41),Color("102027b8"),Color("10202700"))
	for i in 72:
		var angle := wrapf(i*5-bearing,-180,180)
		if absf(angle)>58: continue
		var x := cx+angle*3.05
		if i%9==0:
			txt(directions[i/9],Vector2(x,49),16,GOLD if i==0 else WHITE,true)
		else:
			draw_line(Vector2(x,40),Vector2(x,49 if i%3==0 else 45),Color("fff6e3ac"),1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(cx-5,24),Vector2(cx+5,24),Vector2(cx,31)]),GOLD)

func vitals_panel() -> void:
	var v: RefCounted=g.vitals
	var y := size.y-152
	var values := [v.hp,v.hunger,v.water,v.stamina]
	var labels := ["Здоровье","Сытость","Вода","Силы"]
	var tones := [Color("ff8a78"),GOLD,Color("74caee"),Color("a9daa7")]
	fade_box(Rect2(24,y-23,255,150),Color("0b2029ec"),Color("0b2029b0"))
	for i in 4:
		var value := clampf(values[i],0,100)
		var tone: Color=tones[i] if value>25 else Color("ff5b45")
		txt(labels[i],Vector2(39,y),14)
		draw_rect(Rect2(121,y-8,100,5),Color("ffffff33"))
		draw_rect(Rect2(121,y-8,value,5),tone)
		txt(str(roundi(value)),Vector2(249,y),14,tone,true)
		y+=26
	draw_line(Vector2(40,y-10),Vector2(260,y-10),Color("ffffff47"))
	txt("Тело   %.1f °C"%v.temp,Vector2(39,y+13),16,WHITE if v.temp>=35 else Color("76cdff"))
	if g.camp.heat or g.camp.sheltered:
		var state := "Огонь" if g.camp.heat else "Укрытие"
		if g.camp.heat and g.camp.sheltered: state="Огонь + дом"
		txt(state,Vector2(211,y+13),14,GOLD,true)
