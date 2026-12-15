extends Control
## Shared drawing primitives in 1280×720 logical units. Actual text rendering
## runs at the native window resolution, independently of the 3D render scale.
const Catalog = preload("res://scripts/inventory/catalog.gd")
const ITEMS = preload("res://assets/icons/items.res")
const PAPER := Color("fff6df")
const GOLD := Color("f7bf70")
const SUN := Color("ffdda2")
const MINT := Color("8cdebf")
const ICE := Color("8ad5f1")
const RUST := Color("ff8264")
const FAINT := Color("afc2be")
const LINE := Color("e6efde32")
const INK := Color("101f23")
const SHADE := Color("07171c")
const CLEAR := Color(0,0,0,0)
var body := font(["Avenir Next","Helvetica Neue","Arial"],500)
var bold := font(["Avenir Next","Helvetica Neue","Arial"],700)
var display := font(["Avenir Next Condensed","Avenir Next","Helvetica Neue"],900)
var light := font(["Avenir Next","Helvetica Neue"],400)
var g: Node
var zones: Dictionary={}
var focus_key := ""
var tracked: Dictionary={}

static func font(families: PackedStringArray,weight: int) -> SystemFont:
	var face := SystemFont.new()
	face.font_names=families
	face.font_weight=weight
	face.allow_system_fallback=true
	face.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_AUTO
	return face

func spaced(face: Font,tracking: int) -> Font:
	if tracking==0: return face
	var k := Vector2i(tracking,1 if face==bold else (2 if face==display else (3 if face==body else 4)))
	if not tracked.has(k):
		var f := FontVariation.new()
		f.base_font=face
		f.spacing_glyph=tracking
		tracked[k]=f
	return tracked[k]

func txt(s: String,p: Vector2,px:=18,col:=PAPER,align:=0,face: Font=null,tracking:=0,shadow:=false) -> void:
	var f := spaced(face if face else body,tracking)
	if align!=0: p.x-=roundf(f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*(.5 if align==1 else 1.))
	p=p.round()
	if shadow:
		draw_string(f,p+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(0,0,0,.52*col.a))
	draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func tag(s: String,p: Vector2,col:=FAINT,align:=0,px:=13,tracking:=2) -> void:
	txt(s.to_upper(),p,px,col,align,bold,tracking)

func measure(s: String,px: int,face: Font=null) -> float:
	return (face if face else body).get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

func rule(a: Vector2,b: Vector2,color:=LINE,w:=1.) -> void:
	draw_line(a,b,color,w,true)

func fade(box: Rect2,left: Color,right: Color,vertical:=false) -> void:
	var a := box.position
	var b := box.end
	var colors := PackedColorArray([left,left,right,right] if vertical else [left,right,right,left])
	draw_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),colors)

func diamond(p: Vector2,r: float,color: Color,filled:=true) -> void:
	var points := PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r,p+Vector2.UP*r])
	if filled: draw_colored_polygon(points,color)
	else: draw_polyline(points,color,1.6,true)

func ridge(p: Vector2,s:=1.,tint:=GOLD) -> void:
	draw_circle(p+Vector2(6,-7)*s,11*s,tint,true,-1,true)
	var left := p+Vector2(-32,15)*s
	var mid := p+Vector2(-9,-13)*s
	var right := p+Vector2(31,15)*s
	var second := p+Vector2(12,-7)*s
	draw_colored_polygon(PackedVector2Array([left,mid,p+Vector2(3,1)*s,second,right]),INK)
	draw_polyline(PackedVector2Array([left,mid,p+Vector2(9,15)*s,right,second,p+Vector2(-5,15)*s,left]),tint,2.6*s,true)
	draw_polyline(PackedVector2Array([left,mid,p+Vector2(-15,4)*s]),PAPER,2.2*s,true)

func icon(id: String,p: Vector2,width: float,alpha:=1.) -> void:
	var i := Catalog.IDS.find(id)
	if i<0: return
	var dest := Rect2(p-Vector2.ONE*width*.5,Vector2.ONE*width)
	var source := Rect2(Vector2(Catalog.origin(i)),Vector2.ONE*Catalog.TILE)
	draw_texture_rect_region(ITEMS,Rect2(dest.position+Vector2(1,3),dest.size),source,Color(0,0,0,.39*alpha))
	draw_texture_rect_region(ITEMS,dest,source,Color(1,1,1,alpha))

func keycap(s: String,p: Vector2,color:=PAPER,px:=13) -> float:
	var w := maxf(22,measure(s,px,bold)+12.)
	var box := Rect2(p-Vector2(0,16),Vector2(w,22))
	draw_rect(box,Color(SHADE,.53*color.a))
	draw_rect(box,Color(color,.54*color.a),false,1)
	txt(s,p+Vector2(w*.5,0),px,color,1,bold)
	return w

func active(id: String,area: Rect2,enabled:=true) -> bool:
	if not enabled: return false
	zones[id]=area
	return focus_key==id if not focus_key.is_empty() else area.has_point(get_local_mouse_position())

func button(id: String,label: String,area: Rect2,primary:=false,enabled:=true) -> void:
	var hover := active(id,area,enabled)
	var tint := (SUN if hover else GOLD) if primary else (Color("e2eedd38") if hover else Color("e2eedd11"))
	var text := (INK if primary else PAPER) if enabled else Color("839794")
	draw_rect(area,tint if enabled else Color("e2eedd09"))
	if not primary: draw_rect(area,Color(GOLD if hover else LINE,.7 if hover else .178),false,1.)
	txt(label,area.get_center()+Vector2(0,6),17,text,1,bold)

func slot(i: int,box: Rect2,selected: bool,small:=false,opacity:=1.) -> void:
	var focus := selected
	var hover := false
	if not small:
		hover=active("s"+str(i),box)
		focus=selected or hover
	var top := Color("294044") if not focus else Color("62452e")
	var bottom := Color("142429") if not focus else Color("302c24")
	var alpha := opacity*(.79 if small else 1.)
	fade(box,Color(top,alpha),Color(bottom,alpha),true)
	if selected:
		draw_rect(box,Color(GOLD,opacity),false,1.8)
		draw_rect(Rect2(box.position,Vector2(box.size.x,3)),Color(GOLD,opacity))
		if small: diamond(Vector2(box.get_center().x,box.position.y-5),3.2,GOLD)
	else:
		draw_rect(box,Color(SUN if hover else PAPER,opacity*(.59 if hover else .22)),false,1.)
	var stack: Dictionary=g.bag.slots[i]
	if not stack.is_empty():
		icon(stack.id,box.get_center(),box.size.x*(.77 if small else .8),opacity)
		if stack.n>1:
			txt(str(stack.n),box.end-Vector2(5,4),14 if small else 16,Color(PAPER,opacity),2,bold,0,true)
	if i<9: txt(str(i+1),box.position+Vector2(5,15),12 if small else 14,Color(SUN if focus else PAPER,opacity*(1. if focus else .74)),0,bold,0,true)
