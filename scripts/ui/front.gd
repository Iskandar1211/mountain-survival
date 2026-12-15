extends RefCounted
const Ink = preload("res://scripts/ui/ink.gd")
const WHITE := Ink.PAPER
const GOLD := Ink.GOLD
const BLACK := Ink.SHADE
const PALE := Ink.FAINT
var highlight := ""
var transition := 1.

func panel(c: Ink) -> void:
	var mode: String=c.g.mode
	var h := c.size.y
	var w := c.size.x
	var x := roundf(w*.081)
	var cy := roundf(h*.5)
	var panorama := mode=="menu"
	var dead := mode=="dead"
	if not panorama: c.draw_rect(Rect2(Vector2.ZERO,c.size),Color(BLACK,.34))
	c.fade(Rect2(0,0,w*.63,h),Color("06161ced"),Color("0a242d00"))
	c.fade(Rect2(0,0,w*.39,h),Color("06161c84"),Color("071c2300"))
	c.fade(Rect2(0,h-227,w,227),Color("06161c00"),Color("06161c8f"),true)
	var theme := Color("ef9b74") if dead else GOLD
	var p := Vector2(x,cy-221)
	c.ridge(p+Vector2(24,0),.79,theme)
	c.tag("Mountain Survival",p+Vector2(66,6),theme,0,14,4)
	if panorama:
		c.txt("LOST IN",Vector2(x+3,cy-137),28,WHITE,0,c.bold,10,true)
		c.txt("PAMIR",Vector2(x-4,cy-37),117,WHITE,0,c.display,3,true)
		c.fade(Rect2(x+3,cy-14,342,1),Color(theme,.69),Color(theme,0))
	else:
		c.txt("Путь окончен" if dead else "Пауза",Vector2(x-2,cy-109),62,WHITE,0,c.bold,0,true)
		c.txt("День %d     ·     %s"%[c.g.sky.day,c.g.sky.readout()],Vector2(x,cy-63),18,PALE)
	var rows: Dictionary=c.g.menu_rows()
	var y := cy+16 if panorama else cy-16
	var label := ""
	for key: String in rows:
		var box := Rect2(x-8,y,347,54)
		var enabled := key!="continue" or bool(c.g.has_save)
		if c.active(key,box,enabled): label=key
		y+=58
	if label.is_empty(): label="resume" if mode=="pause" else ("continue" if panorama and c.g.has_save else "new")
	if label!=highlight:
		transition=0.
		highlight=label
	transition=move_toward(transition,1.,c.get_process_delta_time()*8.)
	y=cy+16 if panorama else cy-16
	for key: String in rows:
		var on := key==highlight
		var enabled := key!="continue" or bool(c.g.has_save)
		var k := smoothstep(.0,1.,transition) if on else 0.
		var at := Vector2(x+13,y+26)
		if on:
			c.fade(Rect2(x-3,y+2,316,51),Color("efb57027"),Color("f7bf7000"))
			c.diamond(at,8,theme,false)
			c.diamond(at,3,theme)
		else: c.diamond(at,2.8,Color(theme,.68 if enabled else .31))
		c.txt(rows[key],Vector2(x+37+k*7.,y+34),22,theme if on else (WHITE if enabled else Color(PALE,.54)),0,c.bold if on else c.body,0,true)
		y+=58
	if panorama:
		c.rule(Vector2(x,h-48),Vector2(x+27,h-48),Color(WHITE,.47))
		c.tag("Памир",Vector2(x+41,h-43),Color(WHITE,.69),0,12,3)
		c.diamond(Vector2(x+136,h-48),3.,Color(theme,.87))
		c.txt("0.3",Vector2(x+153,h-43),14,Color(WHITE,.78),0,c.body,1)

func settings(c: Ink) -> void:
	var origin := c.size*.5-Vector2(522,277)
	c.txt("Настройки",origin+Vector2(0,31),36,WHITE,0,c.bold)
	c.button("back","Esc   Назад",Rect2(origin+Vector2(904,-4),Vector2(140,44)))
	var columns := [
		["Разрешение","Полный экран","Графика","Тени","Дальность","VSync","FPS"],
		["Звук","Мышь","Поле зрения","Качание камеры","Подсказки"]]
	for col in 2:
		var pos := origin+Vector2(col*544,92)
		c.tag("Изображение" if col==0 else "Звук и управление",pos,GOLD)
		c.rule(pos+Vector2(0,15),pos+Vector2(500,15),Ink.LINE)
		for i in columns[col].size():
			var key: String=columns[col][i]
			var active: bool=not (key=="Разрешение" and c.g.settings["Полный экран"])
			var p := pos+Vector2(0,23+57*i)
			var area := Rect2(p,Vector2(500,52))
			var value: Variant=c.g.settings[key]
			var readout := str(value)
			if value is bool: readout="Вкл" if value else "Выкл"
			if key=="Мышь": readout="%.1f"%value
			if key=="Дальность": readout+=" м"
			if key=="Звук": readout+=" %"
			if key=="Поле зрения": readout+="°"
			var hover := c.active("prev_"+key,Rect2(p+Vector2(270,2),Vector2(60,48)),active)
			if c.active("opt_"+key,Rect2(p,Vector2(500,52)),active): hover=true
			c.draw_rect(area,Color("efd2a023") if hover else Color("a7cec80e"))
			c.txt(key,p+Vector2(16,33),17,WHITE if active else PALE)
			c.txt(readout,p+Vector2(387,33),17,GOLD if active else PALE,1,c.bold)
			if active:
				for s: int in [-1,1]:
					var b := p+Vector2(387+91*s,26)
					c.draw_polyline(PackedVector2Array([b+Vector2(-4*s,-6),b+Vector2(2*s,0),b+Vector2(-4*s,6)]),GOLD if hover else PALE,2,true)
	c.txt("Настройки применяются сразу",origin+Vector2(1,565),15,PALE)
