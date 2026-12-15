extends RefCounted
const Ink = preload("res://scripts/ui/ink.gd")
const WHITE := Ink.PAPER
const DARK := Ink.SHADE
const GOLD := Ink.GOLD
const SKY := Ink.ICE
const TONES := [Ink.RUST,GOLD,SKY,Ink.MINT]
var selected := -1
var last_item := ""
var slot_time := 0.
var hp := 100.
var flash := 0.

func draw(c: Ink,dt: float) -> void:
	var g := c.g
	var size := c.size
	var center := c.size*.5
	if g.vitals.hp<hp-.001: flash=maxf(flash,.32)
	hp=g.vitals.hp
	flash=maxf(0.,flash-dt)
	var frost := clampf((35.7-g.vitals.temp)*.1,0.,.24)
	var warning := maxf(flash,frost)
	if warning>0:
		var color := Color(Ink.RUST if flash>.0 else Color("9ed6ff"),warning)
		c.fade(Rect2(0,0,160,size.y),color,Color(color,0))
		c.fade(Rect2(size.x-160,0,160,size.y),Color(color,0),color)
	c.fade(Rect2(0,0,size.x,117),Color("0213167f"),Color("04161a00"),true)
	c.fade(Rect2(0,size.y-153,size.x,153),Color("05191d00"),Color("061419a1"),true)
	readout(c)
	compass(c,center.x)
	meters(c)
	if selected!=g.bag.selected or last_item!=g.bag.held():
		selected=g.bag.selected
		last_item=g.bag.held()
		slot_time=2.6
	slot_time=maxf(0.,slot_time-dt)
	var bright := clampf(slot_time*2.,.0,1.)
	for i in 9:
		var area := Rect2(Vector2(center.x-259+i*58,size.y-76),Vector2.ONE*54.)
		var occupied: bool=not g.bag.slots[i].is_empty()
		var opacity := 1. if i==selected else lerpf(.83 if occupied else .46,1.,bright)
		c.slot(i,area,i==selected,true,opacity)
	if not last_item.is_empty() and g.camp.choice.is_empty():
		var name_text: String=g.bag.items[last_item].title
		c.txt(name_text,Vector2(center.x,size.y-93),16,Color(WHITE,.69+.31*bright),1,c.bold,0,true)
	if g.settings["Подсказки"]:
		var p := size-Vector2(300,57)
		for pair: Array in [["I","Рюкзак"],["C","Крафт"],["B","Строить"],["M","Карта"]]:
			var w := c.keycap(pair[0],p,GOLD)
			c.txt(pair[1],p+Vector2(w+7,0),15,WHITE,0,c.body,0,true)
			p.x+=134
			if pair[0]=="C": p+=Vector2(-268,29)
	prompt(c,center)

func prompt(c: Ink,mid: Vector2) -> void:
	var g := c.g
	var building: bool=not g.camp.choice.is_empty()
	var text: String=g.camp.hint() if building else g.gather.prompt
	var tint := (Ink.MINT if g.camp.valid else Ink.RUST) if building else WHITE
	c.draw_circle(mid,3.65,Color(0,0,0,.62),true,-1,true)
	c.draw_circle(mid,2.28,tint,true,-1,true)
	var obj: Node3D=g.gather.target
	if not building and is_instance_valid(obj) and obj.has_meta("id"):
		var id: int=obj.get_meta("id")
		if g.gather.damage.has(id):
			var fraction: float= float(g.gather.damage[id])/g.vitals.B.harvest_hits
			c.draw_arc(mid,12.,0.,TAU,40,Color("0d1c22b0"),3.,true)
			c.draw_arc(mid,12.,-PI*.5,-PI*.5+TAU*fraction,40,GOLD,2.6,true)
	if text.is_empty(): return
	var w := c.measure(text,17,c.bold)+38.
	var y := mid.y+36
	c.fade(Rect2(mid.x-w*.5-29,y,29,37),Color(DARK,0.),Color(DARK,.82))
	c.draw_rect(Rect2(mid.x-w*.5,y,w,37),Color(DARK,.82))
	c.fade(Rect2(mid.x+w*.5,y,29,37),Color(DARK,.82),Color(DARK,0.))
	c.txt(text,Vector2(mid.x,y+24),17,tint,1,c.bold)
	if building: c.txt(g.bag.items[g.camp.choice].title,mid+Vector2(0,99),18,WHITE,1,c.bold,0,true)

