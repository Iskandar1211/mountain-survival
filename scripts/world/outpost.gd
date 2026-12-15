extends RefCounted
## Weathered stone footings, timber frame and split shingles, in local metres.
const G = preload("res://scripts/world/geometry.gd")
const F = preload("res://scripts/world/forms.gd")
const Rock = preload("res://scripts/world/specimens.gd")
const LIGHT := Color("9c7951")
const BURNT := Color("634631")
const DARK := Color("413129")
const SHALE := Color("504c4a")
const STRIP := Color("a42e22")
const CLAY := Color("b69d7d")
const STEEL := Color("514c45")

static func build(site: Node3D,variant: int) -> void:
	var key := "lodge"+str(variant)
	if not G.cache.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed=4142+variant
		var g := G.new()
		frame(g,rng)
		roof(g,rng)
		flue(g,rng)
		details(g)
		g.finish(key)
	var skin := G.put(site,G.cache[key])
	skin.layers=3
	F.solid(site,Vector3(0,.05,-2.17),Vector3(4.86,5.46,.22))
	F.solid(site,Vector3(-1.9,.05,2.17),Vector3(1.05,5.46,.22))
	F.solid(site,Vector3(1.18,.05,2.17),Vector3(2.46,5.46,.22))
	F.solid(site,Vector3(-.71,2.5,2.17),Vector3(1.39,.51,.19))
	F.solid(site,Vector3(1.62,1.27,-1.62),Vector3(.93,3.5,.88))
	for side: int in [-1,1]:
		F.solid(site,Vector3(2.32*side,.05,0),Vector3(.235,5.46,4.42))
		var plate := F.solid(site,Vector3(side*1.44,3.19,0),Vector3(3.14,.22,5.62))
		plate.rotation.z=-side*.415

static func frame(g: G,rng: RandomNumberGenerator) -> void:
	for i in 22:
		var h := (i-10)*.247-.065
		var long := 2.52+rng.randf_range(-.06,.06)
		var tint := BURNT.lerp(LIGHT,rng.randf_range(.08,.71))
		if i<11: tint=tint.darkened(.34)
		g.tube(Vector3(-long,h,-2.17),Vector3(long,h,-2.17),.144,.14,tint,G.BARK,9,true,LIGHT)
		for s: int in [-1,1]:
			var z := 2.32+rng.randf_range(-.04,.15)
			if i>14 and i<19:
				for side: int in [-1,1]:
					g.tube(Vector3(s*2.32,h-.091,side*.583),Vector3(s*2.32,h-.11,side*z),.143,.143,tint,G.BARK,10,true,LIGHT)
			else:
				g.tube(Vector3(s*2.32,h-.091,-z),Vector3(s*2.32,h-.121,z),.143,.142,tint,G.BARK,10,true,LIGHT)
		if i>=20:
			g.tube(Vector3(-long,h,2.17),Vector3(long,h,2.17),.144,.143,tint,G.BARK,10,true,LIGHT)
		else:
			g.tube(Vector3(-long,h,2.17),Vector3(-1.415,h,2.17),.141,.146,tint,G.BARK,10,true,LIGHT)
			var window := i>=15 and i<19
			g.tube(Vector3(-.023,h,2.17),Vector3(.65 if window else long,h,2.17),.141,.144,tint,G.BARK,10,true,LIGHT)
			if window: g.tube(Vector3(1.78,h,2.17),Vector3(long,h,2.17),.143,.144,tint,G.BARK,9,true,LIGHT)
	for x: float in [-1.415,-.03]:
		g.box(Vector3(x,.175,2.21),Vector3(.145,4.17,.275),DARK,G.WOOD)
	g.box(Vector3(-.72,2.343,2.21),Vector3(1.73,.2,.352),DARK,G.WOOD)
	g.box(Vector3(-.72,2.31,2.396),Vector3(1.21,.08,.019),LIGHT,G.WOOD)
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			g.box(Vector3(2.32*side,1.551,end*.579),Vector3(.31,1.19,.08),DARK,G.WOOD)
			g.box(Vector3(2.32*side,1.551+end*.468,0),Vector3(.33,.101,1.3),DARK,G.WOOD)
		g.box(Vector3(1.215+.572*side,1.614,2.176),Vector3(.1,1.227,.34),DARK,G.WOOD)
		g.box(Vector3(1.215,1.614+.51*side,2.194),Vector3(1.33,.137,.33),DARK,G.WOOD)
		g.box(Vector3(1.21,1.599+.183*side,2.381),Vector3(1.53,.146,.053),BURNT.lightened(.09),G.WOOD,Basis(Vector3.BACK,.19*side))
		g.box(Vector3(side*2.456,1.556,0),Vector3(.074,1.05,.061),LIGHT,G.WOOD)
		for i in 8:
			g.box(Vector3(0,2.757+.143*i,2.16*side),Vector3(4.93-.639*i,.145,.147),BURNT.lightened(.036*(i%3)),G.WOOD)
	# Old broken fence posts on either side of the approach.
	for x: float in [-2.72,-1.83,1.97,2.88]:
		var h := rng.randf_range(.29,.88)
		g.tube(Vector3(x,-1.18,3.),Vector3(x+.14,h+.24,3.),.069,.078,BURNT,G.BARK,7,true)
		if absf(x)>2.: g.box(Vector3(signf(x)*2.41,h-.18,3.02),Vector3(1.27,.114,.072),LIGHT,G.WOOD,Basis(Vector3.BACK,.32*x))

