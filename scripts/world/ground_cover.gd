extends RefCounted
const G = preload("res://scripts/world/geometry.gd")
const Specimens = preload("res://scripts/world/specimens.gd")
const Field = preload("res://scripts/world/height_field.gd")
const Soil = preload("res://scripts/world/soil.gd")
const GRASS = preload("res://shaders/vegetation.gdshader")
const BANK := Color("98a543")
const LOW := Color("566d2b")
const HAY := Color("d7bf64")
var field: Field
var rng := RandomNumberGenerator.new()
var bins: Dictionary = {}
var bloom: Array[Transform3D] = []
var hillside: Array[Transform3D] = []
var heather: Array[Transform3D] = []
var gravel: Array[Transform3D] = []
var reeds: Array[Transform3D] = []
var mats: Array[ShaderMaterial]=[]
var cover_nodes: Array[MultiMeshInstance3D]=[]

func setup(grid: Field, seed_value: int) -> void:
	field=grid
	rng.seed=seed_value ^ 0x318b402c
	if not G.cache.has("sward"):
		# Pure visual seeds never advance the harvest RNG or vary between loads.
		var old := rng.state
		rng.seed=7301
		plants("sward")
		plants("tuft")
		plants("blooms")
		plants("rush")
		plants("spires")
		var g := G.new()
		Specimens.stone(g,rng,Vector3.ZERO,Vector3(1,.64,.85),Color("978a7f"),6)
		G.cache["gravel"]=g.finish()
		rng.state=old

func populate(a: Vector3,c: Vector3) -> void:
	var y := (a.y+c.y)*.5
	if y>16.5 and y<80. and absf(a.y-c.y)<2.1:
		var v := (a+c)*.5
		var belt := .5+.21*sin(v.x*.49+v.z*.22)+.32*cos(v.x*.127-v.z*.26)
		if rng.randf()<belt*.14:
			for j in rng.randi_range(2,7):
				var q := v+Vector3(rng.randf_range(-1.2,1.2),0,rng.randf_range(-1.2,1.2))
				q.y=field.surface(q.x,q.z)-.033
				var radius := rng.randf_range(.082,.48)
				var b := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(radius,radius*.89,radius))
				hillside.append(Transform3D(b,q))
	if y<-.74 or y>30.0 or absf(a.y-c.y)>1.6: return
	var center := (a+c)*.5
	if y>.8 and y<25:
		var key := Vector2i(floori(center.x/16),floori(center.z/16))
		if not bins.has(key): bins[key]=[]
		var rot := Basis(Vector3.UP,rng.randf()*TAU)
		bins[key].append(Transform3D(rot,center))
		var patchiness := .11+.071*sin(center.x*.32)+.095*cos(center.z*.59+center.x*.31)
		if y>1.22 and rng.randf()<patchiness*.66:
			heather.append(Transform3D(rot.scaled(Vector3.ONE*rng.randf_range(.58,1.06)),center))
		if y<16 and rng.randf()<.098:
			bloom.append(Transform3D(rot.scaled(Vector3.ONE*rng.randf_range(.62,1.25)),center))
	if y<1.38:
		var chance := .5+.27*sin(center.z*.6)+.24*sin(center.x*1.51)
		if rng.randf()<chance:
			for i in rng.randi_range(3,10):
				var p := center+Vector3(rng.randf()-.5,0,rng.randf()-.5)*2.7
				p.y=field.surface(p.x,p.z)-.025
				var s := rng.randf_range(.044,.21)
				if i==0 and rng.randf()<.37: s*=2.6
				var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(s,s*rng.randf_range(.67,1.52),s))
				gravel.append(Transform3D(basis,p))
		if absf(y-.28)<.39 and rng.randf()<.54 and chance>.28:
			reeds.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),center))

func finish_patch(root: Node3D, patch: Soil.Patch, tufts: Array[Transform3D]) -> void:
	if not bins.is_empty():
		var ground := vegetation(patch,Vector2(20,31))
		mats.append(ground)
		for data: Array in bins.values():
			var batch := spawn(root,data,"sward",ground,44.0)
			cover_nodes.append(batch)
	if not tufts.is_empty():
		spawn(root,tufts,"tuft",vegetation(patch,Vector2(50,82)),120.0)
	if not hillside.is_empty():
		spawn(root,hillside,"gravel",G.paint(),103.)
	if not heather.is_empty():
		spawn(root,heather,"spires",vegetation(patch,Vector2(24,48)),78.)
	if not bloom.is_empty():
		spawn(root,bloom,"blooms",vegetation(patch,Vector2(32,53)),85.0)
	if not reeds.is_empty():
		spawn(root,reeds,"rush",vegetation(patch,Vector2(58,97)),135.0)
	if not gravel.is_empty():
		spawn(root,gravel,"gravel",G.paint(),117.0)
	bins.clear()
	hillside.clear()
	heather.clear()
	bloom.clear()
	gravel.clear()
	reeds.clear()

func set_quality(level: int) -> void:
	for node in cover_nodes:
		node.visible=level>0
		node.visibility_range_end=44 if level==2 else 33
	for mat in mats:
		mat.set_shader_parameter("fade",Vector2(20,31) if level==2 else Vector2(11,19))

func vegetation(patch: Soil.Patch,fade: Vector2) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=GRASS
	patch.bind(mat)
	mat.set_shader_parameter("heights",field.texture)
	mat.set_shader_parameter("fade",fade)
	return mat

func spawn(root: Node3D, transforms: Array, id: String, mat: Material, end: float) -> MultiMeshInstance3D:
	var batch := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=G.cache[id]
	mm.instance_count=transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i,transforms[i])
	batch.multimesh=mm
	batch.extra_cull_margin=1.3
	batch.material_override=mat
	batch.visibility_range_end=end
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(batch)
	return batch

