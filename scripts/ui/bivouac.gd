extends RefCounted
const Ink = preload("res://scripts/ui/ink.gd")

func draw(c: Ink) -> void:
	var g := c.g
	var mid := c.size*.5
	if g.mode=="sleep":
		c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("06151ac2"))
		c.tag("Отдых",mid+Vector2(0,-84),Ink.GOLD,1,15,5)
		c.txt("%02d:%02d"%[int(g.sky.hour),int(g.sky.hour*60)%60],mid+Vector2(0,10),72,Ink.PAPER,1,c.display,2)
		c.draw_rect(Rect2(mid+Vector2(-176,53),Vector2(352,3)),Ink.LINE)
		c.draw_rect(Rect2(mid+Vector2(-176,53),Vector2(352*(1.-g.rest.remaining/g.rest.total),3)),Ink.GOLD)
		c.txt("Esc   Проснуться",mid+Vector2(0,113),16,Ink.FAINT,1)
		return
	c.ridge(mid+Vector2(0,-204))
	c.txt("Отдых в укрытии",mid+Vector2(0,-132),38,Ink.PAPER,1,c.bold)
	c.txt("День %d   ·   %s"%[g.sky.day,g.sky.readout()],mid+Vector2(0,-85),18,Ink.GOLD,1)
	c.txt("Костёр продолжит гореть, сытость и запас воды уменьшатся.",mid+Vector2(0,-27),17,Ink.PAPER,1)
	c.txt("При сильной жажде или голоде вы проснётесь.",mid+Vector2(0,3),17,Ink.FAINT,1)
	c.button("nap","Отдохнуть 2 часа",Rect2(mid+Vector2(-227,49),Vector2(454,51)),true)
	c.button("dawn","Спать до рассвета",Rect2(mid+Vector2(-227,110),Vector2(454,51)),false,g.rest.until_dawn(g.sky.hour)>0.)
	c.button("back","Esc   Назад",Rect2(mid+Vector2(-96,192),Vector2(192,43)))
