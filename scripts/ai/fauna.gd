extends CharacterBody3D
const Rig = preload("res://scripts/ai/gait.gd")
enum State { IDLE, WANDER, FLEE, CHASE, ATTACK, SEARCH }
var state := State.IDLE
var species := 0
var wait := 0.0
var heading := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var model := Rig.new()
var seek := Vector3.ZERO
var steering := Vector3.ZERO
var scan := 0.
var turn_bias := 1.0
var cooldown := 0.0

func setup(kind: int,seed_value: int) -> void:
	species=kind
	rng.seed=seed_value
	var shape := BoxShape3D.new()
	shape.size=[Vector3(.21,.32,.39),Vector3(.49,1.46,1.24),Vector3(.38,.85,.97),Vector3(.86,1.36,1.51)][kind]
	var hit := CollisionShape3D.new()
	hit.shape=shape
	hit.position.y=shape.size.y*.5
	add_child(hit)
	add_child(model)
	model.setup(kind)
	turn_bias=1. if seed_value%2==0 else -1.
	floor_max_angle=.87
	floor_snap_length=.47

func clear_direction(g: Node,wish: Vector3) -> Vector3:
	for offset: float in [0.,.63,-.63,1.22,-1.22,2.2,-2.2,PI]:
		var v := wish.rotated(Vector3.UP,offset*turn_bias)
		var future := position+v*(1.42 if species!=3 else 1.86)
		if absf(future.x)>248. or absf(future.z)>248.: continue
		var h: float=g.world.surface(future.x,future.z)
		if h<.25 or absf(h-position.y)>1.15: continue
		var from := position+Vector3.UP*(.19 if species==0 else .62)
		var to := Vector3(future.x,h+.43,future.z)
		var ray := PhysicsRayQueryParameters3D.create(from,to,1,[get_rid()])
		var obstacle := get_world_3d().direct_space_state.intersect_ray(ray)
		if obstacle.is_empty() or obstacle.get("collider")==g.player: return v
	return Vector3.ZERO

func snapshot() -> Array:
	return [position,rotation.y,state,wait,heading,cooldown,rng.state,seek,steering]

func resume(data: Array) -> void:
	position=data[0]
	rotation.y=data[1]
	state=data[2]
	wait=data[3]
	heading=data[4]
	cooldown=data[5]
	rng.state=data[6]
	seek=data[7]
	steering=data[8]

func fire_escape(g: Node,dist: float) -> Vector3:
	var closest: float=g.vitals.B.fire_deterrent
	var danger := Vector3.ZERO
	# A bear gives a lit camp a wide berth. The smaller torch only deters wolves.
	if species==2 and g.bag.held()=="torch" and dist<g.vitals.B.torch_deterrent:
		closest=dist
		danger=position-g.player.position
	for d: Array in g.camp.records.values():
		if d[0]!="fire" or not d[3]: continue
		var v: Vector3=position-d[1]
		if v.length()>=closest: continue
		danger=v
		closest=v.length()
	danger.y=0.
	return danger.normalized()

func tick(g: Node,dt: float) -> void:
	var delta: Vector3=g.player.position-position
	var dist := delta.length()
	if dist>105: return
	delta.y=0
	cooldown-=dt
	wait-=dt
	var threat := dist<(13 if species!=3 else 9)
	if threat:
		var ray := PhysicsRayQueryParameters3D.create(position+Vector3.UP*0.6,g.player.position+Vector3.UP,1,[get_rid()])
		var info := get_world_3d().direct_space_state.intersect_ray(ray)
		threat=info.get("collider")==g.player
	var avoid := fire_escape(g,dist) if species>=2 else Vector3.ZERO
	if avoid!=Vector3.ZERO:
		if state!=State.FLEE: scan=0.
		state=State.FLEE
		heading=avoid
		wait=1.4
		threat=false
	elif state==State.FLEE and species>=2 and wait>.0:
		threat=false
	elif threat:
		seek=g.player.position
		heading=delta.normalized()
		if species<2:
			state=State.FLEE
			heading=-heading
		else:
			state=State.ATTACK if dist<1.75 else State.CHASE
			if state==State.ATTACK and cooldown<=0:
				g.vitals.hp-=g.vitals.B.wolf_damage if species==2 else g.vitals.B.bear_damage
				g.sound.play("bear" if species==3 else "snarl",position)
				cooldown=g.vitals.B.attack_interval
		wait=1.2
	elif state==State.CHASE or state==State.ATTACK:
		state=State.SEARCH
		var offset := seek-position
		offset.y=0.
		heading=offset.normalized()
		wait=minf(2.1,offset.length()/1.65)
	elif wait<0:
		state=State.WANDER if rng.randf()>0.33 else State.IDLE
		wait=rng.randf_range(1,5)
		heading=Vector3.FORWARD.rotated(Vector3.UP,rng.randf_range(0,TAU))
		if rng.randf()<0.1: g.sound.play(["hare","stag","wolf","bear"][species],position)
	var speed := 0.
	match state:
		State.WANDER: speed=.72 if species==0 else 1.03
		State.SEARCH: speed=1.65
		State.FLEE: speed=4.4 if species==0 else 6.35
		State.CHASE: speed=4.86 if species==2 else 4.
	scan-=dt
	if scan<=0 or is_on_wall() or steering==Vector3.ZERO:
		if is_on_wall(): turn_bias*=-1.
		steering=clear_direction(g,heading) if speed>0 else Vector3.ZERO
		scan=.16
	var desired := steering*speed
	velocity.x=move_toward(velocity.x,desired.x,dt*16.)
	velocity.z=move_toward(velocity.z,desired.z,dt*16.)
	velocity.y-=20.*dt
	var look := heading if state==State.ATTACK else steering
	if look!=Vector3.ZERO:
		rotation.y=lerp_angle(rotation.y,atan2(-look.x,-look.z),1.-exp(-dt*10.))
	move_and_slide()
	if dist<64.:
		var speed_now := Vector2(velocity.x,velocity.z).length()
		model.pose(g.world.field,dt,speed_now,threat,state==State.ATTACK)
