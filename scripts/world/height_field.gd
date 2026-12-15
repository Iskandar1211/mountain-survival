extends RefCounted
## Grid shared by collision, plant roots, water depth and object alignment.
const N := 257
const HALF := 256
const LANDMARKS := [Vector2(-22,-29),Vector2(38,31),Vector2(-43,56),Vector2(51,-76)]
var noise := FastNoiseLite.new()
var basin := preload("res://scripts/world/basin.gd").new()
var original := PackedFloat32Array()
var values := PackedFloat32Array()
var texture: ImageTexture

static func legacy_river(z: float) -> float:
	return 15 + 12*sin(z*0.036)

func height(x: float,z: float) -> float:
	var d := minf(absf(x-legacy_river(z))-3.5,Vector2(x+4,z+68).length()-26)
	var n := noise.get_noise_2d(x,z)
	var ridge := smoothstep(42,235,absf(x)+absf(z)*0.46)
	return maxf(-1.6,minf(d*0.38,1.8 + n*2 + smoothstep(5,85,d)*(6+9*n)+ridge*(75+95*n+18*absf(sin(x*0.055+z*0.027)))))

func bake(key: int,extended: bool) -> void:
	noise.seed=key
	noise.frequency=.019
	if extended: basin.configure(key)
	values.resize(N*N)
	for z in N:
		for x in N:
			values[x+z*N]=height(x*2-HALF,z*2-HALF)
	# Keep old distribution decisions separate from the small graded terraces.
	original=values.duplicate()
	if extended:
		for iz in N:
			for ix in range(101,157):
				var idx := iz*N+ix
				var x := ix*2-HALF
				var z := iz*2-HALF
				values[idx]=basin.carve(x,z,original[idx],noise.get_noise_2d(x,z))
		for loc: Vector2 in LANDMARKS:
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
