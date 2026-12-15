extends RefCounted
## One contact map per terrain patch. Red darkens the foot of a prop, green
## thins vegetation under a canopy, rock, fire, or building. Padding is sampled
## from the same stamps on both sides, including placements on chunk corners.
const ROCK = preload("res://assets/materials/mineral.res")
const LOAM = preload("res://assets/materials/loam.res")
const CHUNK := 64
const BORDER := 2
const RESOLUTION := 4
const SIZE := (CHUNK + BORDER * 2) * RESOLUTION

class Stamp:
	var center: Vector2
	var radius: Vector2
	var axis: Vector2
	var shade: float
	var exposure: float
	var square: bool

class Patch:
	var origin: Vector2
	var contacts: Image
	var texture: ImageTexture
	var ground := ShaderMaterial.new()
	var stamps: Dictionary = {}
	var dirty := true

	func bind(material: ShaderMaterial) -> void:
		material.set_shader_parameter("contact",texture)
		material.set_shader_parameter("patch_corner",origin)
		material.set_shader_parameter("patch_size",float(SIZE)/RESOLUTION)
		material.set_shader_parameter("mineral",ROCK)

	func imprint(stamp: Stamp) -> void:
		var center := (stamp.center-origin)*RESOLUTION - Vector2.ONE*0.5
		var extent := stamp.radius.length()*RESOLUTION+1
		var span := stamp.radius*RESOLUTION
		for j in range(maxi(0,floori(center.y-extent)),mini(SIZE,ceili(center.y+extent))):
			for i in range(maxi(0,floori(center.x-extent)),mini(SIZE,ceili(center.x+extent))):
				var d := Vector2(i,j)-center
				var x := absf(d.dot(stamp.axis))/span.x
				var z := absf(d.cross(stamp.axis))/span.y
				var r := maxf(x,z) if stamp.square else sqrt(x*x+z*z)
				if r>=1: continue
				var previous := contacts.get_pixel(i,j)
				var strength := (1.0-smoothstep(0.12,1.0,r))*stamp.exposure
				var shade := stamp.shade*pow(1.0-r*r,3.3)
				contacts.set_pixel(i,j,Color(maxf(previous.r,shade),maxf(previous.g,strength),0))

	func refresh() -> void:
		if not dirty: return
		dirty=false
		contacts.fill(Color.BLACK)
		for stamp: Stamp in stamps.values():
			imprint(stamp)
		texture.update(contacts)

var patches: Dictionary[Vector2i,Patch] = {}
var index: Dictionary = {}
var pending: Dictionary = {}

func make_patch(x: int, z: int) -> Patch:
	var patch := Patch.new()
	patch.origin=Vector2(x-BORDER,z-BORDER)
	patch.contacts=Image.create(SIZE,SIZE,false,Image.FORMAT_RG8)
	patch.texture=ImageTexture.create_from_image(patch.contacts)
	patch.ground.shader=preload("res://shaders/terrain.gdshader")
	patch.bind(patch.ground)
	patch.ground.set_shader_parameter("loam",LOAM)
	patches[Vector2i(x/CHUNK,z/CHUNK)]=patch
	return patch

func add(id: int, kind: String, pos: Vector3, angle: float, scale: float) -> void:
	var stamp := Stamp.new()
	stamp.axis=Vector2(cos(angle),-sin(angle))
	stamp.center=Vector2(pos.x,pos.z)
	stamp.shade=0.74
	stamp.exposure=0.93
	match kind:
		"tree":
			stamp.radius=Vector2(2.15,2.15)
			stamp.shade=0.65
		"stick","wood":
			stamp.radius=Vector2(0.94,0.42 if kind=="wood" else 0.27)
			stamp.shade=0.48 if kind=="stick" else 0.76
		"ore","stone": stamp.radius=Vector2(0.87,0.94)
		"mushroom": stamp.radius=Vector2(0.51,0.51)
		"berry","grass": stamp.radius=Vector2(0.91,0.91)
		"fire": stamp.radius=Vector2(1.38,1.38)
		"shelter","floor","refuge":
			stamp.radius=Vector2.ONE*(3.9 if kind=="refuge" else 2.8)
			stamp.square=true
			stamp.exposure=1.55
		"wall","door": stamp.radius=Vector2(2.1,0.48)
		"roof": return
		_: stamp.radius=Vector2(0.45,0.45)
	stamp.radius*=scale
	var radius := Vector2.ONE*(stamp.radius.length()+BORDER)
	var lo := Vector2i(((stamp.center-radius)/CHUNK).floor())
	var hi := Vector2i(((stamp.center+radius)/CHUNK).floor())
	var affected: Array[Vector2i] = []
	for i in range(lo.x,hi.x+1):
		for j in range(lo.y,hi.y+1):
			var key := Vector2i(i,j)
			if not patches.has(key): continue
			var patch := patches[key]
			affected.append(key)
			patch.stamps[id]=stamp
			patch.dirty=true
			pending[key]=true
	index[id]=affected

func remove(id: int) -> void:
	if not index.has(id): return
	for key: Vector2i in index[id]:
		var patch := patches[key]
		patch.stamps.erase(id)
		patch.dirty=true
		pending[key]=true
	index.erase(id)

func refresh() -> void:
	for key: Vector2i in pending: patches[key].refresh()
	pending.clear()
