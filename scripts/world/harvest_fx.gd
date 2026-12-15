extends RefCounted
const F = preload("res://scripts/world/forms.gd")
const G = preload("res://scripts/world/geometry.gd")
static var focus_material: ShaderMaterial

static func focus(obj: Node3D,enabled: bool) -> void:
	if not is_instance_valid(obj) or not obj.has_meta("kind"): return
	if not focus_material:
		focus_material=ShaderMaterial.new()
		focus_material.shader=preload("res://shaders/focus.gdshader")
	for mesh in obj.get_child(0).get_children():
		if mesh is MeshInstance3D: mesh.material_overlay=focus_material if enabled else null

static func debris(root: Node3D,p: Vector3,wood: bool,count: int) -> void:
	var sparks := CPUParticles3D.new()
	sparks.emitting=false
	sparks.amount=count
	sparks.explosiveness=.97
	sparks.one_shot=true
	sparks.direction=Vector3.UP
	sparks.spread=75.
	sparks.initial_velocity_min=1.5
	sparks.initial_velocity_max=3.9
	sparks.lifetime=.62
	sparks.gravity=Vector3.DOWN*14.
	sparks.angular_velocity_min=-880.
	sparks.angular_velocity_max=880.
	sparks.scale_amount_min=.33
	sparks.scale_amount_max=1.32
	sparks.mesh=BoxMesh.new()
	sparks.mesh.size=Vector3(.019,.027,.1) if wood else Vector3(.056,.053,.041)
	sparks.material_override=F.paint(Color("d39b54") if wood else Color("948b80"))
	sparks.position=p
	root.add_child(sparks)
	sparks.finished.connect(sparks.queue_free)
	sparks.emitting=true

static func stump(root: Node3D,p: Vector3,r: float,scale: float) -> void:
	if not G.cache.has("stump"):
		var g := G.new()
		g.tube(Vector3.DOWN*.46,Vector3.UP*.271,.31,.226,Color("513525"),G.BARK,11,true)
		G.cache.stump=g.finish()
	var obj := G.put(root,G.cache.stump,86.)
	obj.position=p
	obj.rotation.y=r
	obj.scale=Vector3.ONE*scale

static func harvest(obj: Node3D,player: Node3D,kind: String) -> void:
	for part in obj.get_children():
		if part is StaticBody3D: part.collision_layer=0
	focus(obj,false)
	var tween := obj.create_tween()
	if kind=="tree":
		var away := obj.position-player.position
		away.y=0
		var axis := Vector3.UP.cross(away).normalized()
		if axis==Vector3.ZERO: axis=Vector3.RIGHT
		var orientation := obj.quaternion
		tween.tween_property(obj,"quaternion",Quaternion(axis,PI*.494)*orientation,1.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(obj,"position:y",obj.position.y-2.8,.76).set_trans(Tween.TRANS_SINE)
	else:
		var t := .3 if kind=="ore" else .205
		var eye := player.get_node_or_null("Camera3D")
		var goal := player.position+Vector3.UP*1.1 if not eye else (eye as Camera3D).global_position
		if kind!="ore": tween.parallel().tween_property(obj,"position",obj.position.lerp(goal,.69),t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(obj,"scale",Vector3.ONE*.021,t)
	tween.tween_callback(obj.queue_free)
