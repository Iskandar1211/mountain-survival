extends Node3D
const F = preload("res://scripts/world/forms.gd")
const Alpine = preload("res://scripts/world/alpine.gd")
const Effects = preload("res://scripts/world/harvest_fx.gd")
const G = preload("res://scripts/world/geometry.gd")
const Specimens = preload("res://scripts/world/specimens.gd")
const Pines = preload("res://scripts/world/conifers.gd")
const Soil = preload("res://scripts/world/soil.gd")
const Groves = preload("res://scripts/world/groves.gd")
const LANDMARKS := [Vector2(-22,-29),Vector2(38,31),Vector2(-43,56),Vector2(51,-76)]
var groves := Groves.new()
var extended := false
var soil := Soil.new()
const Field = preload("res://scripts/world/height_field.gd")
const Cover = preload("res://scripts/world/ground_cover.gd")
var field := Field.new()
var cover := Cover.new()
var water := preload("res://scripts/world/water.gd").new()
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var nodes: Dictionary = {}
var cells: Dictionary = {}

func cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/10),floori(p.z/10))

func nearby(p: Vector3) -> Array:
	var center := cell(p)
	var result: Array=[]
	for x in range(-1,2):
		for z in range(-1,2):
			var key := center+Vector2i(x,z)
			if cells.has(key): result.append_array(cells[key])
	return result

func forget(id: int) -> void:
	var obj: Node3D=nodes[id]
	cells[cell(obj.position)].erase(obj)
	nodes.erase(id)
	soil.remove(id)

var removed: Dictionary = {}
var ground := StandardMaterial3D.new()

func river(z: float) -> float:
	return 15 + 12*sin(z*0.036)

func height(x: float,z: float) -> float:
	var d := minf(absf(x-river(z))-3.5,Vector2(x+4,z+68).length()-26)
	var n := noise.get_noise_2d(x,z)
	var ridge := smoothstep(42,235,absf(x)+absf(z)*0.46)
	return maxf(-1.6,minf(d*0.38,1.8 + n*2 + smoothstep(5,85,d)*(6+9*n)+ridge*(75+95*n+18*absf(sin(x*0.055+z*0.027)))))

func point(x: float,z: float) -> Vector3:
	return Vector3(x,height(x,z),z)

# Match the two actual terrain triangles at any fractional XZ coordinate.
# The continuous generator still decides seed identity, including old saves.
func surface(x: float,z: float) -> float:
	return field.surface(x,z)

func triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	var y := (a.y+b.y+c.y)/3
	var color := Color("506731").lerp(Color("a68743"),clampf(y/21+noise.get_noise_2d(a.x*4,a.z*4)*0.6,0,1))
	if y < 1: color = Color("d4b77e")
	if normal.y < 0.74 or y > 32: color = Color("736962").lerp(Color("475266"),1-normal.y)
	if y > 66+22*(1-normal.y): color = Color("f5faff")
	st.set_color(color.lightened(rng.randf_range(0,0.055)))
	st.set_normal(normal)
	for p: Vector3 in [a,b,c]: st.add_vertex(p)

