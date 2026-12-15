extends RefCounted
## Harvestables. Mesh variation is seeded by the persistent resource number.
const G = preload("res://scripts/world/geometry.gd")

static func create(kind: String, variant: int) -> ArrayMesh:
	var key := "field_%s_%s"%[kind,variant]
	if G.cache.has(key): return G.cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed=1819+variant*17
	var g := G.new()
	match kind:
		"stick","wood": timber(g,rng,kind=="wood")
		"ore","stone": boulder(g,rng,kind=="ore")
		"grass","berry": shrub(g,rng,kind=="berry")
		"mushroom": fungi(g,rng)
		_: parcel(g)
	return g.finish(key)

static func timber(g: G,rng: RandomNumberGenerator,log_piece: bool) -> void:
	var color := Color("704329").lerp(Color("96563a"),rng.randf())
	if log_piece:
		g.tube(Vector3(-0.62,0.172,0),Vector3(0.62,0.149,0),0.18,0.145,color,G.BARK,12,true)
		for i in 8:
			var a := i*TAU/8.0
			var d := Vector3(0,cos(a),sin(a))
			var start := Vector3(-0.61,0.173,0)+d*0.169
			var end := Vector3(0.59,0.15,0)+d*0.136
			g.tube(start.lerp(end,rng.randf()*0.4),end.lerp(start,rng.randf()*0.5),
				0.013,0.019,color.darkened(0.25),G.BARK,4)
		g.tube(Vector3(0.19,0.19,0),Vector3(0.31,0.37,0.14),0.075,0.05,color,G.BARK,7,true)
		g.tube(Vector3(-0.23,0.16,-0.01),Vector3(-0.19,0.23,-0.23),0.062,0.034,color,G.BARK,6,true)
		return
	var bend := rng.randf_range(-0.065,0.045)
	var joint := Vector3(0.08,0.058,bend)
	g.tube(Vector3(-0.58,0.055,0),joint,0.054,0.041,color,G.BARK,8,true)
	g.tube(joint,Vector3(0.61,0.031,-0.09),0.041,0.025,color,G.BARK,7,true)
	g.tube(joint,Vector3(0.38,0.07,0.22),0.034,0.012,color,G.BARK,6,true)
	g.tube(Vector3(0.255,0.066,0.127+bend*0.4),Vector3(0.26,0.112,0.265),0.015,0.005,color,G.BARK,5)
	g.tube(Vector3(-0.29,0.055,bend*0.42),Vector3(-0.19,0.13,-0.073),0.028,0.017,color,G.BARK,6,true)

static func boulder(g: G,rng: RandomNumberGenerator,large: bool) -> void:
	var r := rng.randf_range(0.51,0.62) if large else rng.randf_range(0.27,0.39)
	var h := rng.randf_range(0.49,0.74) if large else rng.randf_range(0.18,0.32)
	var tone := Color("565460").lerp(Color("97806c"),rng.randf())
	if not large: tone=tone.lightened(0.19)
	stone(g,rng,Vector3.ZERO,Vector3(r,h,r*.83),tone)
	if large:
		stone(g,rng,Vector3(-0.38,0,0.22),Vector3(0.27,h*0.39,0.35),tone.darkened(0.19))
		stone(g,rng,Vector3(0.3,-0.045,-0.19),Vector3(0.34,h*0.7,0.29),tone.lightened(0.11))
	else:
		stone(g,rng,Vector3(0.09,0,0.26),Vector3(0.117,0.09,0.091),tone.darkened(0.18))

static func stone(g: G,rng: RandomNumberGenerator,origin: Vector3,span: Vector3,tint: Color,sides:=8) -> void:
	var rings: Array[PackedVector3Array]=[]
	var lean := rng.randf_range(-0.38,0.39)
	var rise := rng.randf_range(-0.22,0.27)
	var radii: Array[float]=[0.76,1.0,0.84,0.48]
	var levels: Array[float]=[-0.65,0.11,0.61,0.91]
	for j in 4:
		var points := PackedVector3Array()
		for i in sides:
			var angle := (i+rng.randf_range(-0.15,0.15))*TAU/sides
			var d := Vector3(cos(angle),0,sin(angle))*radii[j]*rng.randf_range(0.88,1.13)
			d.y=levels[j]+rise*d.x+rng.randf_range(-0.09,0.09)
			d.x+=d.y*lean
			points.append(origin+span*d)
		rings.append(points)
	for j in 3:
		var low := rings[j]
		var high := rings[j+1]
		for i in sides:
			var k := (i+1)%sides
			var out := Vector3(cos((i+0.5)*TAU/sides),0,sin((i+0.5)*TAU/sides))
			var tone := tint.darkened(0.38-j*0.185).lightened(rng.randf()*0.072)
			g.quad(low[i],low[k],high[k],high[i],tone,G.STONE,out)
			if j==2:
				g.tri(high[i],high[k],origin+span*Vector3(lean,1.0,0),tint.lightened(0.11),G.STONE,Vector3.UP)

