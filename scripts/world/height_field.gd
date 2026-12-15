extends RefCounted
## Grid shared by collision, plant roots, water depth and object alignment.
const N := 257
const HALF := 256
var original := PackedFloat32Array()
var values := PackedFloat32Array()
var texture: ImageTexture

func bake(world: Node3D) -> void:
	values.resize(N*N)
	for z in N:
		for x in N:
			values[x+z*N]=world.height(x*2-HALF,z*2-HALF)
	# Keep old distribution decisions separate from the small graded terraces.
	original=values.duplicate()
	if world.extended:
		for iz in N:
			for ix in range(101,157):
				var idx := iz*N+ix
				var x := ix*2-HALF
				var z := iz*2-HALF
				values[idx]=world.basin.carve(x,z,original[idx],world.noise.get_noise_2d(x,z))
		for loc: Vector2 in world.LANDMARKS:
			var floor_y := surface(loc.x,loc.y)
			for ix in range(roundi(loc.x*.5)-3,roundi(loc.x*.5)+4):
				for iz in range(roundi(loc.y*.5)-3,roundi(loc.y*.5)+4):
					var distance := loc.distance_to(Vector2(ix*2,iz*2))
					if distance>=5.5: continue
					var row := ix+128+(iz+128)*N
					values[row]=lerpf(floor_y,original[row],smoothstep(2.75,5.5,distance))
	var img := Image.create_from_data(N,N,false,Image.FORMAT_RF,values.to_byte_array())
	texture=ImageTexture.create_from_image(img)

func corner(x: int,z: int) -> Vector3:
	return Vector3(x,values[((x+HALF)>>1)+((z+HALF)>>1)*N],z)

func surface(x: float,z: float) -> float:
	var gx := clampf((x+HALF)*.5,0,N-1)
	var gz := clampf((z+HALF)*.5,0,N-1)
	var ix := mini(floori(gx),N-2)
	var iz := mini(floori(gz),N-2)
	var idx := ix+iz*N
	var u := gx-ix
	var v := gz-iz
	var a := values[idx]
	var c := values[idx+N+1]
	if u>=v: return a*(1.-u)+values[idx+1]*(u-v)+c*v
	return a*(1.-v)+values[idx+N]*(v-u)+c*u
