extends Node3D
## A handful of distant soaring birds and layers of low valley mist, all
## positioned in the world. Flight turns follow the tangent of the thermal.
const G = preload("res://scripts/world/geometry.gd")
var birds := MultiMeshInstance3D.new()
var banks := MultiMeshInstance3D.new()
var clock := 0.
var wind := .0
var orbit := Vector3(-4.,0.,-74.)

func populate(key: int) -> void:
	if DisplayServer.get_name()=="headless":
		set_process(false)
		add_child(banks)
		add_child(birds)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed=key^441122
	clock=rng.randf_range(.0,21.)
	var mut := ShaderMaterial.new()
	mut.shader=preload("res://shaders/moraine.gdshader")
	mut.set_shader_parameter("clouds",G.NOISE)
	banks.material_override=mut
	var quad := QuadMesh.new()
	quad.size=Vector2.ONE
	batch(banks,quad,27)
	for i in banks.multimesh.instance_count:
		var pos := Vector3(rng.randf_range(-33.,46.),rng.randf_range(3.,12.),rng.randf_range(-207.,211.))
		var scale_m := Vector3(rng.randf_range(41.,98.),rng.randf_range(4.,12.),1.)
		banks.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(scale_m),pos))
	var wing := ShaderMaterial.new()
	wing.shader=preload("res://shaders/flight.gdshader")
	birds.material_override=wing
	batch(birds,osprey(),6)
	birds.layers=3
	birds.multimesh.custom_aabb=AABB(Vector3(-60.,8.,-126.),Vector3(124.,62.,116.))
	_process(.0)

func batch(drawable: MultiMeshInstance3D,mesh: Mesh,count: int) -> void:
	drawable.multimesh=MultiMesh.new()
	drawable.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	drawable.multimesh.mesh=mesh
	drawable.multimesh.instance_count=count
	drawable.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drawable.extra_cull_margin=14.
	add_child(drawable)

func _process(dt: float) -> void:
	clock+=dt
	if not birds.visible: return
	for i in birds.multimesh.instance_count:
		var t := clock*(.157+.022*(i%4))+1.76*i
		var radius := 23.+4.*i
		var rise := 19.+i*3.3+1.5*sin(.7*t+i)
		var p := orbit+Vector3(radius*cos(t),rise,.86*radius*sin(t))
		var forward := Vector3(-sin(t),.046*cos(t*.7),.86*cos(t)).normalized()
		var turn := Basis.looking_at(forward,Vector3.UP).rotated(forward,-.291+.114*cos(t))
		birds.multimesh.set_instance_transform(i,Transform3D(turn.scaled(Vector3.ONE*(.684+i*.104)),p))

func osprey() -> ArrayMesh:
	if G.cache.has("glider"): return G.cache.glider
	var g := G.new()
	var brown := Color("3e342c")
	var buff := Color("d1b794")
	g.ellipsoid(Vector3.ZERO,Vector3(.082,.085,.291),brown,G.PLAIN,6,4)
	g.ellipsoid(Vector3(0,.019,-.211),Vector3(.069,.073,.116),buff,G.PLAIN,6,3)
	g.tube(Vector3(0,.019,-.293),Vector3(0,-.035,-.384),.043,.009,Color("cca85f"),G.PLAIN,5)
	g.quad(Vector3(-.044,0,.133),Vector3(.044,0,.133),Vector3(.142,.026,.437),Vector3(-.142,.026,.437),brown,G.PLAIN,Vector3.UP)
	for s: int in [-1,1]:
		for j in 11:
			var a := Vector3(j*.089*s,.121*sin(j*.252),-.141-.129*sin(j*.27))
			var b := Vector3((j+1)*.089*s,.121*sin((j+1)*.252),-.141-.129*sin((j+1)*.27))
			var tip := Vector3((.225+.019*j)*s,.031,.421-.019*j)
			if j>6: tip+=Vector3((j-7)*.021*s,.0,-.037*(j-6))
			var tint := brown.lerp(buff,.51 if j<6 else .08)
			var outer := b+tip*.88
			var inner := a+tip
			g.tri(a,b,outer,tint,G.PLAIN,Vector3.UP,Vector2(absf(a.x),0.),Vector2(absf(b.x),0.),Vector2(absf(outer.x),0.))
			g.tri(a,inner,outer,brown,G.PLAIN,Vector3.UP,Vector2(absf(a.x),0.),Vector2(absf(inner.x),0.),Vector2(absf(outer.x),0.))
	return g.finish("glider")
