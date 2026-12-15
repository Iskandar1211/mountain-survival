extends RefCounted
## Carve a snowmelt channel and an asymmetric moraine lake. The legacy seed
## stream remains independent of all hydrology and cosmetic decisions.
var flow := FastNoiseLite.new()
var phase := 0.
var bends := PackedFloat32Array()
var widths := PackedFloat32Array()

func configure(key: int) -> void:
	bends.clear()
	widths.clear()
	flow.seed=key^170209
	flow.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	flow.fractal_octaves=3
	flow.frequency=.049
	phase=float(key%1031)*TAU/1031.
	for j in range(-256,257):
		var u := smoothstep(22.,90.,absf(j))
		var channel := 15.+12.*sin(.036*j)
		var gorge := 11.+13.*sin(.048*j+.87)+6.*sin(.093*j-2.71)+9.*sin(.019*j+phase)
		var braid := flow.get_noise_1d(j*.77)*5.+sin(j*.18)*1.14
		bends.append(lerpf(channel,gorge,u)+braid*smoothstep(2.,31.,absf(j)))
		var ripple := flow.get_noise_1d(j+88.1)
		widths.append(3.57+ripple*1.67+u*1.3+sin(.153*j)*.71)

func channel(z: float) -> float:
	var i := clampf(z+256.,0,512.)
	var lo := mini(floori(i),511)
	return lerpf(bends[lo],bends[lo+1],i-lo)

func carve(x: int,z: int,old: float,n: float) -> float:
	if x< -54 or x>57: return old
	var row := z+256
	var wobble := flow.get_noise_2d(x*1.26,z*.93)
	var roughness := wobble*1.38
	var d := absf(x-bends[row])-widths[row]+roughness
	var lake := Vector2(x+5.,z+68.)
	if absf(lake.y)<48.:
		var a := atan2(lake.y,lake.x)
		var lobe := sin(a*3.+1.39)*3.21+sin(a*6.+.41)*1.76+cos(a*5.-1.15)*1.96
		var basin := Vector2(lake.x+.23*lake.y,lake.y*.886).length()-24.+lobe
		var cove := Vector2(lake.x+13.,(lake.y+22.)*.81).length()-11.
		var narrow := minf(basin,cove)+roughness*1.46
		# Keep the lake outlet connected and the rock shelf below the outpost dry.
		narrow=minf(narrow,Vector2(lake.x-12.,(lake.y-13.)*.55).length()-10.)
		narrow=maxf(narrow,9.-Vector2(x+22,z+29).length())
		d=minf(d,narrow)
		var rock := 5.5-Vector2((lake.x-3.)*.83,(lake.y+4.)*1.37).length()
		d=maxf(d,rock+roughness)
	var gravel := .335+.122*wobble
	var ridge := smoothstep(42.,235.,absf(x)+absf(z)*.46)
	var relief := 75.+95.*n+18.*absf(sin(x*.055+z*.027))
	var land := 1.83+n*2.+smoothstep(5.,85.,d)*(6.+9.*n+ridge*relief)
	var bank := maxf(-1.6,minf(d*gravel,land))
	var protect := 1.-smoothstep(5.8,8.6,Vector2(x,z).length())
	var boundary := smoothstep(32.,54.,absf(x)) if x<0 else smoothstep(43.,57.,x)
	return lerpf(bank,old,maxf(protect,boundary))
