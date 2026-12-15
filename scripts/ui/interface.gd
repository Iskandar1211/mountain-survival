extends "res://scripts/ui/ink.gd"
const TABS := {"bag":"Рюкзак","craft":"Мастерская","build":"Строительство","map":"Карта"}
const KEYS := ["I","C","B","M"]
var bivouac := preload("res://scripts/ui/bivouac.gd").new()
var front := preload("res://scripts/ui/front.gd").new()
var hud := preload("res://scripts/ui/hud.gd").new()
var pack := preload("res://scripts/ui/pack.gd").new()
var chart := preload("res://scripts/ui/chart.gd").new()
var expedition := preload("res://scripts/ui/expedition.gd").new()
var drag := -1
var split := false
var focus_slot := 0
var message := ""
var timer := 0.
var hidden_hud := false
var drawn_mode := ""

func _ready() -> void:
	chart.hide()
	add_child(chart)

func _process(dt: float) -> void:
	if g and g.mode=="setup": expedition.tick(chart,dt)
	timer=maxf(0.,timer-dt)
	queue_redraw()

func change(mode: String) -> void:
	focus_key=""
	drag=-1
	if not g: return
	if mode=="bag":
		focus_slot=g.bag.selected
		if g.bag.slots[focus_slot].is_empty():
			for i in g.bag.slots.size():
				if not g.bag.slots[i].is_empty():
					focus_slot=i
					break
	if mode=="build" and (pack.recipe not in g.bag.BUILD or g.bag.count(pack.recipe)==0):
		pack.recipe="fire"
		for id: String in g.bag.BUILD:
			if g.bag.count(id)>0:
				pack.recipe=id
				break
	if mode=="map": chart.open(g)
	else: chart.hide()
	queue_redraw()

func _draw() -> void:
	if not g: return
	zones.clear()
	drawn_mode=g.mode
	var mid := size*.5
	if g.mode=="play":
		if hidden_hud: return
		hud.draw(self,get_process_delta_time())
	elif g.mode in ["menu","pause","dead"]:
		front.panel(self)
	elif g.mode=="setup":
		expedition.draw(self,chart)
	elif g.mode=="loading":
		draw_rect(Rect2(Vector2.ZERO,size),Color(SHADE,.68))
		ridge(mid+Vector2.UP*30,1.31)
		tag("Собираем экспедицию",mid+Vector2.DOWN*43,PAPER,1,15,3)
	else:
		draw_rect(Rect2(Vector2.ZERO,size),Color(SHADE,.79))
		fade(Rect2(0,0,size.x,size.y*.74),Color("0a1519b9"),Color("14242b00"),true)
		if g.mode=="settings": front.settings(self)
		elif g.mode in ["sleep","rest"]: bivouac.draw(self)
		elif g.mode=="help": controls(mid-Vector2(493,260))
		else:
			var p := mid-Vector2(539,287)
			tabs(p)
			p.y+=74.
			match g.mode:
				"bag": pack.inventory(self,p,focus_slot,drag,split)
				"craft","build": pack.shop(self,p,g.mode=="build")
				"map":
					chart.position=p.round()
					chart.size=Vector2.ONE*516.
					chart.legend(self,p+Vector2(589,0))
	if timer>0 and g.mode not in ["dead","loading","rest","sleep"]:
		var alpha := clampf(timer*3.,0.,1.)
		var p := Vector2(size.x-42,101 if g.mode=="play" else 38)
		var w := measure(message,17,bold)+55
		fade(Rect2(p.x-w,p.y-24,w+15,35),Color(SHADE,0.),Color(SHADE,alpha*.85))
		txt(message,p,17,Color(SUN,alpha),2,bold,0,true)
	if g.settings["FPS"]:
		txt("%d FPS"%Engine.get_frames_per_second(),Vector2(size.x-28,25),14,PAPER,2,bold,0,true)

func tabs(p: Vector2) -> void:
	ridge(p+Vector2(22,16),.68)
	var x := p.x+83
	var i := 0
	for id: String in TABS:
		var w := measure(TABS[id],19,bold)+68.
		var at := Vector2(x,p.y+23)
		var over := active("tab_"+id,Rect2(at-Vector2(6,28),Vector2(w-5,49)))
		var selected: bool=id==g.mode
		var color := GOLD if selected else (PAPER if over else FAINT)
		keycap(KEYS[i],at,color)
		txt(TABS[id],at+Vector2(33,1),19,color,0,bold)
		if selected: draw_rect(Rect2(x,p.y+45,w-32,3),GOLD)
		x+=w
		i+=1
	rule(p+Vector2(0,48),p+Vector2(1078,48))
	var close_button := Rect2(p+Vector2(952,-9),Vector2(126,50))
	var color := GOLD if active("back",close_button) else PAPER
	keycap("Esc",p+Vector2(956,22),color)
	txt("Закрыть",p+Vector2(1005,22),16,color)

