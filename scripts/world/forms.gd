extends RefCounted

static var meshes: Dictionary = {}
static var paints: Dictionary = {}

static func paint(color: Color) -> StandardMaterial3D:
	if not paints.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.95
		if color.a < 1:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paints[color] = m
	return paints[color]

static func part(parent: Node3D, pos: Vector3, size: Vector3, color: Color, shape := "box") -> MeshInstance3D:
	if not meshes.has(shape):
		var mesh: PrimitiveMesh
		match shape:
			"cone","log":
				var c := CylinderMesh.new()
				c.radial_segments = 7
				c.rings = 0
				c.top_radius = 0 if shape == "cone" else 0.45
				c.height = 1
				mesh = c
			"rock":
				var s := SphereMesh.new()
				s.radial_segments = 7
				s.rings = 3
				mesh = s
			_: mesh = BoxMesh.new()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in mesh.get_faces():
			st.add_vertex(v)
		st.set_smooth_group(-1)
		st.generate_normals()
		meshes[shape] = st.commit()
	var obj := MeshInstance3D.new()
	obj.mesh = meshes[shape]
	obj.material_override = paint(color)
	obj.position = pos
	obj.scale = size
	parent.add_child(obj)
	return obj

static func solid(parent: Node3D, pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer=5
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	parent.add_child(body)
	body.position = pos
	return body
