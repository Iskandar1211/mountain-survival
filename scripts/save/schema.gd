extends RefCounted
## Check the decoded payload before it can touch live typed objects.
const Bag = preload("res://scripts/inventory/bag.gd")
const B = preload("res://resources/balance.tres")
const REQUIRED := ["seed","pos","angles","stats","slots","selected","camp","removed","drops","time"]
const EXTENDED := ["groves","day","damage","wildlife","discovered","searched"]
var bag := Bag.new()

func number(v: Variant,min_value: float,max_value: float) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and v>=min_value and v<=max_value

func point(v: Variant) -> bool:
	return v is Vector3 and v.is_finite() and absf(v.x)<=265. and absf(v.z)<=265. and v.y>= -24. and v.y<512.

func vector(v: Variant) -> bool:
	return v is Vector3 and v.is_finite()

func index(v: Variant,limit: int) -> bool:
	return v is int and v>=0 and v<limit

func flags(v: Variant,limit: int) -> bool:
	if not v is Dictionary: return false
	for k: Variant in v:
		if not index(k,limit) or not (v[k] is bool and v[k]): return false
	return true

func valid(data: Variant,version: int) -> bool:
	if not data is Dictionary or not data.has_all(REQUIRED): return false
	if version==2 and not data.has_all(EXTENDED): return false
	if not data.seed is int or not point(data.pos): return false
	if not data.angles is Vector2 or not data.angles.is_finite() or absf(data.angles.y)>1.61: return false
	if not data.stats is Array or data.stats.size()!=5: return false
	for i in 4:
		if not number(data.stats[i],0.,100.): return false
	if not number(data.stats[4],29.,41.): return false
	if not index(data.selected,9) or not data.slots is Array or data.slots.size()!=24: return false
	for s: Variant in data.slots:
		if not s is Dictionary: return false
		if s.is_empty(): continue
		if not bag.items.has(s.get("id")) or not s.get("n") is int: return false
		if s.n<1 or s.n>bag.items[s.id].limit: return false
	if not data.time is Array or data.time.size()!=4: return false
	if not number(data.time[0],0.,24.) or not index(data.time[1],B.weather.size()): return false
	if not number(data.time[2],-1.,360.) or not data.time[3] is int: return false
	if not data.get("day",1) is int or data.get("day",1)<1: return false
	if not data.get("groves",false) is bool or not data.get("winded",false) is bool: return false
	if not flags(data.removed,10000) or not flags(data.get("discovered",{}),4) or not flags(data.get("searched",{}),4): return false
	if data.has("marker"):
		if not data.marker is Vector2 or not data.marker.is_finite(): return false
		if absf(data.marker.x)>253. or absf(data.marker.y)>253.: return false
	if data.has("front"):
		if not data.front is Array or data.front.size()!=5: return false
		for value: Variant in data.front:
			if not number(value,0.,4.): return false
	return buildings(data.camp) and changes(data) and animals(data.get("wildlife",[]))

func buildings(list: Variant) -> bool:
	if not list is Array: return false
	for d: Variant in list:
		if not d is Array or d.size() not in [4,5] or d[0] not in Bag.BUILD: return false
		if not point(d[1]) or not number(d[2],-100.,100.) or not d[3] is bool: return false
		if d.size()==5:
			if d[0]=="fire":
				if not number(d[4],0.,B.fire_capacity): return false
			elif d[0]=="door":
				if not number(d[4],-1.,1.) or absf(d[4])!=1.: return false
			else: return false
	return true

func changes(data: Dictionary) -> bool:
	var damage: Variant=data.get("damage",{})
	if not data.drops is Dictionary or not damage is Dictionary: return false
	for id: Variant in damage:
		if not index(id,10000) or not index(damage[id],B.harvest_hits+1): return false
	for id: Variant in data.drops:
		if not id is int or id<=10000: return false
		var info: Variant=data.drops[id]
		if not info is Array or info.size()!=2 or not bag.items.has(info[0]) or not point(info[1]): return false
	return true

func animals(list: Variant) -> bool:
	if not list is Array or list.size() not in [0,8]: return false
	for a: Variant in list:
		if not a is Array or a.size()!=9: return false
		if not point(a[0]) or not number(a[1],-100.,100.) or not index(a[2],6): return false
		if not number(a[3],-1e8,1e8) or not vector(a[4]) or not number(a[5],-1e8,1e8): return false
		if not a[6] is int or not vector(a[7]) or not vector(a[8]): return false
	return true
