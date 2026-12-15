extends SceneTree
## Offline synthesis. Streams are signed 16-bit mono. Loop heads crossfade
## with a post-roll segment so that even the longest ambience is seamless.
const Library = preload("res://scripts/audio/library.gd")
const RATE := Library.RATE
var rng := RandomNumberGenerator.new()
var pcm := PackedFloat32Array()
var samples := 0
var duration := 0.
var head := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/audio"))
	for id: String in Library.LOOPS:
		prepare(id,Library.LOOPS[id],true)
		ambience(id)
		write(id)
	for surface: String in Library.FLOOR:
		for variant in 3:
			var id := surface+str(variant)
			prepare(id,.48,false)
			step(surface)
			write(id)
	for id: String in Library.EFFECTS:
		prepare(id,Library.EFFECTS[id],false)
		sound(id)
		write(id)
	print("Baked %d sound resources at %d Hz"%[Library.all().size(),RATE])
	quit()

func prepare(id: String,seconds: float,loop: bool) -> void:
	rng.seed=7109+id.hash()
	samples=roundi(seconds*RATE)
	head=roundi(.91*RATE) if loop else 0
	pcm.resize(samples+head)
	pcm.fill(0.)
	duration=pcm.size()/float(RATE)

func random(a: float,b: float) -> float:
	return rng.randf_range(a,b)

func write(id: String) -> void:
	var max_abs := .00001
	var prev_x := 0.
	var prev_y := 0.
	for i in samples:
		if i<head: pcm[i]=lerpf(pcm[i+samples],pcm[i],smoothstep(0,head,i))
		# DC blocker.
		var x := pcm[i]
		pcm[i]=x-prev_x+.996*prev_y
		prev_y=pcm[i]
		prev_x=x
		if head==0: pcm[i]*=smoothstep(0,34,i)*smoothstep(0,890,samples-i)
		max_abs=maxf(max_abs,absf(pcm[i]))
	var raw := PackedByteArray()
	raw.resize(samples*2)
	for i in samples: raw.encode_s16(i*2,roundi(24576.*pcm[i]/max_abs))
	var stream := AudioStreamWAV.new()
	stream.data=raw
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	if head>0:
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_end=samples
	if ResourceSaver.save(stream,Library.path(id),ResourceSaver.FLAG_COMPRESS)!=OK:
		push_error("Cannot write audio "+id)
		quit(1)

func noise(start: float,seconds: float,level: float,low: float,high: float,decay:=4.,attack:=.035) -> void:
	var k1 := 1.-exp(-TAU*low/RATE)
	var k2 := 1.-exp(-TAU*high/RATE)
	var fast := 0.
	var slow := 0.
	var at := roundi(start*RATE)
	var n := maxi(1,roundi(seconds*RATE))
	for j in mini(pcm.size()-at,n):
		var t := j/float(n)
		var w := random(-1.,1.)
		fast+=k2*(w-fast)
		slow+=k1*(w-slow)
		pcm[at+j]+=(fast-slow)*level*exp(-decay*t)*smoothstep(0.,attack,t)*(1.-smoothstep(.75,1.,t))

func tone(start: float,seconds: float,f0: float,f1: float,level: float,decay:=5.,attack:=.014) -> void:
	var angle := 0.
	var at := roundi(start*RATE)
	var n := maxi(1,roundi(seconds*RATE))
	for j in mini(pcm.size()-at,n):
		var t := j/float(n)
		angle+=TAU*lerpf(f0,f1,1.-exp(-t*3.2))/RATE
		pcm[at+j]+=level*sin(angle)*smoothstep(0.,attack,t)*exp(-decay*t)*(1.-smoothstep(.65,1.,t))

func droplet(at: float,strength: float,low:=450.,high:=1900.) -> void:
	var pitch := random(low,high)
	var d := random(.018,.083)
	tone(at,d,pitch,pitch*random(1.12,1.52),strength,4.,.036)
	noise(at,d,strength*.67,400.,4800.)

