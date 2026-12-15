extends Node3D
var samples: Dictionary={}
var loops: Dictionary={}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	for id: String in ["wind","water","fire","rain","step","splash","tree","ore","pickup","animal","swing"]:
		var loop := id in ["wind","water","fire","rain"]
		var stream := AudioStreamWAV.new()
		var data := PackedByteArray()
		var n := 44100 if loop else (9600 if id=="animal" else 3900)
		data.resize(n*2)
		var smooth := 0.0
		for i in n:
			var t := float(i)/n
			var noise := rng.randf_range(-1,1)
			smooth=lerpf(smooth,noise,0.045 if id in ["wind","step","tree"] else 0.4)
			var value := smooth
			match id:
				"wind": value*=1.2+0.5*sin(t*TAU)
				"fire": value=smooth*0.2+(noise if rng.randf()<0.004 else 0.0)
				"animal": value=sin(i*0.086+sin(t*PI)*22)*sin(t*PI)*0.3
				"swing": value*=sin(t*PI)*.47
				"ore": value+=sin(i*0.81)*0.4
				"tree": value+=sin(i*0.045)*0.6
				"pickup": value=sin(i*0.2)*0.13
			if not loop and id!="animal": value*=exp(-6*t)
			data.encode_s16(i*2,clampi(int(value*29000),-32767,32767))
		stream.format=AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate=22050
		stream.data=data
		samples[id]=stream
		if loop:
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			stream.loop_end=n
			var src := AudioStreamPlayer3D.new()
			add_child(src)
			src.stream=stream
			src.unit_size=3
			src.max_distance=32
			src.volume_db=-65
			src.play()
			loops[id]=src

func play(id: String,p: Vector3) -> void:
	var src := AudioStreamPlayer3D.new()
	add_child(src)
	src.position=p
	src.stream=samples[id]
	src.pitch_scale=rng.randf_range(0.85,1.15)
	src.volume_db=-6
	src.finished.connect(src.queue_free)
	src.play()

func tick(g: Node) -> void:
	var p: Vector3=g.player.position
	loops.wind.position=p
	loops.wind.volume_db=-10 if g.sky.weather>=5 else -21
	loops.rain.position=p
	loops.rain.volume_db=-19 if g.sky.weather==2 else -70
	loops.water.position=Vector3(g.world.river(p.z),0,p.z)
	loops.water.volume_db=-16
	loops.fire.volume_db=-70
	var distance := 32.0
	for d: Array in g.camp.records.values():
		if d[0]=="fire" and d[3] and p.distance_to(d[1])<distance:
			distance=p.distance_to(d[1])
			loops.fire.position=d[1]
			loops.fire.volume_db=-7

func stop_all() -> void:
	for src in get_children():
		if src is AudioStreamPlayer3D: src.stop()
