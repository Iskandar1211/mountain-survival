extends CharacterBody3D
signal impact(damage: float)
signal step
signal turned(change: Vector2)
const B = preload("res://resources/balance.tres")
var eye := Camera3D.new()
var capsule := CapsuleShape3D.new()
var hit := CollisionShape3D.new()
var sensitivity := .002
var bob := true
var phase := 0.
var running := false
var can_run := true
var recaptured := 0
var active := false:
	set(value):
		if value and not active: recaptured=Engine.get_process_frames()
		active=value
var motion := 0.
var landing := 0.
var view_offset := 0.
var jump_buffer := 0.
var grace := 0.
var resting := 0.
var crouching := false
var rest_fov := 68.

func _ready() -> void:
	collision_layer=5
	capsule.radius=.32
	capsule.height=1.8
	hit.shape=capsule
	hit.position.y=.9
	add_child(hit)
	add_child(eye)
	eye.position.y=1.61
	eye.fov=rest_fov
	eye.near=.026
	eye.far=1260.
	floor_max_angle=.91
	floor_snap_length=.45

func _input(e: InputEvent) -> void:
	if not active: return
	if e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode==KEY_SPACE or e.keycode==KEY_SPACE):
		jump_buffer=.13
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var relative: Vector2=e.screen_relative if e.screen_relative!=Vector2.ZERO else e.relative
		# Ignore a large cursor warp during the transition from a menu to
		# captured input. Normal movement is accepted from the first frame.
		if Engine.get_process_frames()<=recaptured+2 and relative.length()>190.: return
		var change := relative*sensitivity
		rotate_y(-change.x)
		eye.rotation.x=clampf(eye.rotation.x-change.y,-1.52,1.52)
		turned.emit(change*3.3)

func _physics_process(dt: float) -> void:
	if not active: return
	crouching=Input.is_key_pressed(KEY_CTRL) and position.y>-.65
	var h := 1.18 if crouching else 1.8
	if h>capsule.height and test_move(global_transform,Vector3.UP*.62):
		crouching=true
		h=capsule.height
	if not is_equal_approx(capsule.height,h):
		capsule.height=h
		hit.position.y=h*.5
	var dir := basis*Vector3(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),0,int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).normalized()
	running=can_run and position.y>-.29 and Input.is_key_pressed(KEY_SHIFT) and not crouching and dir!=Vector3.ZERO
	var speed := 2.1 if crouching else (7.6 if running else 4.4)
	if position.y<.0: speed*=B.deep_speed if position.y<B.deep_water else B.wade_speed
	var on_ground := is_on_floor()
	var accel := 31. if on_ground else 13.
	velocity.x=move_toward(velocity.x,dir.x*speed,dt*accel)
	velocity.z=move_toward(velocity.z,dir.z*speed,dt*accel)
	velocity.y-=21*dt
	grace=.105 if on_ground else maxf(0,grace-dt)
	if jump_buffer>0. and grace>0. and not crouching:
		velocity.y=7.
		jump_buffer=0.
		grace=0.
	jump_buffer=maxf(0.,jump_buffer-dt)
	if on_ground and velocity.y<0.:
		step_on_floor(Vector3(velocity.x,0.,velocity.z)*dt)
	var fall := -velocity.y
	move_and_slide()
	position.x=clampf(position.x,-253,253)
	position.z=clampf(position.z,-253,253)
	if is_on_floor():
		if fall>B.fall_threshold: impact.emit((fall-B.fall_threshold)*B.fall_damage)
		if not on_ground and fall>4.:
			landing=minf(.19,fall*.011)
			step.emit()
		var prev := floori(phase/PI)
		phase+=Vector2(velocity.x,velocity.z).length()*dt*(1.44 if running else 1.74)
		if floori(phase/PI)>prev: step.emit()
	camera_motion(h,dt)

func camera_motion(h: float,dt: float) -> void:
	var rate := 1.-exp(-dt*12.)
	var speed := Vector2(velocity.x,velocity.z).length()
	motion=lerpf(motion,minf(speed/4.4,1.25) if is_on_floor() else 0.,rate)
	landing=move_toward(landing,0.,dt*.72)
	resting+=dt
	view_offset=(sin(phase*2.)*.024*motion+sin(resting*1.6)*.003-landing) if bob else 0.
	eye.position.y=lerpf(eye.position.y,h-.19+view_offset,rate)
	# The deepest ford is 1.6 m. Keep the head above the moving waterline.
	if position.y<-.65: eye.position.y=maxf(eye.position.y,-position.y+.259+.022*sin(resting*2.42))
	eye.position.x=sin(phase)*.019*motion if bob else 0.
	eye.rotation.z=sin(phase)*.0053*motion if bob else 0.
	eye.fov=lerpf(eye.fov,rest_fov+(3.5 if bob and running else 0.),1.-exp(-dt*5.))

# Sample just in front of the capsule. Walls and boulders cannot trigger a climb.
# Require free head space both vertically and along the next horizontal move.
func step_on_floor(travel: Vector3) -> void:
	if travel.length_squared()<.000001: return
	var probe := global_position+travel+travel.normalized()*(capsule.radius+.004)
	var state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(probe+Vector3.UP*.41,probe,4,[get_rid()])
	var surface := state.intersect_ray(query)
	if surface.is_empty() or surface.normal.y<.98: return
	var platform: Node=surface.collider.get_parent()
	if platform.get_meta("building","") not in ["floor","shelter"]: return
	var rise: float=surface.position.y-global_position.y+.003
	if rise<.017 or test_move(global_transform,Vector3.UP*rise): return
	var raised := global_transform.translated(Vector3.UP*rise)
	if test_move(raised,travel): return
	global_transform=raised
	eye.position.y-=rise
