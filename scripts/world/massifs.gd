extends RefCounted
## Two continuous mountain belts. A radial section follows the same buttress
## from its foothills to the crest. Elevation, flank aspect and wind determine
## exposed rock, avalanche chutes and broad ice fields in massif.gdshader.
const NOISE = preload("res://assets/materials/mineral.res")
var relief := FastNoiseLite.new()

func generate(root: Node3D,seed_value: int) -> void:
	relief.seed=seed_value+53
	relief.frequency=1
	relief.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	relief.fractal_octaves=3
	relief.fractal_gain=.38
	belt(root,0,610,24)
	belt(root,1,810,31)

func belt(root: Node3D,layer: int,columns: int,rows: int) -> void:
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://shaders/massif.gdshader")
	mat.set_shader_parameter("mineral",NOISE)
	mat.set_shader_parameter("range_index",float(layer))
	# Each arc owns a tight AABB. Distant peaks cast no dynamic shadows.
	const ARCS := 10
	for arc in ARCS:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var last := PackedVector3Array()
		for i in range(arc*columns/ARCS,(arc+1)*columns/ARCS+1):
			var angle := (i%columns)*TAU/columns
			var line := cross_section(angle,layer,rows)
			if not last.is_empty():
				for j in rows:
					face(st,last[j],last[j+1],line[j])
					face(st,line[j],last[j+1],line[j+1])
			last=line
		st.index()
		var mesh := MeshInstance3D.new()
		mesh.layers=3
		mesh.mesh=st.commit()
		mesh.material_override=mat
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mesh)

func face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	# Godot uses clockwise faces. Normals point into the playable basin.
	var n := (c-a).cross(b-a).normalized()
	var flip := n.dot(a*Vector3(1,0,1))>0.0
	st.set_normal(-n if flip else n)
	st.add_vertex(a)
	st.add_vertex(c if flip else b)
	st.add_vertex(b if flip else c)

func cross_section(angle: float,layer: int,rows: int) -> PackedVector3Array:
	var d := Vector2(sin(angle),-cos(angle))
	var base := 255.6/maxf(absf(d.x),absf(d.y))
	var seed_shift := Vector2(1.216,5.99)*layer
	var broad := relief.get_noise_2dv(d*1.65+seed_shift)
	var teeth := relief.get_noise_2dv(d*5.3+seed_shift*.83)
	var irregular := relief.get_noise_2dv(d*11.2-seed_shift)
	var peak := 66.0+broad*29.0+teeth*14.0+irregular*5.+absf(d.x)*32.0
	var width := 183.0+broad*21.0
	var offset := 0.0
	if layer==1:
		offset=123.
		width=327.
		peak=146.+broad*48.+teeth*29.+irregular*11.
		peak+=129.*mount(angle,.224,.302)+94.*mount(angle,2.9,.47)
		peak+=27.*mount(angle,.104,.082)+55.*mount(angle,.409,.142)
		peak+=81.*mount(angle,-1.15,.43)+104.*mount(angle,1.68,.54)
		peak+=63.*mount(angle,-2.276,.51)+47.*mount(angle,.77,.31)
	else:
		peak+=52.*mount(angle,-.313,.37)+31.*mount(angle,.728,.49)+38.*mount(angle,3.34,.53)
		peak+=43.*mount(angle,-1.39,.45)+51.*mount(angle,1.33,.69)
	var points := PackedVector3Array()
	# The summit is inside the grid. Spurs split into several smaller folds
	# down slope. Each ridge has its own depth and its own steeper back face.
	var crest := 24./31. if layer==1 else 19./24.
	var lift := .81 if layer==0 else 1.22
	for j in range(rows+1):
		var t := float(j)/rows
		var shift := (t-.8)*.088*sin(angle*5.+float(layer))*sin(t*PI)
		var ray := d.rotated(shift)
		var r := base+offset+t*(width+19.*broad+8.*teeth+4.*irregular)
		var point := ray*r
		var coarse := relief.get_noise_2dv(point*.018+seed_shift*11.2)
		var glacier := relief.get_noise_2dv(point*.036+Vector2(coarse*.51,.94))
		var shelf := relief.get_noise_2dv(point*.083+Vector2(1.6,glacier*.79))
		var line := minf(1.,t/crest)
		var slope := pow(line,1.28) - maxf(0.,t-crest)*1.84
		var ribs := (coarse*10.+(.37-absf(glacier))*6.8+shelf*3.49)*lift
		var nicks := (absf(shelf)-.24)*3.58
		var y := -13.0+(peak+13.)*slope
		y+=(ribs+nicks)*smoothstep(.0,.31,t)*(.46+.58*sin(PI*t))
		points.append(Vector3(point.x,y,point.y))
	return points

func mount(angle: float,center: float,radius: float) -> float:
	return pow(maxf(0,1-absf(wrapf(angle-center,-PI,PI))/radius),1.08)
