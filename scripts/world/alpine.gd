extends RefCounted
# Decorative models use independent seeds to keep all existing harvest IDs stable.
static var cache: Dictionary = {}
static var bark := StandardMaterial3D.new()

static func face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	st.set_color(tint)
	st.set_normal((c-a).cross(b-a).normalized())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

static func mesh(parent: Node3D,kind: String,variant: int) -> void:
	var key := kind+str(variant)
	if not cache.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed=variant+1701
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match kind:
			"pine": pine(st,rng)
			"rock": rock(st,rng)
			"bush": bush(st,rng)
		cache[key]=st.commit()
	var inst := MeshInstance3D.new()
	inst.mesh=cache[key]
	bark.vertex_color_use_as_albedo=true
	bark.roughness=0.94
	inst.material_override=bark
	parent.add_child(inst)

static func pine(st: SurfaceTool,rng: RandomNumberGenerator) -> void:
	var shade := Color("113b37").lerp(Color("3c5831"),rng.randf())
	var width := rng.randf_range(1.2,1.74)
	var h := rng.randf_range(6.8,8.3)
	for i in 8:
		var a := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)
		var b := a.rotated(Vector3.UP,TAU/8)
		var tint := Color("492d20").lightened(rng.randf()*0.09)
		var top := Vector3.UP*h*0.9
		face(st,a*0.24-Vector3.UP*0.6,top+a*0.05,b*0.24-Vector3.UP*0.6,tint)
		face(st,b*0.24-Vector3.UP*0.6,top+a*0.05,top+b*0.05,tint)
	for layer in 9:
		var t := layer/9.0
		var center := Vector3.UP*(1.28+t*(h-1.86))
		var radius := width*(1.0-0.8*t)
		var tint := shade.lerp(Color("64884a"),0.61*t)
		var n := 18 if layer<5 else 12
		var edge: Array[Vector3]=[]
		for j in n:
			var ray := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/n+layer*1.7)
			var tooth := j%2==0
			edge.append(center+ray*radius*rng.randf_range(0.84,1.18)*(1.0 if tooth else 0.69)+Vector3.UP*(rng.randf_range(-0.18,0.04) if tooth else 0.23))
		var peak := center+Vector3.UP*(1.82-0.61*t)
		for j in n:
			var a := edge[j]
			var b := edge[(j+1)%n]
			face(st,a,peak,b,tint.lightened(rng.randf()*0.055))
			face(st,b,center+Vector3.UP*0.33,a,tint.darkened(0.38))

static func rock(st: SurfaceTool,rng: RandomNumberGenerator) -> void:
	var base := Color("514c4b").lerp(Color("887969"),rng.randf())
	var bottom: Array[Vector3]=[]
	var top: Array[Vector3]=[]
	var high := Vector3(rng.randf_range(-0.22,0.22),rng.randf_range(0.34,0.6),0)
	for i in 7:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7)*rng.randf_range(0.42,0.68)
		bottom.append(ray-Vector3.UP*0.42)
		top.append(ray*rng.randf_range(0.55,1.0)+high*0.62+Vector3.UP*rng.randf_range(-0.24,0.11))
	for i in 7:
		var j := (i+1)%7
		face(st,bottom[i],top[i],bottom[j],base)
		face(st,bottom[j],top[i],top[j],base.lightened(0.06))
		face(st,top[i],high,top[j],base.lightened(0.16))

static func bush(st: SurfaceTool,rng: RandomNumberGenerator) -> void:
	for i in 72:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var p := d*rng.randf_range(0.04,0.45)+Vector3.UP*rng.randf_range(0.12,0.58)
		var end := p+d*0.22+Vector3.UP*rng.randf_range(0.06,0.29)
		var side := d.cross(Vector3.UP)*0.12
		var color := Color("254628").lerp(Color("94ab39"),p.y*1.25)
		face(st,p-side,Vector3.ZERO,p+side,color.darkened(0.21))
		face(st,p-side,p+side,end,color)
		face(st,p+side,p-side,end,color.darkened(0.2))

static func tuft() -> ArrayMesh:
	if cache.has("tuft"): return cache.tuft
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var p := d*0.61
		var side := d.cross(Vector3.UP)*0.19
		st.set_normal(Vector3.UP)
		st.set_color(Color("3a521d"))
		st.add_vertex(p-side)
		st.add_vertex(p+side)
		st.set_color(Color("cbbe61") if i%3==0 else Color("97af42"))
		st.add_vertex(p+d*0.84+Vector3.UP*(0.86+0.2*sin(i*7.3)))
	cache.tuft=st.commit()
	return cache.tuft
