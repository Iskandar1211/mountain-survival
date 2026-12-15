extends SceneTree
## Render inventory miniatures from original world meshes in a transparent studio.
## Bake once on a GPU. Runtime only loads the small, filtered atlas.
const Catalog = preload("res://scripts/inventory/catalog.gd")
const G = preload("res://scripts/world/geometry.gd")
const Props = preload("res://scripts/world/specimens.gd")
const Gear = preload("res://scripts/player/field_gear.gd")
const Parts = preload("res://scripts/building/joinery.gd")
const Hearth = preload("res://scripts/building/hearth.gd")
var studio := SubViewport.new()
var eye := Camera3D.new()

func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("The icon studio requires a GPU")
		quit(1)
		return
	root.size=Vector2i(420,300)
	root.title="Pamir · Атлас предметов"
	studio.size=Vector2i.ONE*Catalog.TILE*2
	studio.own_world_3d=true
	studio.transparent_bg=true
	studio.msaa_3d=Viewport.MSAA_4X
	studio.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	studio.add_child(eye)
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.position=Vector3(0,0,15)
	eye.current=true
	eye.environment=Environment.new()
	eye.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	eye.environment.ambient_light_color=Color("e7e4e2")
	eye.environment.ambient_light_energy=.61
	eye.environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	eye.environment.tonemap_exposure=1.15
	await process_frame
	RenderingServer.global_shader_parameter_set("pamir_weather",Vector4(0,0,0,1))
	lamp(Vector3(-2,2.6,2),Color("ffebd4"),1.62)
	lamp(Vector3(1.2,1.6,-1.4),Color("ffd495"),1.68)
	lamp(Vector3(1.6,.18,1.1),Color("b6d4ff"),.61)
	var atlas := Image.create(6*Catalog.TILE,3*Catalog.TILE,false,Image.FORMAT_RGBA8)
	for i in Catalog.IDS.size():
		var id: String=Catalog.IDS[i]
		var item := Node3D.new()
		studio.add_child(item)
		model(item,id)
		fit(item)
		for j in 3: await process_frame
		await RenderingServer.frame_post_draw
		var pic := studio.get_texture().get_image()
		pic.convert(Image.FORMAT_RGBA8)
		if pic.get_used_rect().size.length()<64:
			push_error("Missing icon "+id)
			quit(1)
			return
		pic.resize(Catalog.TILE,Catalog.TILE,Image.INTERPOLATE_LANCZOS)
		pic.fix_alpha_edges()
		atlas.blit_rect(pic,Rect2i(Vector2i.ZERO,pic.get_size()),Catalog.origin(i))
		item.queue_free()
		if id=="torch" or id=="fire": await process_frame
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://.tools")):
		atlas.save_png("res://.tools/items.png")
	atlas.generate_mipmaps()
	var error := ResourceSaver.save(ImageTexture.create_from_image(atlas),"res://assets/icons/items.res",ResourceSaver.FLAG_COMPRESS)
	print("Icons ",Catalog.IDS.size(),"  ",atlas.get_size(),"  ",error_string(error))
	quit(0 if error==OK else 1)

func lamp(from: Vector3,tint: Color,power: float) -> void:
	var light := DirectionalLight3D.new()
	studio.add_child(light)
	light.light_color=tint
	light.light_energy=power
	light.position=from
	light.look_at(Vector3.ZERO)

func fit(item: Node3D) -> void:
	var lo := Vector3.ONE*INF
	var hi := -lo
	for model_part: MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
		var transform := model_part.global_transform
		for v: Vector3 in model_part.mesh.get_faces():
			var p := transform*v
			lo=lo.min(p)
			hi=hi.max(p)
	item.position=-(lo+hi)*.5
	var span := hi-lo
	eye.size=maxf(span.x,span.y)*1.126

func model(item: Node3D,id: String) -> void:
	if id in ["wood","stick","stone","mushroom"]:
		G.put(item,Props.create(id,2))
		item.rotation=Vector3(.43,-.54,.57 if id in ["wood","stick"] else -.06)
		if id=="stick":
			var twig := G.put(item,Props.create(id,4))
			twig.rotation.z=-.24
			twig.position.y=-.16
	elif id in ["axe","hammer","pick","berry","water","torch"]:
		G.put(item,Gear.geometry(id,false))
		item.rotation=Vector3(.27,-.41,-.68 if id in ["axe","pick","hammer","torch"] else -.25)
		if id=="torch":
			for i in 3: Hearth.tongue(item,Vector3(.022*(i-1),.339,0),Vector3(.064,.179-.042*abs(i-1),.08))
	elif id in ["grass","rope"]:
		var g := G.new()
		if id=="grass": sheaf(g)
		else: coil(g)
		G.put(item,g.finish())
		item.rotation=Vector3(.21,-.4,-.55)
	else:
		Parts.model(item,id,true)
		item.rotation=Vector3(.36,-.623,0)
		if id=="floor": item.rotation.x=.68
		if id=="roof":
			item.rotation.x=.07
			item.rotation.z=.51
		if id=="fire":
			for i in 7:
				var c := Vector3(sin(i*2.4)*.208,.518,cos(i*2.4)*.22)
				Hearth.tongue(item,c,Vector3(.26,.64+.23*cos(i*3.4),.25))

func sheaf(g: G) -> void:
	for i in 30:
		var r := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var end := r*(.172+.082*cos(i*1.8))+Vector3.UP*(.39+.143*sin(i*3.7))
		var d := r.cross(Vector3.UP)*.041
		var neck := r*.058
		g.blade(neck-d,neck+d,end,Color("586e25"),Color("c4d452"),0)
		g.tube(neck,r*.143-Vector3.UP*.23,.013,.017,Color("90a934"),G.WOOD,5)
	for i in 4:
		var y := -.051+i*.018
		g.tube(Vector3.UP*y,Vector3.UP*(y+.018),.096,.096,Color("bc8838").lightened(.136*(i%2)),G.CLOTH,10)

func coil(g: G) -> void:
	for i in 4:
		for j in 26:
			var a := TAU*j/26
			var b := TAU*(j+1)/26
			var z := .058*i
			var start := Vector3(.236*cos(a),.29*sin(a),z)
			var end := Vector3(.236*cos(b),.29*sin(b),z)
			g.tube(start,end,.038,.038,Color("c49157").lightened(.093*((i+j)%3)),G.CLOTH,8)
	for s: int in [-1,1]:
		for i in 4:
			var start := Vector3(.236*s,(i-2)*.026,.086)
			g.tube(start,start+Vector3.UP*.027,.153,.153,Color("8b592c").lightened(.13*(i%2)),G.CLOTH,12)
