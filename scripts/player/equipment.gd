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
var flame_root := Node3D.new()

func _ready() -> void:
	model=G.put(self,Gear.geometry("axe"))
	var surface := G.paint().duplicate() as ShaderMaterial
	surface.set_shader_parameter("first_person",true)
	model.material_override=surface
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.visible=false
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
		if model.visible: model.mesh=Gear.geometry(id)
		flame_root.visible=id=="torch"
	move=move.lerp(Vector2.ZERO,1.-exp(-7.*dt))
	sway=sway.lerp(move,1.-exp(-13.*dt))
	swing=maxf(0,swing-dt*2.67)
	equip=maxf(0,equip-dt*4.1)
	use_food=maxf(0,use_food-dt*1.46)
	var arc := sin(swing*PI)
	var lift := sin(use_food*PI)
	var smooth := smoothstep(0,1,equip)
	var roll := sway.x*.095
	var base := Vector3(.274,-.229,-.465)
	if id in ["water","mushroom","berry"]: base+=Vector3(-.041,.026,.0)
	position=(base+Vector3(-arc*.217-sway.x*.032,-smooth*.374+bob*.31-arc*.03+sway.y*.021,-arc*.093)
		+Vector3(-.143,.189,.186)*lift)*scale.x
	rotation=Vector3(-.18-arc*1.19-smooth*.72+sway.y*.089+lift*.76,-.4+roll,.09+roll+arc*.44+lift*.44)
