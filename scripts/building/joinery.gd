extends RefCounted
## Cached construction pieces. Local +Z is the entrance. The preview, placed
## building and restored building share exactly the same physical dimensions.
const G = preload("res://scripts/world/geometry.gd")
const F = preload("res://scripts/world/forms.gd")
const Hearth = preload("res://scripts/building/hearth.gd")
const OAK := Color("704327")
const PINE := Color("9f6841")
const BEAM := Color("513522")
const SLATE := Color("484443")
const IRON := Color("3f4040")
const RED := Color("9b3024")
const OCHRE := Color("e2af58")
const INDIGO := Color("225963")

static func model(root: Node3D,id: String,preview: bool) -> void:
	var skin := G.put(root,Hearth.ring() if id=="fire" else piece(id))
	skin.layers=1 if preview else 3
	if preview: skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if id=="door":
		var hinge := Node3D.new()
		hinge.name="Hinge"
		hinge.position.x=-.61
		root.add_child(hinge)
		var panel := G.put(hinge,piece("leaf"))
		panel.layers=skin.layers
		panel.cast_shadow=skin.cast_shadow
		if not preview: F.solid(hinge,Vector3(.61,1.09,0),Vector3(1.19,2.16,.116))
	if preview: return
	match id:
		"fire":
			F.solid(root,Vector3.UP*.155,Vector3(1.09,.38,1.09))
			Hearth.ignite(root)
		"floor": F.solid(root,Vector3.UP*.08,Vector3(3,.16,3))
		"wall": F.solid(root,Vector3.UP*1.32,Vector3(2.98,2.64,.15))
		"roof": F.solid(root,Vector3.UP*2.72,Vector3(3,.19,3))
		"door":
			for s: int in [-1,1]: F.solid(root,Vector3(s*1.055,1.32,0),Vector3(.89,2.64,.15))
			F.solid(root,Vector3(0,2.41,0),Vector3(1.24,.46,.15))
		"shelter":
			F.solid(root,Vector3(0,.025,0),Vector3(3.17,.179,3.26))
			F.solid(root,Vector3(0,1.06,-1.55),Vector3(3.3,3.12,.19))
			for s: int in [-1,1]:
				F.solid(root,Vector3(s*1.55,1.06,0),Vector3(.21,3.12,3.17))
				F.solid(root,Vector3(s*1.09,1.06,1.55),Vector3(1.12,3.12,.21))
				var slab := F.solid(root,Vector3(s*.977,3.094,0),Vector3(2.28,.17,4.07))
				slab.rotation.z=-s*.495
			F.solid(root,Vector3(0,2.49,1.55),Vector3(1.19,.54,.22))

static func piece(id: String) -> ArrayMesh:
	var key := "camp_"+id
	if G.cache.has(key): return G.cache[key]
	var g := G.new()
	match id:
		"shelter": shelter(g)
		"floor","roof":
			var roof := id=="roof"
			var y := 2.73 if roof else .096
			for i in 13:
				g.box(Vector3(0,y,(i-6)*(3./13.)),Vector3(3.,.124,.228),
					(SLATE if roof else PINE).darkened(.067*(i%3)),G.WOOD)
			for s: int in [-1,1]:
				g.box(Vector3(s*1.34,y-.137,0),Vector3(.156,.171,3.0),BEAM,G.WOOD)
				if not roof:
					for end: int in [-1,1]:
						g.box(Vector3(s*1.31,-.257,end*1.31),Vector3(.22,.56,.22),OAK,G.BARK)
		"wall","door":
			var is_door := id=="door"
			for i in 12:
				var rise := i*.22+.11
				var tint := PINE.darkened((i%4)*.068)
				if not is_door or i>=10:
					g.box(Vector3(0,rise,0),Vector3(2.99,.218,.138),tint,G.WOOD)
				else:
					for s: int in [-1,1]: g.box(Vector3(s*1.09,rise,0),Vector3(.8,.218,.138),tint,G.WOOD)
			for s: int in [-1,1]:
				g.box(Vector3(s*1.38,1.32,0),Vector3(.19,2.64,.19),BEAM,G.WOOD)
				if is_door: g.box(Vector3(s*.679,1.128,0),Vector3(.14,2.245,.214),BEAM,G.WOOD)
				g.box(Vector3(0,1.32+s*1.23,0),Vector3(2.97,.18,.194),OAK,G.WOOD)
			if is_door: g.box(Vector3(0,2.261,0),Vector3(1.6,.161,.228),OAK,G.WOOD)
		"leaf":
			for i in 7: g.box(Vector3(.102+i*.17,1.08,0),Vector3(.167,2.142,.094),OAK.lightened(.039*(i%3)),G.WOOD)
			for s: int in [-1,1]:
				for h: float in [.266,1.898]:
					g.box(Vector3(.61,h,s*.068),Vector3(1.18,.114,.041),BEAM,G.WOOD)
					g.box(Vector3(.209,h,s*.096),Vector3(.372,.063,.019),IRON,G.METAL)
				g.box(Vector3(.61,1.08,.063*s),Vector3(1.765,.092,.036),PINE,G.WOOD,Basis(Vector3.BACK,.989))
				g.box(Vector3(1.052,1.078,.061*s),Vector3(.123,.234,.041),IRON,G.METAL)
				g.tube(Vector3(1.052,1.078,.063*s),Vector3(1.052,1.078,.15*s),.026,.044,OCHRE,G.METAL,8,true)
	return g.finish(key)