func controls(p: Vector2) -> void:
	txt("Управление",p+Vector2(0,20),37,PAPER,0,bold)
	button("back","Esc   Назад",Rect2(p+Vector2(851,-13),Vector2(136,45)))
	var pairs := [
		["W A S D","Идти"],["Shift","Бежать"],["Ctrl","Присесть"],["Пробел","Прыгнуть"],
		["Мышь","Осмотреться"],["1–9","Быстрый выбор"],["Колесо","Сменить предмет"],
		["ЛКМ","Использовать или установить"],["ПКМ","Действие или отмена установки"],
		["E","Собрать, зажечь или открыть"],["F","Подложить дрова"],["R","Повернуть постройку"],
		["I / Tab","Открыть рюкзак"],["C","Мастерская"],["B","Строительство"],
		["M","Карта и метки"],["H","Скрыть интерфейс"],["Esc","Пауза и сохранение"]]
	for i in pairs.size():
		var at := p+Vector2(518*floori(i/9.),80+49*(i%9))
		keycap(pairs[i][0],at,GOLD,14)
		txt(pairs[i][1],at+Vector2(115,0),17)
		rule(at+Vector2(0,18),at+Vector2(459,18))

	txt("T   Отдых в укрытии         F1   Справка",p+Vector2(0,541),16,GOLD)

func navigation(key: int) -> bool:
	if g.mode in ["play","loading"]: return false
	if g.mode=="setup":
		if key==KEY_ESCAPE: return false
		if key in [KEY_ENTER,KEY_KP_ENTER]:
			if expedition.valid(): activate("depart",false)
		else: expedition.input(key)
		return true
	if key==KEY_ENTER or key==KEY_KP_ENTER:
		if g.mode in ["menu","pause","dead"]: activate(focus_key if focus_key!="" else front.highlight,false)
		elif g.mode in ["craft","build"] and zones.has("make_"+pack.recipe): activate("make_"+pack.recipe,false)
		elif g.mode=="rest": g.action("nap")
		elif g.mode=="bag" and not g.bag.slots[focus_slot].is_empty(): g.action("use")
		return true
	if key not in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]: return false
	var direction := 1 if key in [KEY_DOWN,KEY_RIGHT] else -1
	if g.mode in ["menu","pause","dead"]:
		var options: Array=g.menu_rows().keys()
		if not g.has_save: options.erase("continue")
		var current := focus_key if focus_key!="" else front.highlight
		focus_key=options[posmod(options.find(current)+direction,options.size())]
	elif g.mode in ["craft","build"]:
		var list: Array=g.bag.BUILD if g.mode=="build" else g.bag.recipes.keys()
		pack.recipe=list[posmod(list.find(pack.recipe)+direction,list.size())]
	elif g.mode=="bag":
		var step := (3 if focus_slot<9 else 5) if key in [KEY_UP,KEY_DOWN] else 1
		focus_slot=posmod(focus_slot+direction*step,24)
	return true

func activate(key: String,double_click: bool) -> void:
	g.sound.click()
	if key.begins_with("tab_"): g.set_mode(key.substr(4))
	elif key.begins_with("pick_"):
		pack.recipe=key.substr(5)
		if double_click: g.action("make_"+pack.recipe)
	elif key.begins_with("site_"):
		var found: Node3D=g.world.sites.places[key.substr(5).to_int()]
		g.bearing.mark(Vector2(found.position.x,found.position.z))
		chart.focus(g.bearing.pin)
	elif key=="reroll": expedition.input(KEY_R)
	elif key=="select_seed": expedition.replace=true
	elif key in ["depart","continue"]:
		if key=="continue" and not g.has_save: return
		if key=="depart" and not expedition.valid(): return
		g.set_mode("loading")
		await RenderingServer.frame_post_draw
		g.action(key)
	else: g.action(key)

func _gui_input(e: InputEvent) -> void:
	if g.mode in ["play","loading"] or drawn_mode!=g.mode: return
	if e is InputEventMouseMotion:
		focus_key=""
		return
	if not e is InputEventMouseButton or e.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: return
	for key: String in zones:
		if not zones[key].has_point(e.position): continue
		if key.begins_with("s") and key.substr(1).is_valid_int():
			var i := key.substr(1).to_int()
			focus_slot=i
			if e.pressed:
				if e.double_click and not g.bag.slots[i].is_empty():
					g.action("use")
					drag=-1
				else:
					drag=i
					split=e.button_index==MOUSE_BUTTON_RIGHT
			elif drag>=0: g.bag.move(drag,i,split)
		elif e.pressed and e.button_index==MOUSE_BUTTON_LEFT: activate(key,e.double_click)
		break
	if not e.pressed: drag=-1
