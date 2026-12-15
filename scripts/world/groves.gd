extends RefCounted
## Additional woodland in new worlds. Reserve every candidate even after it
## has been felled, so neighbors keep the same positions after a reload.
const FIRST := 5000
const LIMIT := 9700
const G = preload("res://scripts/world/geometry.gd")
var sites: Dictionary = {}
var rng := RandomNumberGenerator.new()
var habitat := FastNoiseLite.new()

func reserve(p: Vector3) -> void:
	var cell := Vector2i(floori(p.x/4.),floori(p.z/4.))
	if not sites.has(cell): sites[cell]=[]
	sites[cell].append(Vector2(p.x,p.z))

func free_site(p: Vector3,radius: float) -> bool:
	var cell := Vector2i(floori(p.x/4.),floori(p.z/4.))
	var point := Vector2(p.x,p.z)
	for i in range(-1,2):
		for j in range(-1,2):
			var id := cell+Vector2i(i,j)
			if not sites.has(id): continue
			for other: Vector2 in sites[id]:
				if other.distance_squared_to(point)<radius*radius: return false
	return true

func plant(world: Node3D,world_seed: int) -> void:
	rng.seed=world_seed^0x53656564
	habitat.seed=rng.randi()
	habitat.frequency=.032
	habitat.fractal_octaves=3
	for id in range(FIRST,LIMIT):
		var riparian := id<FIRST+650
		var z := rng.randf_range(-238.,238.)
		var x := rng.randf_range(-108.,108.)
		var size := rng.randf_range(.54,1.33)
		if riparian:
			x=world.river(z)+signf(x)*rng.randf_range(6.2,14.)
			size*=.91
		var point := Vector2(x,z)
		if point.length()<13.8: continue
		var moisture := habitat.get_noise_2d(x,z)
		if riparian and moisture<.23: continue
		if not riparian and moisture<.17: continue
		var y: float=world.surface(x,z)
		if y<.89 or y>34. or absf(y-world.surface(x+1.,z))>.84: continue
		var p := Vector3(x,y,z)
		if not free_site(p,1.8+size*.46): continue
		var clear := true
		for loc: Vector2 in world.LANDMARKS:
			if point.distance_to(loc)<6.1: clear=false
		if not clear: continue
		reserve(p)
		world.resource(id,"tree",p,size)
	sites.clear()

static func poplar(root: Node3D,variant: int) -> void:
	var near := G.put(root,model(variant,true),39.)
	var far := G.put(root,model(variant,false),225.)
	near.layers=3
	far.layers=3
	far.visibility_range_begin=39.
	far.visibility_range_begin_margin=2.5
	near.visibility_range_end_margin=2.5

static func model(variant: int,detailed: bool) -> ArrayMesh:
	var key := "aspen_%d_%s"%[variant,detailed]
	if G.cache.has(key): return G.cache[key]
	var g := G.new()
	var random := RandomNumberGenerator.new()
	random.seed=835+variant*101
	var h := random.randf_range(5.5,9.3)
	var bark := Color("9a8874")
	var palette := [Color("daa236"),Color("c58b2c"),Color("aeba3b"),Color("d2af33"),Color("e18e23")]
	var gold: Color=palette[variant%palette.size()]
	var lean := Vector3(random.randf_range(-.42,.4),h,random.randf_range(-.14,.31))
	g.tube(Vector3.DOWN*.34,lean*.92,.188,.028,bark,G.BARK,8)
	for i in 19:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var side := d.cross(Vector3.UP)
		var t := float(i)/19
		var r := random.randf_range(.58,1.24)*(1.-.69*t)
		var base := lean*(.22+.56*t)
		var end := lean*(.43+.49*t)+d*r
		var crown := end+Vector3.UP*.44
		var tint := gold.darkened(.27-.25*t).lightened(random.randf_range(.0,.081))
		var extent := Vector3(.42+.29*r,.82+.31*r,.41+.24*r)
		if detailed:
			g.tube(base,end,.063*(1.-t*.56),.022,bark.darkened(.22),G.BARK,5)
		g.ellipsoid(crown,extent,tint,G.PLAIN,6 if detailed else 4,4 if detailed else 2)
		if detailed:
			for j in 18:
				var theta := j*2.4
				var dir := d*cos(theta)+side*sin(theta)
				var edge := dir.cross(Vector3.UP)
				var b := crown+dir*extent.x*.67+Vector3.UP*(sin(j*1.41)*.69)
				var tone := tint.lightened(.06+.08*sin(j*2.6))
				g.blade(b-edge*.21,b+edge*.21,b+dir*.51+Vector3.UP*.36,tint,tone,.81)
				g.blade(b-edge*.14,b+edge*.14+Vector3.UP*.23,b+dir*.64-Vector3.UP*.12,tint,tone,1.)
	return g.finish(key)
