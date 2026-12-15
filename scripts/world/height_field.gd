extends RefCounted
## Grid shared by collision, plant roots, water depth and object alignment.
const N := 257
const HALF := 256
var values := PackedFloat32Array()
var texture: ImageTexture

func bake(world: Node3D) -> void:
	values.resize(N*N)
	for z in N:
		for x in N:
			values[x+z*N]=world.height(x*2-HALF,z*2-HALF)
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