func ambience(id: String) -> void:
	var deep := 0.
	var medium := 0.
	var fine := 0.
	for i in pcm.size():
		var seconds := i/float(RATE)
		var w := random(-1.,1.)
		deep+=.016*(w-deep)
		medium+=.089*(w-medium)
		fine+=.57*(w-fine)
		var gust := 1.+.22*cos(2.67*seconds)+.35*sin(1.16*seconds)+.21*cos(.71*seconds)
		match id:
			"wind": pcm[i]=(deep*1.78+(medium-deep)*.31+(fine-medium)*.027)*gust
			"water": pcm[i]=(medium*.47+fine*.21+w*.04)*(.79+.12*gust)
			"rain": pcm[i]=(fine*.18+medium*.27+w*.033)*(.62+.24*gust)
			"fire": pcm[i]=(deep*.94+(fine-medium)*.057)*gust
	match id:
		"wind":
			for j in 18: noise(random(0.,duration),random(1.3,3.7),.342,153.,random(225.,510.),.36,.53)
		"water":
			for j in 330: droplet(random(.0,duration),random(.038,.153),350.,1840.)
			for j in 43: noise(random(0.,duration),.33,.137,650.,2300.,1.34,.41)
		"rain":
			for j in 1409:
				noise(random(.0,duration),random(.016,.133),random(.03,.44),random(280.,2100.),random(2600.,11400.))
			for j in 106: droplet(random(.0,duration),random(.033,.128))
		"fire":
			for j in 72:
				var at := random(.0,duration)
				var power := random(.19,.8)
				noise(at,.073,power,380.,9100.,5.74,.006)
				tone(at,.086,random(280.,960.),138.,power*.37)
				for sub in 5: noise(at+random(.0,.164),random(.002,.015),random(.15,.64),1524.,10400.,3.)

func step(surface: String) -> void:
	var toe := random(.069,.135)
	var base := random(61,105)
	tone(.0,.18,base*1.54,base*.69,.34,7.,.04)
	noise(.0,.211,1.76,45.,321.,5.)
	noise(toe,.24,1.16,43.,273.,3.6,.127)
	match surface:
		"grass":
			noise(.01,.26,.31,520.,3740.,2.8,.21)
			for j in 22: noise(random(.03,.21),random(.02,.063),random(.06,.21),853.,8434.,3.49,.126)
		"gravel":
			for j in 29:
				var at := random(.015,.24)
				noise(at,.04,random(.09,.56),680.,random(3300.,8700.))
				tone(at,.045,random(720.,2300.),1290.,.06)
		"snow":
			noise(.002,.306,.61,270.,4023.,2.58,.35)
			for j in 14: noise(random(.06,.24),.023,.26,2050.,4902.,2.1,.18)
			tone(.081,.18,382.,512.,.039,2.7,.27)
		"planks":
			for pitch: float in [182.,239.,328.,577.]:
				tone(random(.0,.012),.28,pitch,pitch*.91,.17,5.9)
			tone(toe,.23,108.,92.,.25)
			noise(toe,.139,.39,250.,2450.)
		"splash":
			noise(.01,.32,.58,181.,3290.,3.8,.13)
			for j in 23: droplet(random(.012,.32),random(.07,.19),290.,2180.)