static func roof(g: G,rng: RandomNumberGenerator) -> void:
	for s: int in [-1,1]:
		var r := Basis(Vector3.BACK,-s*.415)
		var c := Vector3(1.453*s,3.167,0)
		for i in 8:
			for j in 16:
				if s<0 and ((i==6 and j in [9,10,15]) or (i==7 and j in [8,9,10,15])): continue
				if rng.randf()<.022 and i>0: continue
				var p := c+r*Vector3(s*(i-3.5)*.388,.122+.019*rng.randf(),(j-7.5)*.36)
				var color := SHALE.lerp(BURNT,rng.randf_range(.0,.82))
				g.box(p,Vector3(.481,.072,.361),color.lightened(rng.randf()*.115),G.WOOD,r*Basis(Vector3.BACK,-s*.126))
		for j in 8:
			g.box(c+Vector3.BACK*(j-3.5)*.795,Vector3(3.3,.18,.173),DARK,G.WOOD,r)
		g.tube(Vector3(2.8*s,2.533,-2.92),Vector3(2.8*s,2.53,2.94),.108,.114,BURNT,G.BARK,10,true)
	g.tube(Vector3(0,3.941,-2.91),Vector3(0,3.941,3.),.129,.136,DARK,G.BARK,10,true)

static func flue(g: G,rng: RandomNumberGenerator) -> void:
	for i in 24:
		var c := Vector3(1.629,(i-5)*.245,-1.61)
		var w := .84 if i>=12 else 1.12
		var r := Basis(Vector3.UP,rng.randf_range(-.09,.09)+i*PI*.5)
		for j: int in [-1,1]:
			var tint := SHALE.lerp(CLAY,rng.randf_range(.14,.61))
			g.box(c+r.x*j*.248*w,Vector3(w*.486,.267,w*.935),tint,G.STONE,r)
	g.box(Vector3(1.629,4.578,-1.61),Vector3(1.018,.13,1.018),SHALE,G.STONE)
	g.tube(Vector3(1.629,4.624,-1.61),Vector3(1.629,4.846,-1.61),.237,.237,STEEL,G.METAL,9,true)

static func details(g: G) -> void:
	# A strip of sun-bleached cloth and a faded trail blaze above the shutter.
	g.box(Vector3(1.19,2.45,2.343),Vector3(.51,.364,.044),STRIP,G.WOOD,Basis(Vector3.BACK,-.047))
	g.box(Vector3(1.19,2.45,2.37),Vector3(.188,.188,.022),Color("e4cc96"),G.WOOD,Basis(Vector3.BACK,.739))
	var post := Vector3(-2.423,2.572,2.437)
	g.tube(post,post+Vector3(-.314,2.058,.248),.054,.032,BURNT,G.BARK,8,true)
	for j in 3:
		var start := post+Vector3(-.29,1.992-.15*j,.24)
		var end := start+Vector3(-1.37+j*.22,-.262-.029*j,.21)
		var mid := start.lerp(end,.47)+Vector3(0,-.052,.101)
		var shade := STRIP.lerp(CLAY,.056*j)
		var down := Vector3.DOWN*.156
		g.quad(start,mid,mid+down,start+down,shade,G.CLOTH,Vector3.BACK)
		g.quad(mid,end,end+down,mid+down,shade,G.CLOTH,Vector3.BACK)
	for i in 4:
		var r := Basis(Vector3.BACK,.33-.025*i)
		g.box(Vector3(-1.87+i*.14,.667,2.481),Vector3(.153,2.283,.056),LIGHT.darkened(.03*i),G.WOOD,r)
	g.box(Vector3(-1.724,.793,2.516),Vector3(.724,.1,.063),BURNT,G.WOOD,Basis(Vector3.BACK,.33))
	for j in 2:
		g.box(Vector3(-.724,.95+j*.56,-1.81),Vector3(2.43,.07,.527),BURNT,G.WOOD)
		for i in 3:
			var p := Vector3(-1.632+.417*i+j*.235,.985+j*.56,-1.807)
			g.tube(p,p+Vector3.UP*.269,.106,.098,STEEL,G.METAL,10,true)
			g.tube(p+Vector3.UP*.083,p+Vector3.UP*.205,.107,.107,STRIP if (i+j)%2==0 else CLAY,G.CLOTH,10)
