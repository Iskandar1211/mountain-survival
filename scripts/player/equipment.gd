extends Node3D
const Gear = preload("res://scripts/player/field_gear.gd")
const G = preload("res://scripts/world/geometry.gd")
const Hearth = preload("res://scripts/building/hearth.gd")
var current := ""
var swing := 0.0
var equip := 0.0
var use_food := 0.0
var sway := Vector2.ZERO
var move := Vector2.ZERO
var model: MeshInstance3D
var sleeve: MeshInstance3D
var flame_root := Node3D.new()

func _ready() -> void:
	model=G.put(self,Gear.geometry("axe"))
	var surface := G.paint().duplicate() as ShaderMaterial
	surface.set_shader_parameter("first_person",true)
	model.material_override=surface
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.visible=false
	sleeve=G.put(self,Gear.sleeve())
	sleeve.material_override=surface
	sleeve.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sleeve.position=Vector3(.074,-.026,.032)
	sleeve.visible=false
	add_child(flame_root)
	flame_root.visible=false
	for i in 4:
		var h := .113+.023*i
		Hearth.tongue(flame_root,Vector3(.019*sin(i*2),.26+h*.5,.018*cos(i*2)),Vector3(.051,h,.046))
	# Shorten the near-camera rig uniformly. It keeps the same angular size
	# and cannot pass through a wall when the capsule touches it.
	scale=Vector3.ONE*.41

func look_delta(v: Vector2) -> void:
	move=(move+v).limit_length(1.)

func update_item(id: String,dt: float,bob: float) -> void:
	if current!=id and use_food<=0:
		current=id
		equip=1.
		swing=0.
		model.visible=id in Gear.HELD
		sleeve.visible=model.visible
		if model.visible: model.mesh=Gear.geometry(id)
		flame_root.visible=id=="torch"
	move=move.lerp(Vector2.ZERO,1.-exp(-7.*dt))
	sway=sway.lerp(move,1.-exp(-13.*dt))
	swing=maxf(0,swing-dt*2.67)
	equip=maxf(0,equip-dt*4.1)
	use_food=maxf(0,use_food-dt*1.46)
	var t := 1.-swing
	var windup := smoothstep(0.,.127,t)*(1.-smoothstep(.127,.32,t))
	var arc := smoothstep(.089,.354,t)*(1.-smoothstep(.46,1.,t))
	var follow := sin(PI*clampf((t-.35)/.65,0.,1.))
	var lift := sin(use_food*PI)
	var smooth := smoothstep(0,1,equip)
	var roll := sway.x*.095
	var base := Vector3(.274,-.229,-.465)
	if id in ["water","mushroom","berry"]: base+=Vector3(-.041,.026,.0)
	var reach := .166
	if id=="pick": reach=.128
	if id=="hammer": reach=.208
	var strike := Vector3(-reach,.126,-.149)*arc+Vector3(.071,.074,.056)*windup
	strike+=Vector3(.022,-.088,-.023)*follow
	var drift := Vector3(-sway.x*.032,-smooth*.374+bob*.31+sway.y*.021,0.)
	var pose := base+drift+strike+Vector3(-.143,.189,.186)*lift
	position=pose*scale.x
	rotation=Vector3(-.18-arc*.946+windup*.45-follow*.22-smooth*.72+sway.y*.089+lift*.76,
		-.4+roll+arc*.093,.09+roll+windup*.17-arc*.035+lift*.44)
	# The cuff follows the hand. Aim the upper end toward an off-screen elbow
	# in eye coordinates so the forearm never rotates through the sky.
	var elbow := Vector3(.507,-.525,-.231)+Vector3(.052,-.038,.08)*follow
	var arm := Basis.from_euler(rotation).inverse()*(elbow-pose)-sleeve.position
	sleeve.basis=Basis.looking_at(-arm.normalized(),Vector3.UP)