func sound(id: String) -> void:
	match id:
		"tree","place","craft":
			var bark := id=="tree"
			var layers := 1 if bark else 2
			for j in layers:
				var t := .136*j
				noise(t,.225,1.48,135.,1880.,7.)
				noise(t,.087,1.11,870.,8300.,9.)
				tone(t,.31,182.,82.,.52)
				tone(t+.006,.24,311.,274.,.29)
				tone(t,.22,554.,480.,.14)
			if bark:
				for i in 8: noise(random(.14,.39),.052,.167,860.,6754.)
			elif id=="craft":
				tone(.179,.37,1812.,1781.,.24)
				tone(.197,.292,1188.,1186.,.28)
		"ore":
			noise(0.,.23,1.,441.,8500.,8.)
			tone(0.,.19,311.,116.,.43)
			for pitch: float in [1237.,2078.,3164.,4591.,6412.]:
				tone(random(.0,.014),random(.26,.72),pitch,pitch*.99,random(.11,.31))
			for i in 10: noise(random(.12,.47),.061,.196,441.,6300.)
		"swing": noise(0.,duration,1.,79.,717.,1.13,.49)
		"pickup","click":
			noise(0.,.072,.7,174.,3231.,6.)
			tone(0.,.127,798.,517.,.37)
			if id=="pickup":
				noise(.044,.23,.73,413.,3970.,4.,.27)
				tone(.064,.181,930.,1099.,.17)
		"fallen":
			for j in 16: noise(random(0.,.93),random(.05,.39),.471,261.,6322.,2.8)
			noise(.22,1.13,.43,112.,4442.,1.14,.67)
			noise(.89,.83,1.73,32.,230.)
			tone(.91,.79,98.,41.,.44)
			noise(1.13,.87,.173,221.,4112.,1.73)
		"strike":
			noise(.0,.119,.744,484.,7364.)
			noise(.044,.42,1.23,197.,2184.,2.3,.44)
			for j in 13: noise(random(.04,.47),.034,.381,1231.,7300.)
		"hinge":
			noise(0.,.081,1.,225.,2744.)
			tone(.031,.37,431.,201.,.24,2.1,.31)
			tone(.058,.271,850.,410.,.097,2.1,.21)
			tone(.266,.23,148.,90.,.4)
			noise(.27,.132,1.2,71.,1780.)
		"drink":
			for j in 3:
				droplet(.19*j,.9,160.,290.)
				noise(.19*j,.16,.46,220.,2100.)
		"eat","hare":
			for j in 3:
				var t := .119*j
				noise(t,.224,.76,147.,1723.)
				for i in 6: noise(t+random(0.,.105),.037,.39,1100.,6721.)
		"wolf","bear","stag","snarl": voice(id)
		"bird","finch":
			var start := 0.
			var steps := 4 if id=="bird" else 7
			for j in steps:
				var base := random(2100.,4600.)
				var end := base*random(.69,1.24)
				var tail := random(.097,.26)
				tone(start,tail,base,end,.71,1.31,.15)
				tone(start+.09,tail,base,end,.12,1.65,.21)
				start+=random(.138,.315)

func voice(id: String) -> void:
	var phase := 0.
	var rough := .0
	var low := 0.
	for i in samples:
		var x := i/float(samples)
		var t := i/float(RATE)
		var pitch := 0.
		var air := 0.
		var color := .4
		var force := .0
		rough=lerpf(rough,random(-1.,1.),.071)
		low=lerpf(low,random(-1.,1.),.0132)
		match id:
			"wolf":
				pitch=284.+214.*smoothstep(.0,.28,x)-164.*smoothstep(.51,1.,x)+3.*sin(t*29.)
				air=.088
				color=.19
				force=smoothstep(.0,.26,x)*(1.-smoothstep(.6,1.,x))
			"stag":
				pitch=239.+63.*sin(8.*x)
				air=2.4
				force=smoothstep(.0,.07,x)*exp(-3.*x)
			"bear","snarl":
				pitch=(121. if id=="snarl" else 73.)+13.*sin(t*9.)+24.*low
				air=1.27
				color=.96
				force=smoothstep(.0,.13,x)*(1.-smoothstep(.48,1.,x))*(.69+.19*sin(t*161.)+.11*sin(t*73.))
		phase+=TAU*pitch/RATE
		pcm[i]=force*(sin(phase)*.57+color*(.36*sin(phase*1.98)+.19*sin(phase*3.1))+air*rough)
