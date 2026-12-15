extends RefCounted
const Ink = preload("res://scripts/ui/ink.gd")
const WHITE := Ink.PAPER
const GOLD := Ink.GOLD
const FAINT := Ink.FAINT
const LINE := Ink.LINE
const MINT := Ink.MINT
const PANEL := Color("11252beb")
const BUILD := preload("res://scripts/inventory/bag.gd").BUILD
var recipe := "axe"

func inventory(c: Ink,p: Vector2,index: int,drag: int,split: bool) -> void:
	var bag: RefCounted=c.g.bag
	var occupied := 0
	for s: Dictionary in bag.slots:
		if not s.is_empty(): occupied+=1
	c.tag("Под рукой",p+Vector2(0,21),GOLD)
	c.tag("Рюкзак",p+Vector2(284,21),GOLD)
	c.txt("%d / 24"%occupied,p+Vector2(680,22),16,FAINT,2,c.bold)
	for i in 24:
		var j := i if i<9 else i-9
		var cols := 3 if i<9 else 5
		var xy := p+Vector2((0. if i<9 else 284.)+80*(j%cols),45+80*floori(float(j)/cols))
		c.slot(i,Rect2(xy,Vector2.ONE*74),i==index)
	c.rule(p+Vector2(258,44),p+Vector2(258,278),LINE)
	c.tag("Состояние",p+Vector2(0,334),GOLD)
	c.rule(p+Vector2(0,351),p+Vector2(678,351),LINE)
	var v: RefCounted=c.g.vitals
	var names := ["Здоровье","Сытость","Вода","Силы","Температура"]
	var values := [v.hp,v.hunger,v.water,v.stamina,v.temp]
	var colors := [Ink.RUST,GOLD,Ink.ICE,MINT,WHITE]
	for i in 5:
		var pos := p+Vector2(i*139,384)
		c.txt(names[i],pos,15,FAINT)
		c.txt("%.1f °C"%v.temp if i==4 else "%d"%roundi(values[i]),pos+Vector2(0,35),25,colors[i],0,c.bold)
	c.txt("ЛКМ   Переместить          ПКМ   Разделить при переносе",p+Vector2(0,479),16,WHITE)
	c.txt("Двойной щелчок   Использовать",p+Vector2(0,508),16,FAINT)
	var item: Dictionary=bag.slots[index]
	var pos := p+Vector2(725,0)
	if item.is_empty():
		for i in 24:
			if not bag.slots[i].is_empty(): break
			if i==23:
				start_guide(c,pos)
				return
		c.draw_rect(Rect2(pos,Vector2(353,515)),PANEL)
		c.diamond(pos+Vector2(176,198),19,GOLD,false)
		c.diamond(pos+Vector2(176,198),7,GOLD)
		c.txt("Свободная ячейка",pos+Vector2(176,269),22,WHITE,1,c.bold)
		c.txt("Перетащите сюда предмет",pos+Vector2(176,309),16,FAINT,1)
	else:
		var id: String=item.id
		var data: Resource=bag.items[id]
		page(c,pos,id,"В рюкзаке    ×%d"%item.n)
		c.txt(data.info,pos+Vector2(176,297),15,FAINT,1)
		var action := "Взять в руку"
		if v.B.food.has(id):
			action="Выпить" if id=="water" else "Съесть"
			var stats: Array=v.B.food[id]
			var desc := PackedStringArray()
			if stats[0]: desc.append("+%d сытость"%stats[0])
			if stats[1]: desc.append("+%d вода"%stats[1])
			c.txt("    ".join(desc),pos+Vector2(176,343),16,MINT,1,c.bold)
		elif id in BUILD: action="Установить"
		elif id in ["grass","rope","wood","stick","stone"]: action="В быстрый доступ"
		c.button("use",action,Rect2(pos+Vector2(22,380),Vector2(309,53)),true)
		c.button("drop","Выбросить   ×1",Rect2(pos+Vector2(22,442),Vector2(309,49)))
	if drag>=0 and not bag.slots[drag].is_empty():
		var cursor := c.get_local_mouse_position()
		var contents: Dictionary=bag.slots[drag]
		c.icon(contents.id,cursor,66)
		var count := ceili(contents.n*.5) if split else int(contents.n)
		c.txt("×%d"%count,cursor+Vector2(25,26),16,WHITE,0,c.bold,0,true)

func start_guide(c: Ink,p: Vector2) -> void:
	c.draw_rect(Rect2(p,Vector2(353,515)),PANEL)
	c.ridge(p+Vector2(175,66),1.17)
	c.txt("Первая стоянка",p+Vector2(176,133),25,WHITE,1,c.bold)
	var list := [
		["stick","Собирайте ветки и камни","Наведите прицел и нажмите E"],
		["axe","Сделайте топор","В мастерской по клавише C"],
		["fire","Поставьте костёр","Зажгите его клавишей E"],
		["shelter","Укройтесь от метели","Верёвка и 4 древесины"]]
	for i in list.size():
		var t := p+Vector2(48,199+i*81)
		c.icon(list[i][0],t,56)
		c.txt(list[i][1],t+Vector2(42,-2),16,WHITE,0,c.bold)
		c.txt(list[i][2],t+Vector2(42,21),14,FAINT)