func compass(c: Ink,cx: float) -> void:
	var bearing := fposmod(-rad_to_deg(c.g.player.rotation.y),360.)
	var dirs := ["С","СВ","В","ЮВ","Ю","ЮЗ","З","СЗ"]
	c.fade(Rect2(cx-220,16,220,43),Color(DARK,0.),Color(DARK,.49))
	c.fade(Rect2(cx,16,220,43),Color(DARK,.49),Color(DARK,0.))
	for i in 72:
		var angle := wrapf(i*5.-bearing,-180,180)
		if absf(angle)>59: continue
		var x := roundf(cx+angle*3.29)
		var a := 1.-smoothstep(38.,61.,absf(angle))
		if i%9==0:
			c.txt(dirs[i/9],Vector2(x,46),16,Color(GOLD if i==0 else WHITE,a),1,c.bold,1,true)
		else:
			c.rule(Vector2(x,36),Vector2(x,45 if i%3==0 else 41),Color(WHITE,a*.69),1.3)
	c.draw_colored_polygon(PackedVector2Array([Vector2(cx-5,22),Vector2(cx+5,22),Vector2(cx,28)]),GOLD)
	var path: RefCounted=c.g.bearing
	if not path.marked and not path.has_home: return
	var point: Vector2=path.pin if path.marked else path.home
	var meters_to: float=point.distance_to(path.origin)
	if not path.marked and meters_to<6.: return
	var difference := wrapf(path.heading(point)-bearing,-180.,180.)
	var marker := Vector2(cx+clampf(difference,-57.,57.)*3.29,59)
	var tint := GOLD if path.marked else Ink.MINT
	c.diamond(marker,8.5,DARK)
	c.diamond(marker,6.,tint)
	c.diamond(marker,3.,DARK)
	if absf(difference)>57.:
		var d := Vector2.RIGHT*signf(difference)
		c.draw_colored_polygon(PackedVector2Array([marker+d*15,marker+d*8+Vector2.UP*4,marker+d*8+Vector2.DOWN*4]),tint)
	var caption := ("Метка" if path.marked else "Лагерь")+"  %d м"%roundi(meters_to)
	c.txt(caption,marker+Vector2(0,22),14,tint,1,c.bold,0,true)

func readout(c: Ink) -> void:
	var sky: Node=c.g.sky
	var hour: float=sky.hour
	var s := "%02d:%02d"%[int(hour),int(hour*60)%60]
	c.fade(Rect2(0,15,325,62),Color("0a1b2083"),Color("0a1b2000"))
	weather(c,Vector2(46,43),sky.weather,sky.daylight)
	c.txt(s,Vector2(73,52),26,WHITE,0,c.bold,0,true)
	c.rule(Vector2(158,30),Vector2(158,56),Color(WHITE,.45))
	c.txt("%s   %.0f °C"%[sky.B.weather.keys()[sky.weather],sky.air],Vector2(175,49),17,WHITE,0,c.body,0,true)

func weather(c: Ink,p: Vector2,condition: int,day: float) -> void:
	var color := GOLD if day>.28 else SKY
	if condition==0:
		if day>.28:
			c.draw_circle(p,7.5,color,false,2,true)
			for i in 8:
				var d := Vector2.RIGHT.rotated(TAU*i/8.)
				c.rule(p+d*11,p+d*16,color,2)
		else:
			c.draw_arc(p,12,-.65,3.74,34,color,2,true)
			c.draw_arc(p+Vector2(5,-6),10.8,.03,3.21,28,color,2,true)
	elif condition in [4,5]:
		for i in range(-1,2):
			var at := p+Vector2(i*3,i*7)
			c.rule(at+Vector2.LEFT*12,at+Vector2.RIGHT*12,WHITE,2)
	else:
		var at := p+Vector2(0,-4)
		for v: Vector2 in [Vector2(-8,1),Vector2(0,-3),Vector2(8,1)]:
			c.draw_circle(at+v,6. if v.x!=0 else 9.,WHITE,true,-1,true)
		c.rule(at+Vector2(-9,5),at+Vector2(9,5),WHITE,4)
		if condition==1: return
		for i in range(-1,2):
			var t := at+Vector2(i*8,11)
			if condition==2: c.rule(t,t+Vector2(-2,5),SKY,2)
			else: c.diamond(t+Vector2(0,2+i%2*3),2.5,SKY)

