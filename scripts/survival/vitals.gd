extends RefCounted
const B = preload("res://resources/balance.tres")
var hp := 100.0
var hunger := 85.0
var water := 90.0
var stamina := 100.0
var temp := 37.0
var winded := false

func tick(dt: float,run: bool,air: float,fire: bool,sheltered: bool,sleeping:=false) -> void:
	if hp<=0: return
	var cost := (B.run_cost if run else 1.0)*(B.cold_cost if temp<B.cold_at else 1.0)
	if sleeping: cost*=B.sleep_metabolism
	hunger=maxf(0,hunger-dt*B.hunger*cost)
	water=maxf(0,water-dt*B.thirst*cost)
	stamina=clampf(stamina+dt*(-B.sprint*cost if run else B.rest/(2 if hunger*water==0 else 1)),0,100)
	if stamina<1: winded=true
	if stamina>B.rest_threshold: winded=false
	var rate := B.warmth if fire else (B.shelter_warmth if sheltered else (B.comfortable_air-air)*-B.chill)
	temp=clampf(temp+rate*dt,30,37)
	if temp<B.hypothermia or hunger*water==0: hp=maxf(0,hp-B.damage*dt)
	elif hunger>B.recovery_threshold and water>B.recovery_threshold: hp=minf(100,hp+B.recovery*dt)

func eat(id: String) -> bool:
	if not B.food.has(id): return false
	hunger=minf(100,hunger+B.food[id][0])
	water=minf(100,water+B.food[id][1])
	return true
