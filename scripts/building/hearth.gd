extends RefCounted
const G = preload("res://scripts/world/geometry.gd")
const Specimens = preload("res://scripts/world/specimens.gd")
static var flame_mesh: CylinderMesh
static var glow: ShaderMaterial

static func ring() -> ArrayMesh:
	if G.cache.has("hearth"): return G.cache.hearth
	var g := G.new()
	var random := RandomNumberGenerator.new()
	random.seed=25
	for i in 12:
		var a := TAU*i/12.
		var p := Vector3(.52*sin(a),.049,.52*cos(a))
		var s := random.randf_range(.155,.221)
		var shade := Color("554b47").lerp(Color("887f73"),random.randf())
		Specimens.stone(g,random,p,Vector3(s,s*random.randf_range(.64,1.2),s),shade,7)
	for i in 6:
		var side := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6)
		var start := side*.38+Vector3.UP*.123
		var end := side*.049+Vector3.UP*(.36+.048*cos(i))
		g.tube(start,end,.086,.066,Color("50331f"),G.BARK,8,true,Color("945431"))
		g.tube(start.lerp(end,.38),end,.081,.069,Color("292624"),G.BARK,8)
	for i in 9:
		var p := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*random.randf_range(.18,.34)
		Specimens.stone(g,random,p+Vector3.UP*.074,Vector3(.074,.066,.059),Color("251e1a"),6)
	return g.finish("hearth")

static func tongue(parent: Node3D,pos: Vector3,scale: Vector3) -> void:
	if not flame_mesh:
		flame_mesh=CylinderMesh.new()
		flame_mesh.radial_segments=9
		flame_mesh.rings=7
		flame_mesh.top_radius=.007
		flame_mesh.bottom_radius=.48
		flame_mesh.height=1.
		glow=ShaderMaterial.new()
		glow.shader=preload("res://shaders/flame.gdshader")
	var flame := MeshInstance3D.new()
	flame.mesh=flame_mesh
	flame.material_override=glow
	flame.position=pos
	flame.scale=scale
	flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(flame)

static func ignite(root: Node3D) -> void:
	var light := OmniLight3D.new()
	root.add_child(light)
	light.name="Flame"
	light.position.y=.76
	light.light_color=Color("ff9951")
	light.omni_range=8.6
	light.omni_attenuation=1.57
	light.visible=false
	for i in 9:
		var radius := .218 if i<6 else .084
		var h := .38+.23*absf(sin(1.84*i))+(.32 if i>=6 else 0.)
		var p := Vector3(sin(i*2.4)*radius,-.55+h*.5,cos(i*2.4)*radius)
		tongue(light,p,Vector3(.21,h,.18))
	var sparks := CPUParticles3D.new()
	sparks.amount=31
	sparks.lifetime=1.67
	sparks.direction=Vector3.UP
	sparks.spread=18
	sparks.gravity=Vector3(.37,.27,.04)
	sparks.initial_velocity_min=.56
	sparks.initial_velocity_max=1.14
	sparks.position.y=-.31
	sparks.mesh=BoxMesh.new()
	sparks.mesh.size=Vector3(.012,.026,.012)
	var ember := StandardMaterial3D.new()
	ember.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ember.albedo_color=Color("ffab41")
	ember.emission_enabled=true
	ember.emission=Color("ff6531")
	ember.emission_energy_multiplier=2.
	sparks.material_override=ember
	light.add_child(sparks)
	var smoke := CPUParticles3D.new()
	smoke.amount=16
	smoke.lifetime=3.4
	smoke.direction=Vector3.UP
	smoke.spread=6.
	smoke.gravity=Vector3(.053,.21,0)
	smoke.initial_velocity_min=.77
	smoke.initial_velocity_max=1.04
	smoke.mesh=QuadMesh.new()
	smoke.color_ramp=Gradient.new()
	smoke.color_ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://shaders/smoke.gdshader")
	mat.set_shader_parameter("mineral",G.NOISE)
	smoke.material_override=mat
	light.add_child(smoke)
