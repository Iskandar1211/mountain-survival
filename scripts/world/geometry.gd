extends RefCounted
## Shared, indexed, flat-faceted model builder. All vertices carry authored
## sRGB tint, surface type and flex in UV, and grain coordinates in UV2.
enum { PLAIN, BARK, WOOD, END, STONE, NEEDLE, LEAF, CLOTH, METAL, FUR, PLASTER, THATCH }
const NOISE = preload("res://assets/materials/mineral.res")
const TIMBER = preload("res://assets/materials/timber.res")
static var shared_material: ShaderMaterial
static var cache: Dictionary[String,ArrayMesh] = {}
var st := SurfaceTool.new()

func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

static func paint() -> ShaderMaterial:
	if not shared_material:
		shared_material=ShaderMaterial.new()
		shared_material.shader=preload("res://shaders/nature.gdshader")
		shared_material.set_shader_parameter("mineral",NOISE)
		shared_material.set_shader_parameter("timber",TIMBER)
	return shared_material

func finish(key := "") -> ArrayMesh:
	st.index()
	var result := st.commit()
	if key!="": cache[key]=result
	return result

static func put(root: Node3D, shape: Mesh, distance:=0.0) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh=shape
	obj.material_override=paint()
	obj.visibility_range_end=distance
	root.add_child(obj)
	return obj

func vert(p: Vector3, color: Color, kind: int, uv: Vector2, bend: float) -> void:
	st.set_color(color)
	st.set_uv(Vector2(kind,bend))
	st.set_uv2(uv)
	st.add_vertex(p)

func tri(a: Vector3,b: Vector3,c: Vector3,tint: Color,kind:=PLAIN,axis:=Vector3.ZERO,uv_a:=Vector2.ZERO,uv_b:=Vector2.ZERO,uv_c:=Vector2.ZERO) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal==Vector3.ZERO: return
	var flip := normal.dot(axis)<0
	st.set_normal(-normal if flip else normal)
	vert(a,tint,kind,uv_a,0.0)
	if flip:
		vert(c,tint,kind,uv_c,0.0)
		vert(b,tint,kind,uv_b,0.0)
	else:
		vert(b,tint,kind,uv_b,0.0)
		vert(c,tint,kind,uv_c,0.0)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color,kind:=PLAIN,axis:=Vector3.ZERO,uv_size:=Vector2.ONE,offset:=Vector2.ZERO) -> void:
	var s := Vector2(uv_size.x,0)
	var t := Vector2(0,uv_size.y)
	tri(a,b,c,tint,kind,axis,offset,offset+s,offset+uv_size)
	tri(a,c,d,tint,kind,axis,offset,offset+uv_size,offset+t)

func blade(a: Vector3,b: Vector3,c: Vector3,base: Color,tip: Color,bend: float,kind:=LEAF) -> void:
	var n := (c-a).cross(b-a).normalized()
	if n.y<0.0: n=-n
	st.set_normal((n+Vector3.UP*0.55).normalized())
	vert(a,base,kind,Vector2(0,0),bend*0.35)
	vert(b,base,kind,Vector2(1,0),bend*0.35)
	vert(c,tip,kind,Vector2(0.5,1),bend)

func tube(a: Vector3,b: Vector3,ra: float,rb: float,color: Color,kind:=PLAIN,sides:=7,cap:=false,end_color:=Color("cf935b")) -> void:
	var axis := b-a
	var length := axis.length()
	if length<0.00001: return
	axis/=length
	var x := axis.cross(Vector3.FORWARD if absf(axis.z)<0.92 else Vector3.RIGHT).normalized()
	var z := axis.cross(x)
	var circ := PI*(ra+rb)
	for i in sides:
		var t := i*TAU/sides
		var u := (i+1)*TAU/sides
		var v := x*cos(t)+z*sin(t)
		var w := x*cos(u)+z*sin(u)
		var p := a+v*ra
		var q := b+v*rb
		var r := b+w*rb
		var s := a+w*ra
		quad(p,q,r,s,color,kind,v+w,Vector2(length,circ/sides),Vector2(a.y*1.27,circ*i/sides))
		if cap:
			var cut := END if kind in [WOOD,BARK] else kind
			var tint := end_color if cut==END else color
			var a_uv := Vector2(cos(t),sin(t))
			var b_uv := Vector2(cos(u),sin(u))
			tri(a,p,s,tint,cut,-axis,Vector2.ZERO,a_uv,b_uv)
			tri(b,r,q,tint,cut,axis,Vector2.ZERO,b_uv,a_uv)

func ellipsoid(center: Vector3,radii: Vector3,tint: Color,kind:=PLAIN,sides:=8,latitudes:=5,rotation:=Basis.IDENTITY) -> void:
	var prev: Array[Vector3]=[]
	for j in range(latitudes+1):
		var a := PI*j/latitudes-PI*0.5
		var ring: Array[Vector3]=[]
		for i in sides:
			var t := i*TAU/sides
			var unit := Vector3(cos(a)*cos(t),sin(a),cos(a)*sin(t))
			ring.append(center+rotation*(unit*radii))
		if j>0:
			for i in sides:
				var k := (i+1)%sides
				var axis := (ring[i]+ring[k]+prev[i]+prev[k])*0.25-center
				var shade := tint.darkened(0.24*(1.0-j/float(latitudes)))
				quad(prev[i],prev[k],ring[k],ring[i],shade,kind,axis)
		prev=ring

func box(center: Vector3,size: Vector3,color: Color,kind:=PLAIN,rot:=Basis.IDENTITY) -> void:
	var change := Basis(rot.x*size.x,rot.y*size.y,rot.z*size.z)
	for i in 3:
		var u := change[(i+1)%3]
		var v := change[(i+2)%3]
		if u.length_squared()<v.length_squared():
			var saved := v
			v=u
			u=saved
		var uv := Vector2(u.length(),v.length())
		var offset := Vector2(center.dot(Vector3(1.1,0.56,0.5)),center.y+center.z)
		for direction: int in [-1,1]:
			var normal := change[i]*direction
			var o := center+(normal-u-v)*0.5
			quad(o,o+u,o+u+v,o+v,color,kind,normal,uv,offset)
