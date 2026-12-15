extends RefCounted
## A preview uses the exact height grid without building physics or objects.
const Field = preload("res://scripts/world/height_field.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const MAX_KEY := 2147483646
var field := Field.new()
var digits := ""
var replace := true
var displayed := 0
var delay := .0

func choose(value: int) -> void:
	digits=str(value)
	replace=true
	delay=0.

func valid() -> bool:
	return digits.to_int()>0 and digits.to_int()<=MAX_KEY

func input(key: int) -> void:
	if key==KEY_R:
		choose(randi_range(1,MAX_KEY))
		return
	if key in [KEY_BACKSPACE,KEY_DELETE]:
		digits="" if replace or key==KEY_DELETE else digits.left(-1)
	elif (key>=KEY_0 and key<=KEY_9) or (key>=KEY_KP_0 and key<=KEY_KP_9):
		if replace or digits=="0": digits=""
		if digits.length()>=10: return
		digits+=str(key-KEY_KP_0 if key>=KEY_KP_0 else key-KEY_0)
	else: return
	replace=false
	delay=.15

func tick(chart: Control,dt: float) -> void:
	delay-=dt
	if not valid():
		chart.hide()
		return
	if delay>0.: return
	if displayed!=digits.to_int():
		displayed=digits.to_int()
		field.bake(displayed,true)
		chart.preview(field)
	elif not chart.visible:
		chart.preview(field)

func draw(c: Ink,chart: Control) -> void:
	var p := (c.size*.5-Vector2(531,267)).round()
	c.draw_rect(Rect2(Vector2.ZERO,c.size),Color(Ink.SHADE,.74))
	c.fade(Rect2(0,0,c.size.x*.89,c.size.y),Color("08191df5"),Color("08191d00"))
	c.ridge(p+Vector2(22,15),.7)
	c.tag("Памир   /   Долина",p+Vector2(63,20),Ink.GOLD,0,13,3)
	c.txt("Новая экспедиция",p+Vector2(-2,90),43,Ink.PAPER,0,c.bold)
	c.txt("До темноты соберите дрова, разведите огонь",p+Vector2(0,135),19)
	c.txt("и найдите место для ночлега.",p+Vector2(0,164),19)
	c.tag("Номер мира",p+Vector2(0,228),Ink.GOLD)
	var area := Rect2(p+Vector2(0,245),Vector2(274,59))
	var over := c.active("select_seed",area)
	c.draw_rect(area,Color(Ink.PAPER,.127 if over else .08))
	var text_color := Ink.PAPER if valid() else Ink.RUST
	c.rule(area.position+Vector2.DOWN*area.size.y,area.end,text_color if not valid() else Ink.GOLD,2.)
	var x := area.position+Vector2(16,39)
	c.txt(digits if not digits.is_empty() else "Введите число",x,25 if digits!="" else 18,text_color,0,c.bold,2 if digits!="" else 0)
	if not replace and digits!="" and Time.get_ticks_msec()%1100<580:
		x.x+=c.measure(digits,25,c.spaced(c.bold,2))+4.
		c.rule(x+Vector2.UP*21,x+Vector2.DOWN*4,Ink.GOLD,2.)
	c.button("reroll","Другой мир    R",Rect2(p+Vector2(286,245),Vector2(188,59)))
	c.txt("Введите число от 1 до 2147483646",p+Vector2(1,333),15,Ink.FAINT if valid() else Ink.RUST)
	if c.g.has_save:
		c.txt("Первое сохранение заменит текущую экспедицию.",p+Vector2(0,408),17,Ink.SUN)
	else:
		c.txt("По этому номеру можно заново создать ту же долину.",p+Vector2(0,408),16,Ink.FAINT)
	c.button("depart","Начать путь",Rect2(p+Vector2(0,449),Vector2(274,60)),true,valid())
	c.button("back","Esc   Назад",Rect2(p+Vector2(286,449),Vector2(188,60)))
	chart.position=p+Vector2(561,0)
	chart.size=Vector2.ONE*500
	c.tag("Карта высот",p+Vector2(561,531),Ink.GOLD)
	c.txt("512 × 512 м",p+Vector2(1061,531),16,Ink.FAINT,2)
	if not valid():
		c.draw_rect(Rect2(chart.position,chart.size),Color(Ink.SHADE,.41))
		c.txt("Укажите номер мира",chart.position+chart.size*.5,18,Ink.FAINT,1)