func plant_vertex(st: SurfaceTool, p: Vector3, root: Vector3, tint: Color,flex: float,bud: bool) -> void:
	st.set_normal(Vector3.UP)
	st.set_color(tint)
	st.set_uv(Vector2(1.0 if bud else 0.0,flex))
	st.set_uv2(Vector2(root.x,root.z))
	st.add_vertex(p)

func spray(st: SurfaceTool, root: Vector3, height: float, width: float, color: Color, angle: float, spike:=false) -> Vector3:
	var forward := Vector3.RIGHT.rotated(Vector3.UP,angle)
	var side := forward.cross(Vector3.UP)*width
	var tip := root+Vector3.UP*height+forward*height*rng.randf_range(.08,.79)
	var foot := LOW.darkened(rng.randf_range(.23,.58))
	var mid := root.lerp(tip,.54)-forward*height*.09
	var end := color.lerp(HAY,rng.randf()*.25)
	if spike:
		tip = root+Vector3.UP*height+forward*.07
		mid = root.lerp(tip,.55)
	var flex := clampf(height*1.53,0,1)
	if spike:
		plant_vertex(st,mid-side*.85,root,color,flex*.44,false)
		plant_vertex(st,tip+side*.47,root,color,flex,false)
		plant_vertex(st,tip-side*.47,root,color,flex,false)
	plant_vertex(st,root-side,root,foot,0,false)
	plant_vertex(st,root+side,root,foot,0,false)
	plant_vertex(st,mid+side*.61,root,color,flex*.44,false)
	plant_vertex(st,root-side,root,foot,0,false)
	plant_vertex(st,mid+side*.61,root,color,flex*.44,false)
	plant_vertex(st,mid-side*.61,root,color,flex*.44,false)
	plant_vertex(st,mid-side*.61,root,color,flex*.44,false)
	plant_vertex(st,mid+side*.61,root,color,flex*.44,false)
	plant_vertex(st,tip,root,end,flex,false)
	return tip

func plants(key: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match key:
		"sward":
			for i in 51:
				var center := Vector3(rng.randf_range(-1.17,1.17),0,rng.randf_range(-1.17,1.17))
				var h := rng.randf_range(.124,.297)
				var shade := BANK.lerp(LOW,rng.randf()*.69)
				for j in 4:
					var dir := Vector3.RIGHT.rotated(Vector3.UP,j*2.4+i)
					spray(st,center+dir*rng.randf()*.108,h*rng.randf_range(.56,1.16),rng.randf_range(.009,.026),shade,i+j*2.4)
		"tuft":
			for i in 12:
				var dir := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
				spray(st,dir*.44,rng.randf_range(.38,1.1),.092,BANK.lerp(HAY,i/12.0),i*2.4)
		"rush":
			for i in 36:
				var root := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*rng.randf_range(.0,.71)
				var h := rng.randf_range(.38,1.26)
				spray(st,root,h,.024,BANK.lerp(LOW,rng.randf()),i*2.4)
				if i%5==0:
					var tip := spray(st,root,h+.16,.014,HAY,i*2.4,true)
					var d := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.023
					var sway := clampf((h+.16)*1.53,0.,1.)
					plant_vertex(st,tip-d,root,Color("a4712d"),sway,true)
					plant_vertex(st,tip+d,root,Color("b57939"),sway,true)
					plant_vertex(st,tip+Vector3.UP*.25,root,Color("e6c878"),sway,true)
		"spires":
			for i in 10:
				var stem := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*rng.randf()*.49
				var h := rng.randf_range(.39,.74)
				var head := spray(st,stem,h,.008,LOW,i*2.4,true)
				for j in 5:
					var axis := Vector3.RIGHT.rotated(Vector3.UP,i*.3+j*2.41)
					var base := stem.lerp(head,.09+j*.114)
					var edge := axis.cross(Vector3.UP)*.048
					var tip := base+axis*(.262-j*.024)+Vector3.UP*.083
					plant_vertex(st,base-edge,stem,LOW,.064,false)
					plant_vertex(st,base+edge,stem,LOW,.064,false)
					plant_vertex(st,tip,stem,Color("99b55c"),.36,false)
				var tint := Color("be9fe4") if i%2 else Color("867acc")
				for j in 12:
					var side := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
					var cross_edge := side.cross(Vector3.UP)*(.033-j*.0014)
					var pos := head-Vector3.UP*(.22-j*.02)
					var end := pos+side*(.048-.0022*j)+Vector3.UP*.069
					var a := h*1.53
					plant_vertex(st,pos-cross_edge,stem,tint.darkened(.36),a,true)
					plant_vertex(st,pos+cross_edge,stem,tint,a,true)
					plant_vertex(st,end,stem,tint.lightened(.26),a,true)
		"blooms":
			for i in 11:
				var root := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*rng.randf()*.68
				var h := rng.randf_range(.29,.52)
				var head := spray(st,root,h,.009,LOW,i*2.4,true)
				var petal := Color("f4a333") if i%3==0 else Color("fff3cc")
				for j in 5:
					var dir := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5)
					var d := dir.cross(Vector3.UP)*.025
					var end := head+dir*.046+Vector3.UP*.026
					plant_vertex(st,head,root,Color("ffc944"),h*1.53,true)
					plant_vertex(st,end-d,root,petal,h*1.53,true)
					plant_vertex(st,end+d,root,petal,h*1.53,true)
	st.index()
	G.cache[key]=st.commit()
