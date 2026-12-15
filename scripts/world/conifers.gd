extends RefCounted
const G = preload("res://scripts/world/geometry.gd")

static func spawn(root: Node3D,variant: int) -> void:
	var near := G.put(root,tree(variant,true),43.0)
	var far := G.put(root,tree(variant,false),248.0)
	near.visibility_range_end_margin=3.0
	far.visibility_range_begin=43.0
	far.visibility_range_begin_margin=3.0
	far.visibility_range_end_margin=9.0
	# Both silhouettes use the exact same whorls and lean.
	near.layers=3
	far.layers=3

static func tree(variant: int,detailed: bool) -> ArrayMesh:
	var key := "spruce_%d_%s"%[variant,detailed]
	if G.cache.has(key): return G.cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed=8272+variant*314
	var g := G.new()
	var h := rng.randf_range(6.4,9.6)
	# Give the trunk a visible cutting area below the lowest drooping bough.
	var base := rng.randf_range(2.38,3.19)
	var radius := rng.randf_range(1.45,2.02)
	var lean := Vector3(rng.randf_range(-.4,.4),0,rng.randf_range(-.3,.3))
	var tint := Color("224537").lerp(Color("456230"),rng.randf())
	var tip := tint.lerp(Color("a9b947"),rng.randf_range(.34,.75))
	var bark := Color("51301d").lerp(Color("8c6142"),rng.randf())
	var height := Vector3.UP*h+lean
	g.tube(Vector3.DOWN*.53,height,.238,.018,bark,G.BARK,10 if detailed else 6)
	if detailed:
		for i in 7:
			var dir := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7)
			var knee := dir*.243+Vector3.UP*(.064+.04*sin(i))
			var start := dir*.126+Vector3.UP*(.39+.097*cos(i))
			var end := dir*(.59+.15*cos(i*2.71))-Vector3.UP*.097
			g.tube(start,knee,.086,.096,bark.darkened(.13),G.BARK,6)
			g.tube(knee,end,.094,.027,bark.darkened(.19),G.BARK,6)
		for i in 7:
			var origin := height*(.63+(base-.7)*i/7.0)/h
			var out := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
			var end := origin+out*(.31+.11*sin(i*4.0))+Vector3.UP*.13
			g.tube(origin,end,.045,.018,bark,G.BARK,5,true)
	var levels := rng.randi_range(10,14)
	for j in levels:
		var t := float(j)/levels
		var center := height*lerpf(base/h,.97,t)
		var span := radius*pow(1.-t,.71)
		var shade := tint.lerp(tip,.48*t)
		var branches := 8-j/4
		for i in branches:
			var angle := (i+rng.randf_range(-.16,.16))*TAU/branches+j*2.4
			var dir := Vector3.RIGHT.rotated(Vector3.UP,angle)
			var limb := dir*span*rng.randf_range(.68,1.24)
			var drop := lerpf(-.24,.28,t)+rng.randf_range(-.09,.11)
			var pos := center+Vector3.UP*rng.randf_range(-.13,.14)
			var side := dir.cross(Vector3.UP)
			var width := span*rng.randf_range(.2,.32)
			var bright := shade.lerp(tip,rng.randf_range(.16,.51))
			frond(g,pos,limb,side,width,drop,shade,bright,detailed)
	# A narrow upward terminal shoot, visible against the sky.
	for i in 6:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6)*.19
		g.blade(height*.925+d*.73,height*.933-d*.66,height+Vector3.UP*.038,tint,tip,.88,G.NEEDLE)
	return g.finish(key)

static func frond(g: G,p: Vector3,limb: Vector3,side: Vector3,width: float,drop: float,shade: Color,bright: Color,detailed: bool) -> void:
	var h := limb.length()
	var up := Vector3.UP
	var end := p+limb+up*drop*h
	var spine := p.lerp(end,.48)+up*.077
	var left := spine+side*width-up*width*.42
	var right := spine-side*width-up*width*.42
	var shadow := shade.darkened(.29)
	g.blade(p+side*.025,left,end,shade,bright,.59,G.NEEDLE)
	g.blade(right,p-side*.025,end,shade,bright,.59,G.NEEDLE)
	g.blade(left,right,p+up*.49,shadow,shade,.22,G.NEEDLE)
	if not detailed: return
	var count := 4 if h>1.0 else 3
	for k in count:
		var t := .12+.74*float(k)/count
		var root := p.lerp(end,t)+up*.07
		var length := (1.06-t*.64)*width
		var col := shade.lerp(bright,t*.88)
		for s: int in [-1,1]:
			var outward := side*length*s
			var tip := root+limb*.206+outward*1.28-up*length*.55
			var edge := root+outward*.78-limb*.077-up*length*.23
			g.blade(root,edge,tip,col,bright,t,G.NEEDLE)
			g.blade(root+limb*.19,root,tip,col.darkened(.14),bright,t,G.NEEDLE)
			g.blade(root,root+limb*.117,tip+up*.13+limb*.04,shade,col,t,G.NEEDLE)
	g.blade(spine,spine+side*width*.39,end+up*.13,shade,bright,.76,G.NEEDLE)
