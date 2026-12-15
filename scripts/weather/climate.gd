extends WorldEnvironment
const B = preload("res://resources/balance.tres")
const WEATHER_MAP = preload("res://assets/materials/mineral.res")
var sun := DirectionalLight3D.new()
var sky_mat := ShaderMaterial.new()
var rain := CPUParticles3D.new()
var drops := ShaderMaterial.new()
var day := 1
var hour := 15.0
var weather := 0
var air := 14.0
var next := 70.0
var rng := RandomNumberGenerator.new()
var daylight := 1.0
var wetness := 0.0
var cloud := 0.0
var mist := 0.0
var wind := 0.36
var snow_pack := 0.0
var visual_weather := -1

func _ready() -> void:
	environment=Environment.new()
	environment.background_mode=Environment.BG_SKY
	environment.sky=Sky.new()
	environment.sky.radiance_size=Sky.RADIANCE_SIZE_32
	environment.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	sky_mat.shader=preload("res://shaders/pamir.gdshader")
	sky_mat.set_shader_parameter("weather_map",WEATHER_MAP)
	environment.sky.sky_material=sky_mat
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	environment.fog_enabled=true
	environment.fog_sky_affect=0.035
	environment.fog_sun_scatter=.16
	environment.tonemap_mode=Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure=1.04
	environment.tonemap_white=5.0
	environment.glow_enabled=true
	environment.glow_bloom=.035
	environment.glow_intensity=.38
	environment.glow_hdr_threshold=1.35
	add_child(sun)
	sun.shadow_enabled=true
	sun.shadow_bias=.029
	sun.shadow_normal_bias=1.12
	sun.directional_shadow_blend_splits=true
	sun.directional_shadow_split_1=.085
	sun.directional_shadow_split_2=.21
	sun.directional_shadow_split_3=.5
	sun.directional_shadow_max_distance=95
	add_child(rain)
	rain.amount=2400
	rain.lifetime=1.62
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(10,0.5,10)
	rain.mesh=QuadMesh.new()
	drops.shader=preload("res://shaders/precipitation.gdshader")
	rain.material_override=drops
	rain.scale_amount_min=1.
	rain.scale_amount_max=1.
	rain.randomness=.91
	rain.emitting=false

func tick(dt: float,p: Vector3,covered: bool) -> void:
	var time := hour+24*dt/B.day_seconds
	day+=floori(time/24.)
	hour=fposmod(time,24)
	next-=dt
	if next<=0:
		weather=rng.randi_range(0,6)
		next=rng.randf_range(48,105)
	weather_front(dt)
	illuminate()
	air=B.night_air+daylight*B.daytime_gain-p.y*B.altitude_chill-B.weather.values()[weather]-(B.wet_chill if p.y<0 else 0)
	precipitation(p,covered)

func snapshot() -> Array:
	return [cloud,wind,mist,wetness,snow_pack]

func restore(values: Array) -> void:
	cloud=values[0]
	wind=values[1]
	mist=values[2]
	wetness=values[3]
	snow_pack=values[4]
	visual_weather=weather
	illuminate()

func weather_front(dt: float) -> void:
	var snowy := weather in [3,6]
	var overcast: float=[.0,.68,.83,.74,.49,.18,.9][weather]
	var haze: float=[.0,.11,.32,.49,1.,.085,.95][weather]
	var breeze: float=[.51,.67,1.23,.9,.3,2.35,2.76][weather]
	var blend := 1.0 if dt==0 or visual_weather<0 else 1.-exp(-dt*.75)
	cloud=lerpf(cloud,overcast,blend)
	wind=lerpf(wind,breeze,blend)
	mist=lerpf(mist,haze,blend)
	wetness=move_toward(wetness,1.0 if weather==2 else 0.0,1.0 if dt==0 else dt*(.18 if weather==2 else .053))
	snow_pack=move_toward(snow_pack,.75 if snowy else 0.0,.45 if dt==0 else dt*(.044 if snowy else .014))
	visual_weather=weather

func illuminate() -> void:
	var angle := (hour-6)*PI/12
	var dir := Vector3(-cos(angle)*.83,sin(angle)*.88,cos(angle)*.56-sin(angle)*.16).normalized()
	daylight=smoothstep(-.22,.34,dir.y)
	var dusk := 1-smoothstep(.025,.46,absf(dir.y))
	var sunlit := smoothstep(-.06,.32,dir.y)
	var moon := 1.-smoothstep(-.27,.005,dir.y)
	var fog_tint := Color("19294b").lerp(Color("91b7d8"),daylight).lerp(Color("ed975f"),dusk*.67)
	fog_tint=fog_tint.lerp(Color("aab7c3").lerp(Color("2a3c55"),1.-daylight),cloud*.7)
	var fog_linear := fog_tint.srgb_to_linear()
	var sky_fog := smoothstep(.0,.98,mist)
	RenderingServer.global_shader_parameter_set("pamir_weather",Vector4(wetness,wind,snow_pack,daylight))
	RenderingServer.global_shader_parameter_set("pamir_sun",Vector4(dir.x,dir.y,dir.z,dusk))
	RenderingServer.global_shader_parameter_set("pamir_air",Vector4(fog_linear.r,fog_linear.g,fog_linear.b,sky_fog))
	sky_mat.set_shader_parameter("sun",dir)
	sky_mat.set_shader_parameter("day",daylight)
	sky_mat.set_shader_parameter("dusk",dusk)
	sky_mat.set_shader_parameter("cloud",cloud)
	sky_mat.set_shader_parameter("obscurity",sky_fog)
	sky_mat.set_shader_parameter("fog_tint",Vector3(fog_linear.r,fog_linear.g,fog_linear.b))
	sun.look_at_from_position(dir if dir.y>=0. else -dir,Vector3.ZERO)
	sun.light_energy=(1.55*sunlit+.143*moon)*(1.-cloud*.94)
	sun.light_color=Color("ffdfab").lerp(Color("ff7030"),dusk) if dir.y>=0. else Color("a1c5ff")
	environment.ambient_light_color=Color("6f97e3").lerp(Color("a6c4eb"),daylight).lerp(Color("b898bc"),dusk*.57)
	environment.ambient_light_energy=.158+daylight*.323+cloud*(.04+.135*daylight)
	environment.fog_density=.00156+cloud*.0016+mist*mist*.037
	environment.fog_light_color=fog_tint
	environment.fog_sun_scatter=.21*(1.-cloud)
	environment.tonemap_exposure=1.06+.29*(1.-daylight)

func precipitation(p: Vector3,covered: bool) -> void:
	var snow := weather in [3,6]
	rain.position=p+Vector3.UP*6
	var precipitating := snow or weather==2
	# Remaining snow particles must not turn into rain streaks on a sunny day.
	if precipitating or rain.emitting:
		rain.emitting=precipitating
	if not precipitating: return
	rain.gravity=Vector3(9 if weather==6 else 2,-9 if snow else -26,0)
	drops.set_shader_parameter("snow",snow)
	drops.set_shader_parameter("dry_radius",2.1 if covered else 0.0)

func readout() -> String:
	return "%02d:%02d    /    %s   %.0f °C"%[int(hour),int(hour*60)%60,B.weather.keys()[weather],air]