static func shrub(g: G,rng: RandomNumberGenerator,fruit: bool) -> void:
	var brown := Color("583925")
	var light := Color("95ad37") if not fruit else Color("9eb351")
	var dark := Color("455520") if not fruit else Color("1b482a")
	for i in 11:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var side := d.cross(Vector3.UP)
		var end := d*rng.randf_range(0.16,0.42)+Vector3.UP*rng.randf_range(0.35,0.65)
		var base := d*0.06-Vector3.UP*0.04
		g.tube(base,end,0.016,0.005,brown,G.BARK,4)
		for j in 7:
			var origin := base.lerp(end,0.22+0.127*j)
			var out := (d*0.9+side*(1 if j%2==0 else -1)*1.24).normalized()
			var tip := origin+out*rng.randf_range(0.11,0.231)+Vector3.UP*rng.randf_range(0.07,0.2)
			var lean := out.cross(Vector3.UP)*rng.randf_range(0.041,0.083)
			var center := origin.lerp(tip,0.49)
			var mid := center+Vector3.UP*0.033
			var green := dark.lerp(light,rng.randf_range(0.04,0.53)+0.054*j)
			for s: int in [-1,1]:
				var edge := center+lean*s
				g.blade(origin,mid,edge,green.darkened(0.17),green,0.26)
				g.blade(mid,edge,tip,green,green.lightened(0.11),0.34)
		if fruit and i%2==0:
			var cluster := end+d*0.087+Vector3.UP*0.055
			g.tube(end,cluster,0.009,0.006,brown,G.BARK,4)
			for j in 4:
				var berry := cluster+side*(0.04*cos(j*2.4))+d*(0.04*sin(j*2.4))+Vector3.UP*(j-1.5)*0.029
				var red := Color("b01825").lerp(Color("ff5832"),rng.randf())
				g.ellipsoid(berry,Vector3.ONE*rng.randf_range(0.035,0.049),red,G.PLAIN,6,4)
				g.ellipsoid(berry+Vector3.UP*0.04,Vector3.ONE*0.009,brown,G.PLAIN,4,2)

static func fungi(g: G,rng: RandomNumberGenerator) -> void:
	for i in 3:
		var s := 1.0 if i==0 else rng.randf_range(0.41,0.64)
		var p := [Vector3.ZERO,Vector3(.19,0,.12),Vector3(-.14,0,-.18)][i] as Vector3
		var head := p+Vector3(rng.randf_range(-.05,.05),.24,0)*s
		g.tube(p-Vector3.UP*.072,head,.058*s,.037*s,Color("efd9a6"),G.WOOD,8)
		g.ellipsoid(head,Vector3(.16,.043,.16)*s,Color("f7dbac"),G.PLAIN,12,3)
		var top := head+Vector3.UP*.018*s
		var tone := Color("a43813").lerp(Color("ef912a"),rng.randf())
		for j in 12:
			var a := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/12)
			var b := a.rotated(Vector3.UP,TAU/12)
			var u := top+(a*.122+Vector3.UP*.081)*s
			var v := top+(b*.122+Vector3.UP*.081)*s
			g.quad(top+a*.177*s,u,v,top+b*.177*s,tone,G.PLAIN,a)
			g.tri(u,top+Vector3.UP*.126*s,v,tone.lightened(.13),G.PLAIN,Vector3.UP)
			if j%3==0:
				g.ellipsoid(top+(a*.105+Vector3.UP*.087)*s,Vector3(.021,.012,.022)*s,Color("ffd586"),G.PLAIN,5,3)

static func parcel(g: G) -> void:
	# Only used for dropped items that don't grow in the wild.
	g.ellipsoid(Vector3.UP*0.156,Vector3(.25,.21,.2),Color("c49d6b"),G.CLOTH)
	g.tube(Vector3.UP*.25,Vector3.UP*.41,.068,.112,Color("e7bc81"),G.CLOTH,8,true)
	g.tube(Vector3.UP*.282,Vector3.UP*.334,.093,.091,Color("64482d"),G.WOOD,9)
