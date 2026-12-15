extends RefCounted
## Rest advances in ordinary simulation seconds. Limit each substep to a
## second so dawn, a spent fire or an empty water reserve cannot be skipped.
const B = preload("res://resources/balance.tres")
var remaining := 0.
var total := 0.

func until_dawn(hour: float) -> float:
	var hours := fposmod(B.dawn-hour,24.)
	return hours if hours>.05 and hours<=13. else 0.

func obstacle(g: Node) -> String:
	if not g.camp.sheltered: return "Для отдыха нужно укрытие"
	if g.vitals.water<=B.wake_reserve: return "Сначала утолите жажду"
	if g.vitals.hunger<=B.wake_reserve: return "Сначала поешьте"
	if g.vitals.temp<B.hypothermia: return "Сначала согрейтесь"
	for animal: Node3D in g.wildlife:
		if animal.species>=2 and g.player.position.distance_to(animal.position)<B.threat_radius:
			return "Поблизости хищник"
	return ""

func open(g: Node) -> void:
	var reason := obstacle(g)
	if reason.is_empty(): g.set_mode("rest")
	else: g.notify(reason)

func begin(g: Node,dawn: bool) -> void:
	if g.mode!="rest" or not obstacle(g).is_empty(): return
	var hours := until_dawn(g.sky.hour) if dawn else float(B.short_rest)
	if hours<=.0: return
	total=hours*B.day_seconds/24.
	remaining=total
	g.set_mode("sleep")

func tick(g: Node,dt: float) -> void:
	var advance := minf(remaining,dt*B.sleep_rate)
	while advance>.000001:
		var step := minf(1.,advance)
		g.camp.tick(g,step)
		g.world.sites.visit(g)
		g.sky.tick(step,g.player.position,g.camp.sheltered)
		g.vitals.tick(step,false,g.sky.air,g.camp.heat,g.camp.sheltered,true)
		remaining-=step
		advance-=step
		if g.vitals.water<=B.wake_reserve or g.vitals.hunger<=B.wake_reserve:
			wake(g,"Жажда прервала сон" if g.vitals.water<=B.wake_reserve else "Голод прервал сон")
			return
	if remaining<.0001: wake(g,"Отдых завершён")

func wake(g: Node,caption: String) -> void:
	remaining=0.
	g.set_mode("play")
	g.player.can_run=not g.vitals.winded
	if g.save_game(): g.notify(caption+"   ·   День %d"%g.sky.day)