func chunk(x: int,z: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grass: Array[Transform3D] = []
	for i in range(x,x+64,2):
		for j in range(z,z+64,2):
			var a := field.corner(i,j)
			var b := field.corner(i+2,j)
			var c := field.corner(i+2,j+2)
			var d := field.corner(i,j+2)
			triangle(st,a,b,c)
			triangle(st,a,c,d)
			cover.populate(a,c)
			if a.y > 1 and a.y < 18 and rng.randf()<0.42:
				for k in 5:
					var t := Basis(Vector3.UP,rng.randf()*6).scaled(Vector3(0.16,rng.randf_range(0.2,0.56),0.16))
					var offset := Vector2(rng.randf()-0.5,rng.randf()-0.5)*1.8
					grass.append(Transform3D(t,Vector3(i+offset.x,a.y,j+offset.y)))
	var land := MeshInstance3D.new()
	land.layers=3
	land.mesh = st.commit()
	var patch := soil.make_patch(x,z)
	land.material_override = patch.ground
	add_child(land)
	land.create_trimesh_collision()
	cover.finish_patch(self,patch,grass)

func resource(id: int,kind: String,p: Vector3,s: float) -> void:
	if id<Groves.FIRST and extended: groves.reserve(p)
	if removed.has(id):
		if kind=="tree": Effects.stump(self,p,id*2.4,s)
		return
	var obj := Node3D.new()
	add_child(obj)
	obj.position = p
	obj.set_meta("kind",kind)
	obj.set_meta("id",id)
	nodes[id] = obj
	var bucket := cell(p)
	if not cells.has(bucket): cells[bucket]=[]
	cells[bucket].append(obj)
	obj.scale=Vector3.ONE*s
	obj.rotation.y=id*2.4
	var ground_y := surface(p.x,p.z)
	var pivot := Node3D.new()
	obj.add_child(pivot)
	pivot.position.y=(ground_y-p.y)/s
	if kind=="tree":
		if id>=Groves.FIRST and id<Groves.FIRST+650:
			Groves.poplar(pivot,id%7)
			obj.set_meta("species","Тополь")
		else: Pines.spawn(pivot,id%10)
		F.solid(obj,Vector3.UP*2,Vector3(0.51,5,0.51))
	else:
		var model := G.put(pivot,Specimens.create(kind,id%9),210.0 if kind=="ore" else 46.0)
		if kind=="ore":
			model.layers=3
			F.solid(obj,Vector3.UP*.16,Vector3(.86,.75,.86))
		elif kind in ["stick","wood"]:
			var step := obj.basis.x*0.53
			var lo := surface(p.x-step.x,p.z-step.z)
			var hi := surface(p.x+step.x,p.z+step.z)
			pivot.rotation.z=atan2(hi-lo,step.length()*2)
			pivot.position.y=(maxf((lo+hi)*0.5,ground_y)-p.y)/s
		model.visibility_range_end_margin=3
	soil.add(id,kind,p,obj.rotation.y,s)

func generate(key: int,changes: Dictionary,expand_forest:=true) -> void:
	extended=expand_forest
	rng.seed = key
	noise.seed = key
	noise.frequency = 0.019
	removed = changes
	ground.vertex_color_use_as_albedo = true
	field.bake(self)
	cover.setup(field,key)
	for x in range(-256,256,64):
		for z in range(-256,256,64): chunk(x,z)
	add_child(water)
	water.build(field)
	for i in 3400:
		var p := point(rng.randf_range(-246,246),rng.randf_range(-246,246))
		if p.y < 1 or p.length()<10: continue
		var kind: String = ["stick","wood","stone","berry","grass","mushroom"][i%6]
		var s := rng.randf_range(0.77,1.4)
		if p.y>23 or i%9==0:
			kind="ore"
			s*=3
		elif noise.get_noise_2d(p.z+122,p.x)>-0.14 and i%3!=0: kind="tree"
		resource(i,kind,p,s)
	for i in 90:
		var a := i*2.4
		var r := 2.4+i*0.34
		var p := point(sin(a)*r,-cos(a)*r)
		if p.y>0.6: resource(4000+i,["stick","stone","wood","berry","grass","mushroom","tree"][i%7],p,1)

	if extended: groves.plant(self,key)
	landmarks()
	preload("res://scripts/world/massifs.gd").new().generate(self,key)
	soil.refresh()

func landmarks() -> void:
	for loc: Vector2 in LANDMARKS:
		var center := point(loc.x,loc.y)
		for id: int in nodes.keys():
			var obj: Node3D=nodes[id]
			if id<10000 and obj.position.distance_to(center)<4.6:
				obj.queue_free()
				forget(id)
		var ruin := Node3D.new()
		add_child(ruin)
		ruin.position=center
		ruin.add_to_group("refuge")
		soil.add(ruin.get_instance_id(),"refuge",center,0,1)
		if loc.y>0:
			for i in 3:
				var v := Vector3((i-1)*3.4,0,0 if i!=1 else -3.2)
				F.part(ruin,v,Vector3(4.2,8,6.8),Color("615b55"),"rock")
				F.solid(ruin,v,Vector3(3.45,6.4,5.3))
			F.part(ruin,Vector3(0,3.8,0),Vector3(9,3,7),Color("756960"),"rock")
			F.solid(ruin,Vector3(0,3.3,0),Vector3(7,1.6,5))
		else:
			for i in 3:
				var pos := Vector3((i-1)*2.4,1,-2.4 if i==1 else 0)
				var size := Vector3(4.8,3.5,0.3) if i==1 else Vector3(0.3,3.5,4.8)
				F.solid(ruin,pos,size)
				for j in 11:
					var beam := Vector3(size.x,0.29,size.z)
					F.part(ruin,pos+Vector3.UP*(j-5)*0.31,beam,Color("794728").lightened(0.04*(j%3)))
			for j in 9:
				if j==3: continue
				F.part(ruin,Vector3((j-4)*0.58,2.85,0),Vector3(0.55,0.17,5.4),Color("61432f"))
			F.solid(ruin,Vector3.UP*2.85,Vector3(5,0.17,5))


func set_distance(meters: float) -> void:
	# The horizon acts like a skybox. Cull trees and boulders, never the sky.
	for obj: Node3D in nodes.values():
		var kind: String=obj.get_meta("kind")
		if kind not in ["tree","ore"]: continue
		var pivot := obj.get_child(0)
		var silhouette := pivot.get_child(pivot.get_child_count()-1) as MeshInstance3D
		silhouette.visibility_range_end=meters
