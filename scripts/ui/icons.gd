extends RefCounted
static func draw(c: Control,p: Vector2,id: String,t: Color) -> void:
	var u := Vector2.UP
	var r := Vector2.RIGHT
	var dark := Color("68482f")
	match id:
		"axe","hammer","pick","stick","torch","wood":
			c.draw_line(p+Vector2(-10,14),p+Vector2(8,-13),t if id in ["wood","stick"] else Color("bc8550"),11 if id=="wood" else 5,true)
			if id=="stick": c.draw_line(p,p+Vector2(-4,-12),t,3,true)
			if id=="wood": c.draw_circle(p+Vector2(-10,14),5,Color("e7b97c"))
			if id=="torch": c.draw_circle(p+Vector2(7,-10),7,t)
			if id in ["axe","hammer","pick"]:
				c.draw_line(p+Vector2(-5,-15),p+Vector2(17,-1),t,5 if id=="pick" else 10,true)
				if id=="axe": c.draw_line(p+Vector2(15,-7),p+Vector2(9,3),t,7,true)
		"berry":
			for d: Vector2 in [u*6,r*6-u*4,-r*6-u*4]: c.draw_circle(p+d,6,t)
		"water":
			c.draw_circle(p-u*4,10,t)
			c.draw_colored_polygon(PackedVector2Array([p-r*9,p+r*9,p+u*16]),t)
			c.draw_arc(p-u*4,6,0.5,1.6,7,Color.WHITE,2,true)
		"grass":
			for i in range(-2,3):
				c.draw_colored_polygon(PackedVector2Array([p+Vector2(-4+i*2,12),p+Vector2(4+i*2,12),p+Vector2(i*7,-16+abs(i)*4)]),t.lightened(i*0.12))
		"fire":
			for i in [-1,1]:
				c.draw_line(p+Vector2(-13,10+i*4),p+Vector2(13,10-i*4),Color("c88650"),4,true)
			c.draw_circle(p,8,t)
			c.draw_colored_polygon(PackedVector2Array([p-r*8,p+r*8,p+u*16-r*3]),t)
			c.draw_circle(p-u*3,4,Color("ffed94"))
		"shelter":
			c.draw_rect(Rect2(p-Vector2(12,2),Vector2(24,15)),t)
			c.draw_colored_polygon(PackedVector2Array([p-r*17,p+r*17,p+u*15]),t)
			c.draw_rect(Rect2(p+Vector2(-4,2),Vector2(8,11)),dark)
		"mushroom":
			c.draw_line(p,p-u*13,Color.BISQUE,7)
			c.draw_arc(p,8,PI,TAU,12,t,10)
		"rope": c.draw_arc(p,11,0,TAU,24,t,5)
		"stone": c.draw_colored_polygon(PackedVector2Array([p+Vector2(-15,6),p+Vector2(-7,-10),p+Vector2(7,-12),p+Vector2(15,4),p+Vector2(4,12)]),t)
		_:
			for i in 3: c.draw_rect(Rect2(p+Vector2(-13,i*9-13),Vector2(26,8)),t.lightened(i*0.1))
			if id=="door": c.draw_circle(p+r*7,3,dark)