func meters(c: Ink) -> void:
	var v: RefCounted=c.g.vitals
	var values := [v.hp,v.hunger,v.water,v.stamina]
	var p := Vector2(42,c.size.y-146)
	c.fade(Rect2(0,p.y-24,279,170),Color("041519b9"),Color("04151900"))
	for i in 4:
		var value := clampf(values[i],0.,100.)
		var tint: Color=TONES[i] if value>21 else Color("ff674b")
		var at := p+Vector2(0,i*26)
		glyph(c,i,at,tint)
		c.draw_rect(Rect2(at+Vector2(22,-3),Vector2(129,6)),Color("0a141ada"))
		c.draw_rect(Rect2(at+Vector2(22,-2),Vector2(129,4)),Color(WHITE,.22))
		c.draw_rect(Rect2(at+Vector2(22,-2),Vector2(value*1.29,4)),tint)
		c.txt(str(roundi(value)),at+Vector2(192,5),15,WHITE,2,c.bold,0,true)
	var state := ""
	if c.g.camp.heat: state="Огонь"
	if c.g.camp.sheltered: state+=" + дом" if state!="" else "Укрытие"
	if c.g.camp.sheltered: state="T   Отдых" if not c.g.camp.heat else "T   У огня"
	if v.temp<v.B.hypothermia and state=="": state="Холод"
	var t := p+Vector2(0,110)
	var color := SKY if v.temp<36. else WHITE
	glyph(c,4,t,color)
	c.txt("%.1f °C"%v.temp,t+Vector2(21,5),17,color,0,c.bold,0,true)
	c.txt(state,t+Vector2(192,5),14,GOLD if c.g.camp.heat else color,2,c.bold,0,true)

func glyph(c: Ink,i: int,p: Vector2,tint: Color) -> void:
	match i:
		0:
			for s: int in [-1,1]: c.draw_circle(p+Vector2(4*s,-3),4.8,tint,true,-1,true)
			polygon(c,p,[Vector2(-8,-1),Vector2(0,8),Vector2(8,-1),Vector2(0,-3)],tint)
		1:
			c.rule(p+Vector2(-6,8),p+Vector2(5,-6),tint,2)
			for j in 3:
				var k := p+Vector2(j*3-4,2-j*3)
				c.rule(k,k+Vector2(-1,-6),tint,2.5)
				c.rule(k,k+Vector2(6,-.8),tint,2.5)
		2:
			c.draw_circle(p+Vector2(0,2),5.7,tint,true,-1,true)
			polygon(c,p,[Vector2(-5.5,1),Vector2(0,-9),Vector2(5.5,1)],tint)
		3: polygon(c,p,[Vector2(0,-8),Vector2(6,-8),Vector2(1,-1),Vector2(6,-1),Vector2(-3,9),Vector2(-1,2),Vector2(-6,2)],tint)
		4:
			c.draw_circle(p+Vector2(0,5),4.5,tint,true,-1,true)
			c.rule(p+Vector2(0,-9),p+Vector2(0,4),tint,3.4)
			for j in 3: c.rule(p+Vector2(4,-8+j*4),p+Vector2(7,-8+j*4),tint,1.5)

func polygon(c: Ink,p: Vector2,list: Array,tint: Color) -> void:
	var path := PackedVector2Array()
	for point: Vector2 in list: path.append(p+point)
	c.draw_colored_polygon(path,tint)
