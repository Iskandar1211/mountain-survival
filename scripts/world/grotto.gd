extends RefCounted
## A hollow shell. The actual arch and interior form the collision surface.
const G = preload("res://scripts/world/geometry.gd")
const Stone = preload("res://scripts/world/specimens.gd")
const INNER := [
	Vector2(-1.68,-3.25),Vector2(-1.62,.37),Vector2(-1.55,1.56),
	Vector2(-1.04,2.39),Vector2(-.39,2.82),Vector2(.51,2.86),
	Vector2(1.41,2.34),Vector2(1.79,1.47),Vector2(1.89,.35),Vector2(1.94,-3.25)]
const OUTER := [
	Vector2(-5.84,-3.11),Vector2(-5.54,.13),Vector2(-4.59,2.63),
	Vector2(-3.38,4.69),Vector2(-2.25,5.27),Vector2(.95,5.12),
	Vector2(2.67,4.34),Vector2(4.04,3.24),Vector2(4.97,.28),Vector2(5.4,-3.28)]
const SLATE := Color("655f5e")
const GRANITE := Color("8d857d")
var rng := RandomNumberGenerator.new()
var g := G.new()

func build(site: Node3D,variant: int) -> void:
	var key := "arch"+str(variant)
	if not G.cache.has(key):
		rng.seed=350+variant
		var lip := ring(INNER,2.54,1.0,.134)
		var prev := lip
		for j in 4:
			var next := ring(INNER,1.53-1.31*j,1.03-.087*j,.115)
			join_rings(prev,next,SLATE.darkened(.14+j*.133),true)
			prev=next
		cap(prev,Vector3(-.24,1.08,-2.9),Color("302d2c"),Vector3.BACK)
		var brow := ring(INNER,2.96,1.19,.235)
		var shoulder := ring(OUTER,2.43,.817,.29)
		join_rings(lip,brow,SLATE,false,Vector3.BACK)
		join_rings(brow,shoulder,GRANITE,false,Vector3.BACK)
		prev=shoulder
		for j in 5:
			var outer := ring(OUTER,1.74-1.41*j,[.962,1.11,1.,.89,.68][j],.5)
			join_rings(prev,outer,GRANITE,false)
			prev=outer
		cap(prev,Vector3(.8,.73,-5.01),SLATE,Vector3.FORWARD)
		for side: int in [-1,1]:
			for i in 11:
				var x := rng.randf_range(2.65,5.)*side
				var h := rng.randf_range(.32,1.63)
				var at := Vector3(x,-.64,rng.randf_range(-2.9,2.97))
				var span := Vector3(minf(absf(x)-1.81,h*.85),h*1.24+.52,h)
				Stone.stone(g,rng,at,span,SLATE.lerp(GRANITE,rng.randf()),6)
		g.finish(key)
	var model := G.put(site,G.cache[key])
	model.layers=3
	var body := StaticBody3D.new()
	body.collision_layer=5
	var collision := CollisionShape3D.new()
	var shell := model.mesh.create_trimesh_shape()
	shell.backface_collision=true
	collision.shape=shell
	body.add_child(collision)
	site.add_child(body)

func ring(profile: Array,z: float,s: float,jitter: float) -> PackedVector3Array:
	var result := PackedVector3Array()
	for p: Vector2 in profile:
		var delta := Vector3(rng.randf()-.5,rng.randf()-.5,rng.randf()-.5)
		result.append(Vector3(p.x*s,p.y*s,z)+delta*jitter*1.91)
	return result

func join_rings(a: PackedVector3Array,b: PackedVector3Array,tint: Color,inside: bool,front:=Vector3.ZERO) -> void:
	for i in a.size()-1:
		var n := (a[i]+a[i+1])*.5-Vector3.UP
		n.z=0
		if inside: n=-n
		var color := tint.darkened(rng.randf()*.21)
		if front!=Vector3.ZERO: n=front
		g.quad(a[i],a[i+1],b[i+1],b[i],color,G.STONE,n)

func cap(points: PackedVector3Array,center: Vector3,tint: Color,normal: Vector3) -> void:
	for i in points.size():
		g.tri(points[i],center,points[(i+1)%points.size()],tint.darkened(rng.randf()*.12),G.STONE,normal)