static func shelter(g: G) -> void:
	for i in 14:
		var y := -.39+i*.218
		var tone := OAK.lightened([.04,.11,.07,.135,.06][i%5])
		var extent := 1.687+.021*sin(2.4*i)
		g.tube(Vector3(-extent,y,-1.55),Vector3(extent,y,-1.55),.127,.128,tone,G.BARK,10,true)
		for s: int in [-1,1]:
			var v := s*1.55
			if i<12:
				g.tube(Vector3(s*.561,y,1.55),Vector3(s*extent,y,1.55),.129,.129,tone,G.BARK,10,true)
			elif s==1: g.tube(Vector3(-extent,y,1.55),Vector3(extent,y,1.55),.128,.13,tone,G.BARK,10,true)
			if i>=8 and i<12:
				for end: int in [-1,1]:
					g.tube(Vector3(v,y+.098,end*.435),Vector3(v,y+.098,end*extent),.127,.128,tone,G.BARK,10,true)
			else:
				g.tube(Vector3(v,y+.098,-extent),Vector3(v,y+.098,extent),.127,.128,tone,G.BARK,10,true)
	for s: int in [-1,1]:
		g.box(Vector3(s*.611,1.085,1.615),Vector3(.156,2.38,.232),BEAM,G.WOOD)
		g.box(Vector3(s*.611,1.13,1.74),Vector3(.092,2.119,.044),PINE,G.WOOD)
		for end: int in [-1,1]:
			g.box(Vector3(s*1.55,1.79,end*.45),Vector3(.312,1.02,.105),OAK,G.WOOD)
			g.box(Vector3(s*1.55,1.788+end*.418,0),Vector3(.313,.113,1.072),OAK,G.WOOD)
		g.box(Vector3(s*1.548,1.76,0),Vector3(.088,.926,.061),BEAM,G.WOOD)
		g.box(Vector3(s*1.55,1.773,0),Vector3(.081,.062,.904),BEAM,G.WOOD)
		for i in 6:
			g.box(Vector3(0,2.643+i*.153,s*1.55),Vector3(3.41-i*.539,.152,.162),OAK.lightened(.03*(i%3)),G.WOOD)
		var rot := Basis(Vector3.BACK,-s*.495)
		var center := Vector3(s*.99,3.094,0.)
		# Roof shakes overlap along each slope. Rafters seal the visible edge.
		for row in 7:
			for j in 11:
				var pos := center+rot*Vector3(s*(row-3)*.308,.084,(j-5)*.362)
				var shade := SLATE.lightened(.03*((j+row*3)%4))
				g.box(pos,Vector3(.344,.088,.359),shade,G.WOOD,rot*Basis(Vector3.BACK,-s*.115))
		for z: float in [-2.,-1.53,-.27,1.54,2.]:
			g.box(center+Vector3(0,-.012,z),Vector3(2.37,.165,.177),BEAM,G.WOOD,rot)
		g.tube(Vector3(s*1.92,2.587,-2.12),Vector3(s*1.92,2.587,2.12),.09,.097,BEAM,G.BARK,9,true)
	g.tube(Vector3(0,3.703,-2.12),Vector3(0,3.703,2.12),.128,.117,BEAM,G.BARK,11,true)
	g.box(Vector3(0,2.314,1.607),Vector3(1.59,.195,.299),BEAM,G.WOOD)
	g.box(Vector3(0,2.351,1.76),Vector3(1.19,.128,.042),RED,G.WOOD)
	for j in range(-3,4):
		g.box(Vector3(j*.16,2.352,1.792),Vector3(.074,.074,.021),OCHRE,G.PLAIN,Basis(Vector3.BACK,PI*.25))
	for i in 12:
		g.box(Vector3(0,.049,(i-5.5)*.27),Vector3(3.1,.124,.269),PINE.darkened(.022*(i%4)),G.WOOD)
	blanket(g,Vector3(-.831,.129,-.39))
	for i in 5:
		var p := Vector3(.96+(i%3)*.162,.186+floorf(i/3.)*.139,-.978)
		g.tube(p,p+Vector3.BACK*.62,.079,.084,OAK,G.BARK,8,true)

static func blanket(g: G,p: Vector3) -> void:
	g.box(p,Vector3(.89,.038,1.871),RED,G.CLOTH)
	for s: int in [-1,1]:
		for i in 3:
			g.box(p+Vector3((.418-i*.034)*s,.022,0),Vector3(.021,.008,1.853),OCHRE if i!=1 else INDIGO,G.CLOTH)
	for i in range(-3,4):
		var center := p+Vector3.UP*.024+Vector3.BACK*(i*.24)
		g.box(center,Vector3(.169,.012,.169),OCHRE,G.CLOTH,Basis(Vector3.UP,PI*.25))
		g.box(center+Vector3.UP*.009,Vector3(.11,.009,.11),INDIGO,G.CLOTH,Basis(Vector3.UP,PI*.25))
	g.tube(p+Vector3(-.411,.144,-.697),p+Vector3(.411,.144,-.697),.131,.131,INDIGO,G.CLOTH,10,true)
	for s: int in [-1,1]:
		var b := p+Vector3(.26*s,.144,-.697)
		g.tube(b,b+Vector3.RIGHT*.046,.136,.136,OAK,G.CLOTH,10)
