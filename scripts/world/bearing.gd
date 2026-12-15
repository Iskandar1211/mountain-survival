extends RefCounted
## North is -Z. Coordinates on the paper chart are world (X, Z) in metres.
var marked := false
var pin := Vector2.ZERO
var home := Vector2.ZERO
var has_home := false
var origin := Vector2.ZERO

func restore(data: Dictionary) -> void:
	if data.get("marker") is Vector2:
		pin=data.marker
		marked=true

func mark(point: Vector2) -> void:
	pin=point.clamp(Vector2.ONE*-253,Vector2.ONE*253)
	marked=true

func update(g: Node) -> void:
	origin=Vector2(g.player.position.x,g.player.position.z)
	var best := INF
	has_home=false
	for d: Array in g.camp.records.values():
		if d[0] not in ["fire","shelter","roof"]: continue
		var candidate := Vector2(d[1].x,d[1].z)
		var score := candidate.distance_squared_to(origin)
		if score<best:
			best=score
			home=candidate
			has_home=true
	if marked and origin.distance_to(pin)<2.4:
		marked=false
		g.notify("Вы у цели")

func heading(to: Vector2) -> float:
	var delta := to-origin
	return rad_to_deg(atan2(delta.x,-delta.y))
