extends Node3D
const Library = preload("res://scripts/audio/library.gd")
const LEVELS := {
	"tree":-8.,"ore":-10.,"swing":-21.,"place":-11.,"hinge":-17.,"pickup":-19.,
	"wolf":-14.,"bear":-12.,"hare":-17.,"stag":-14.,"bird":-24.,"finch":-25.,
	"click":-27.,"snarl":-12.,"craft":-16.,"fallen":-9.,"strike":-15.}
var samples: Dictionary[String,AudioStreamWAV]={}
var loops: Dictionary[String,AudioStreamPlayer3D]={}
var voices: Array[AudioStreamPlayer3D]=[]
var interface_sound := AudioStreamPlayer.new()
var rng := RandomNumberGenerator.new()
var last_step := -1
var next_bird := 7.
var muted := true
var next_voice := 0

func _ready() -> void:
	for id: String in Library.all(): samples[id]=load(Library.path(id)) as AudioStreamWAV
	for id: String in Library.LOOPS:
		var loop := AudioStreamPlayer3D.new()
		add_child(loop)
		loop.stream=samples[id]
		loop.unit_size=3.8 if id=="water" else 2.92
		loop.max_distance=41 if id=="water" else 26
		loop.volume_db=-74.
		loop.play()
		loop.stream_paused=true
		loops[id]=loop
	for i in 14:
		var voice := AudioStreamPlayer3D.new()
		voice.max_distance=58.
		add_child(voice)
		voices.append(voice)
	interface_sound.stream=samples.click
	interface_sound.volume_db=LEVELS.click
	add_child(interface_sound)

func click() -> void:
	interface_sound.pitch_scale=rng.randf_range(.96,1.04)
	interface_sound.play()

func play(id: String,p: Vector3,volume_offset:=0.) -> void:
	var source := voices[next_voice]
	next_voice=(next_voice+1)%voices.size()
	source.stop()
	source.position=p
	source.unit_size=5. if id in ["wolf","bear","stag","bird","finch"] else 2.4
	source.stream=samples[id]
	source.pitch_scale=rng.randf_range(.923,1.082)
	source.volume_db=LEVELS.get(id,-15.)+volume_offset
	source.play()

func underfoot(g: Node) -> String:
	var foot: Vector3=g.player.position
	if foot.y<.095: return "splash"
	var ray := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.21,foot-Vector3.UP*.16,4,[g.player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit.collider.get_parent().get_meta("building","") in ["floor","shelter"]: return "planks"
	if foot.y>66 or g.sky.snow_pack>.4: return "snow"
	if foot.y>27. or foot.y<1.09 or g.player.get_floor_normal().y<.76: return "gravel"
	return "grass"

func step(g: Node) -> void:
	last_step=posmod(last_step+1+rng.randi_range(0,1),3)
	var id := underfoot(g)+str(last_step)
	play(id,g.player.position,-6. if g.player.crouching else (1.8 if g.player.running else -1.))

func pause(value: bool) -> void:
	if muted==value: return
	muted=value
	for src: AudioStreamPlayer3D in loops.values():
		src.stream_paused=muted
		if muted: src.volume_db=-74.

func water_source(g: Node,p: Vector3) -> Vector3:
	# Pick a nearby bend or lake shore instead of tracking a distant river axis.
	var best := Vector3(g.world.river(p.z),0.,p.z)
	for i in range(-5,6):
		var z := p.z+2.2*i
		var v := Vector3(g.world.river(z),0.,z)
		if p.distance_squared_to(v)<p.distance_squared_to(best): best=v
	var delta := Vector2(p.x+4,p.z+68)
	if delta.length()<59.:
		var v := Vector3(-4.,0.,-68.)+Vector3(delta.x,0.,delta.y).limit_length(22.)
		if p.distance_squared_to(v)<p.distance_squared_to(best): best=v
	return best

func mix_level(id: String,pos: Vector3,target: float,dt: float) -> void:
	var src := loops[id]
	src.position=pos
	src.volume_db=lerpf(src.volume_db,target,1.-exp(-dt*4.))

func tick(g: Node,dt: float) -> void:
	var p: Vector3=g.player.position
	var shelter := -11. if g.camp.sheltered else 0.
	mix_level("wind",p,-23.+minf(11.,g.sky.wind*4.6)+shelter,dt)
	mix_level("rain",p,(-14. if g.sky.weather==2 else -72.)+shelter,dt)
	mix_level("water",water_source(g,p),-16.+shelter*.55,dt)
	var distance := 29.
	var fire := loops.fire.position
	for d: Array in g.camp.records.values():
		if d[0]=="fire" and d[3] and p.distance_to(d[1])<distance:
			distance=p.distance_to(d[1])
			fire=d[1]
	mix_level("fire",fire,-6. if distance<29 else -71.,dt)
	next_bird-=dt
	if next_bird<=0.:
		next_bird=rng.randf_range(9.,29.)
		if p.y<30. and g.sky.daylight>.42 and g.sky.weather in [0,1,4]:
			var song := p+Vector3.UP*4.+Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(6.,13.)
			play("finch" if rng.randf()>.51 else "bird",song,shelter)

func stop_all() -> void:
	for src in get_children():
		if src is AudioStreamPlayer3D or src is AudioStreamPlayer: src.stop()