func page(c: Ink,p: Vector2,id: String,caption: String) -> void:
	c.draw_rect(Rect2(p,Vector2(353,515)),PANEL)
	c.fade(Rect2(p,Vector2(353,222)),Color("47727553"),Color("16292d00"),true)
	c.tag(caption,p+Vector2(176,34),GOLD,1,12,2)
	c.icon(id,p+Vector2(176,138),163)
	var width := c.measure(c.g.bag.items[id].title,25,c.bold)
	c.txt(c.g.bag.items[id].title,p+Vector2(176,254),25 if width<322 else 22,WHITE,1,c.bold)

func shop(c: Ink,p: Vector2,build: bool) -> void:
	var g := c.g
	var b: RefCounted=g.bag
	if build and not recipe in BUILD: recipe="fire"
	if build: construction(c,p)
	else:
		var row := [0,0]
		c.tag("Снаряжение",p+Vector2(0,21),GOLD)
		c.tag("Лагерь",p+Vector2(352,21),GOLD)
		for id: String in b.recipes:
			var col := 1 if id in BUILD else 0
			var at := p+Vector2(352*col,43+68*row[col])
			row[col]+=1
			var rect := Rect2(at,Vector2(328,61))
			var over := c.active("pick_"+id,rect)
			var possible: bool=b.enough(id)
			var marked := id==recipe
			c.draw_rect(rect,Color("65503ac9") if marked else (Color("486067a8") if over else PANEL))
			if marked: c.draw_rect(Rect2(at,Vector2(3,61)),GOLD)
			c.icon(id,at+Vector2(37,31),51,1.0 if possible or marked else .72)
			c.txt(b.items[id].title,at+Vector2(75,37),17,WHITE if possible or marked else FAINT,0,c.bold if marked else c.body)
			if possible:
				c.diamond(at+Vector2(301,31),5,MINT)
			else: c.diamond(at+Vector2(301,31),4.6,Color(FAINT,.42),false)
		c.diamond(p+Vector2(8,482),5,MINT)
		c.txt("Материалов хватает",p+Vector2(27,488),16,WHITE)
		c.txt("Выберите рецепт, чтобы узнать состав",p+Vector2(682,488),15,FAINT,2)
	var pos := p+Vector2(725,0)
	var stock: int=b.count(recipe)
	var crafted := build and stock>0
	page(c,pos,recipe,("Готово    ×%d"%stock) if crafted else "Рецепт")
	var y := 298
	for mat: String in b.recipes[recipe]:
		var at := pos+Vector2(36,y)
		var available: int=b.count(mat)
		var needed := int(b.recipes[recipe][mat])
		c.icon(mat,at+Vector2(6,0),39)
		c.txt(b.items[mat].title,at+Vector2(40,6),17)
		c.txt("%d / %d"%[available,needed],at+Vector2(284,6),17,MINT if available>=needed else Ink.RUST,2,c.bold)
		y+=48
	var enough: bool=b.enough(recipe)
	var action := "Изготовить"
	if build: action="Установить" if crafted else "Сделать и поставить"
	if not enough and not crafted: action="Не хватает материалов"
	var info := "В рюкзаке   ×%d"%stock
	if build: info="R  Повернуть    ·    ПКМ  Отмена"
	c.txt(info,pos+Vector2(176,408),15,FAINT,1)
	c.button("make_"+recipe,action,Rect2(pos+Vector2(22,436),Vector2(309,55)),true,crafted or enough)

func construction(c: Ink,p: Vector2) -> void:
	c.tag("Постройки",p+Vector2(0,21),GOLD)
	for i in BUILD.size():
		var id: String=BUILD[i]
		var at := p+Vector2(229*(i%3),44+198*floori(i/3.))
		var area := Rect2(at,Vector2(218,185))
		var hover := c.active("pick_"+id,area)
		var has: int=c.g.bag.count(id)
		c.draw_rect(area,Color("65503ac9") if id==recipe else (Color("486067a8") if hover else PANEL))
		if id==recipe: c.draw_rect(Rect2(at,Vector2(218,3)),GOLD)
		c.icon(id,at+Vector2(109,78),121)
		c.txt(c.g.bag.items[id].title,at+Vector2(109,161),18,WHITE,1,c.bold)
		if has>0: c.txt("×%d"%has,at+Vector2(200,29),17,MINT,2,c.bold)
	c.txt("Пол служит основанием. Стены и дверь встают на его край.",p+Vector2(0,470),16,WHITE)
	c.txt("Для крыши нужны хотя бы две стены. Молоток разбирает постройки.",p+Vector2(0,500),15,FAINT)
