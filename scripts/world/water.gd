extends MeshInstance3D
## A single sheet over cells that intersect the water level. A second, mirrored
## camera can only see the landscape layer. The water never samples itself.
const Field = preload("res://scripts/world/height_field.gd")
const REFLECTED := 2
var material := ShaderMaterial.new()
var viewport: SubViewport
var mirror: Camera3D
var quality := 2
var wakes: Array[Vector4]=[]
var prev_size := Vector2i.ZERO

func build(field: Field) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	# Include both the original river and the wandering tributaries.
	for z in range(-256,256,2):
		for x in range(-50,54,2):
			var a := field.corner(x,z)
			var b := field.corner(x+2,z)
			var c := field.corner(x+2,z+2)
			var d := field.corner(x,z+2)
			if minf(minf(a.y,b.y),minf(c.y,d.y))>0.07: continue
			var stream: float=(get_parent().river(z+1.0)-get_parent().river(z-1.0))*.5
			for v: Vector3 in [a,b,c,a,c,d]:
				st.set_uv(Vector2(-v.y,stream))
				st.add_vertex(Vector3(v.x,0,v.z))
	st.index()
	mesh=st.commit()
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shader=preload("res://shaders/water.gdshader")
	material.set_shader_parameter("mineral",preload("res://assets/materials/mineral.res"))
	material.set_shader_parameter("loam",preload("res://assets/materials/loam.res"))
	material_override=material
	if DisplayServer.get_name()=="headless":
		set_process(false)
		return
	viewport=SubViewport.new()
	viewport.name="LakeReflection"
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.disable_3d=false
	viewport.gui_disable_input=true
	viewport.handle_input_locally=false
	viewport.positional_shadow_atlas_size=0
	viewport.audio_listener_enable_3d=false
	add_child(viewport)
	mirror=Camera3D.new()
	mirror.cull_mask=REFLECTED
	viewport.add_child(mirror)
	mirror.current=true
	material.set_shader_parameter("mirror_image",viewport.get_texture())

func _process(_dt: float) -> void:
	if not viewport: return
	var eye := get_viewport().get_camera_3d()
	if not eye: return
	var p := eye.global_position
	var use_mirror := quality>0 and p.y>0.07 and absf(p.x)<105
	if not use_mirror:
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		material.set_shader_parameter("reflectance",0.0)
		return
	var size := get_viewport().get_visible_rect().size
	var w := 576 if quality==2 else 352
	var resized := Vector2i(w,roundi(w*size.y/size.x))
	if prev_size!=resized:
		prev_size=resized
		viewport.size=resized
	var flip := Basis.from_scale(Vector3(1,-1,1))
	mirror.global_transform=Transform3D(flip*eye.global_basis*flip,flip*p)
	mirror.fov=eye.fov
	mirror.near=eye.near
	mirror.far=eye.far
	material.set_shader_parameter("reflectance",1.0-smoothstep(62,102,absf(p.x)))
	viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE

func splash(at: Vector3) -> void:
	wakes.push_front(Vector4(at.x,at.z,0.,1.))
	if wakes.size()>3: wakes.resize(3)

func advance(dt: float) -> void:
	for i in range(wakes.size()-1,-1,-1):
		var v := wakes[i]
		v.z+=dt
		if v.z>=1.92:
			material.set_shader_parameter("wake"+str(i),Vector4.ZERO)
			wakes.remove_at(i)
		else:
			wakes[i]=v
			material.set_shader_parameter("wake"+str(i),v)
