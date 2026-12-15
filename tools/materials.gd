extends SceneTree
## Bake original repeatable data textures once. They contain scalar fields,
## not sRGB albedo. Run with Godot 4.5.1 --headless --script tools/materials.gd.
const SIZE := 512
const PATH := "res://assets/materials/"
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	rng.seed = 0x414c5053
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PATH))
	var fields := packed_noise()
	save_map(fields, "mineral")
	save_map(litter(fields), "loam")
	save_map(timber(fields), "timber")
	quit()

func tile(kind: int, frequency: float, octaves: int) -> Image:
	var generator := FastNoiseLite.new()
	generator.seed = rng.randi()
	generator.frequency = frequency
	generator.noise_type = kind
	generator.fractal_octaves = octaves
	generator.fractal_gain = 0.53
	generator.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	generator.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	return generator.get_seamless_image(SIZE, SIZE, false, false, 0.24, true)

func packed_noise() -> Image:
	var broad := tile(FastNoiseLite.TYPE_SIMPLEX_SMOOTH,0.013,6)
	var fine := tile(FastNoiseLite.TYPE_SIMPLEX,0.104,4)
	var seams := tile(FastNoiseLite.TYPE_CELLULAR,0.036,2)
	var smooth_field := tile(FastNoiseLite.TYPE_PERLIN,0.022,2)
	var result := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			result.set_pixel(x,y,Color(broad.get_pixel(x,y).r,fine.get_pixel(x,y).r,
					seams.get_pixel(x,y).r,smooth_field.get_pixel(x,y).r))
	return result

func tile_index(v: int) -> int:
	return v & (SIZE-1)

func litter(fields: Image) -> Image:
	# R is dry grass and pine needles, G is gravel, B gives the relief of both.
	var img := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var n := fields.get_pixel(x,y)
			var dust := 0.13*n.r+0.36*n.g+0.24*rng.randf()+0.115
			img.set_pixel(x,y,Color(dust,dust,0.36+0.25*dust,n.a))
	for i in 9400:
		var origin := Vector2(rng.randf()*SIZE,rng.randf()*SIZE)
		var direction := Vector2.from_angle(rng.randf()*TAU)
		var value := rng.randf_range(0.2,0.91)
		var length := rng.randf_range(2.0,16.0)
		for k in ceili(length):
			var p := origin+direction*k
			var x := tile_index(roundi(p.x))
			var y := tile_index(roundi(p.y))
			var col := img.get_pixel(x,y)
			col.r = lerpf(col.r,value,0.72*sin(PI*(k+0.5)/length))
			col.b += (value-0.5)*0.29
			img.set_pixel(x,y,col)
	for i in 5200:
		var x := rng.randi_range(0,SIZE-1)
		var y := rng.randi_range(0,SIZE-1)
		var e := Vector2.from_angle(rng.randf()*TAU)
		var radius := 1+pow(rng.randf(),3.5)*8.0
		var scale_y := rng.randf_range(1.1,2.3)
		var tone := rng.randf_range(0.24,0.8)
		var bound := ceili(radius*1.28)
		for j in range(-bound,bound+1):
			for k in range(-bound,bound+1):
				var d := Vector2(k,j)
				var q := Vector2(d.dot(e),d.cross(e)*scale_y)/radius
				var u := tile_index(x+k)
				var v := tile_index(y+j)
				var col := img.get_pixel(u,v)
				var r := q.length()+(fields.get_pixel(u,v).g-0.5)*0.29
				if r>1.23: continue
				if r>0.98:
					col.g *= 0.61
					col.b -= 0.06
				else:
					var h := sqrt(maxf(0.0,1.0-r*r))
					col.g = tone+h*0.18-(d.x+d.y)*0.14/radius
					col.b = 0.4+0.52*h
				img.set_pixel(u,v,col)
	return img

func timber(fields: Image) -> Image:
	# Wood runs along X. Separate sawn grain, cracked bark and knot relief.
	var img := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	var knots: Array[Vector2]=[]
	for i in 14: knots.append(Vector2(rng.randf()*SIZE,rng.randf()*SIZE))
	for y in SIZE:
		for x in SIZE:
			var n := fields.get_pixel(x,y)
			var offset := Vector2(x,y)
			var bulge := 0.0
			var knot := 0.0
			for center in knots:
				var d := offset-center
				d -= (d/SIZE).round()*SIZE
				d *= Vector2(0.52,1.0)
				var d2 := d.length_squared()
				bulge += d.y*0.7*exp(-d2*0.00125)
				knot += exp(-d2*0.011)
			var rib := y+9.0*(n.r-0.5)+bulge+1.1*(n.g-0.5)
			var grain := fields.get_pixel(absi(x-SIZE/2)/5,tile_index(floori(rib*2))).g
			# Offset by an integer number of periods so seams stay continuous.
			var fibers := 0.5+0.5*sin(TAU*rib*51.0/SIZE)
			var raw := 0.22+0.28*n.g+0.37*grain+0.07*fibers-0.36*knot
			var warp := fields.get_pixel(absi(x-SIZE/2)/2,tile_index(roundi(y+12*n.r))).b
			var bark := 0.15+0.37*grain+0.36*n.g+0.2*smoothstep(0.05,0.18,warp)
			img.set_pixel(x,y,Color(raw,bark,n.r,0.6*raw+0.35*warp))
	return img

func save_map(img: Image, id: String) -> void:
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://.tools")):
		img.save_png("res://.tools/"+id+".png")
	img.generate_mipmaps()
	var resource := ImageTexture.create_from_image(img)
	var result := ResourceSaver.save(resource,PATH+id+".res",ResourceSaver.FLAG_COMPRESS)
	if result!=OK:
		push_error("Bake failed "+id)
		quit(1)
	print("Baked ",id," ",img.get_size())
