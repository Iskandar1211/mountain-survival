extends RefCounted
signal changed
const Item = preload("res://scripts/inventory/item.gd")
const BUILD := ["fire","floor","wall","roof","door","shelter"]
var items := {
	"wood":Item.new("Древесина","Для костра и строительства","ba7443"),
	"stick":Item.new("Ветка","Рукоять инструмента","d9ab73"),
	"stone":Item.new("Камень","Для инструментов и костра","a8b5bc"),
	"grass":Item.new("Трава","Сплетите верёвку из двух пучков","a8c657"),
	"berry":Item.new("Ягоды","ЛКМ · утоляют голод и жажду","ff5861"),
	"water":Item.new("Вода","ЛКМ · пить","69dafa"),
	"mushroom":Item.new("Гриб","ЛКМ · съесть","f99541"),
	"axe":Item.new("Каменный топор","ЛКМ по дереву · добыть древесину","cfdede",1),
	"pick":Item.new("Кирка","ЛКМ по валуну · добыть камни","91afbc",1),
	"hammer":Item.new("Молоток","ЛКМ · разобрать постройку","dcc5a4",1),
	"torch":Item.new("Факел","Светит в руке","ffb33c",1),
	"rope":Item.new("Верёвка","Для укрытия и двери","dac385"),
	"fire":Item.new("Костёр","B · поставить, E · зажечь","ff9247"),
	"floor":Item.new("Пол","B · установить основание","b88754"),
	"wall":Item.new("Стена","B · установить на краю пола","c18c59"),
	"door":Item.new("Дверь","B · установить, E · открыть","af7750"),
	"roof":Item.new("Крыша","B · установить над полом","a66440"),
	"shelter":Item.new("Укрытие","B · поставить готовую хижину","e4bc8a")
}
var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://resources/recipes.json"))
var slots: Array = []
var selected := 0

func _init() -> void:
	slots.resize(24)
	slots.fill({})

func held() -> String:
	return slots[selected].get("id","")

func count(id: String) -> int:
	var n := 0
	for s: Dictionary in slots:
		if s.get("id")==id: n+=s.n
	return n

func add(id: String,n := 1) -> bool:
	var before := slots.duplicate(true)
	for empty in [false,true]:
		for i in slots.size():
			var s: Dictionary = slots[i]
			if (empty and s.is_empty()) or (not empty and s.get("id")==id):
				var old := int(s.get("n",0))
				var take := mini(items[id].limit-old,n)
				slots[i]={"id":id,"n":old+take}
				n-=take
				if n==0:
					changed.emit()
					return true
	slots=before
	return false

# A full backpack must never consume part of a supply cache.
func add_all(bundle: Dictionary) -> bool:
	var before := slots.duplicate(true)
	set_block_signals(true)
	for id: String in bundle:
		if not add(id,bundle[id]):
			slots=before
			set_block_signals(false)
			return false
	set_block_signals(false)
	changed.emit()
	return true

func take(i: int,n := 1) -> void:
	slots[i].n-=n
	if slots[i].n<=0: slots[i]={}
	changed.emit()

func move(i: int,j: int,split := false) -> void:
	if i==j or slots[i].is_empty(): return
	var s: Dictionary = slots[i]
	var dest: Dictionary = slots[j]
	if dest.is_empty() or dest.id==s.id:
		var old := int(dest.get("n",0))
		var amount := mini(items[s.id].limit-old,ceili(s.n*0.5) if split else s.n)
		slots[j]={"id":s.id,"n":old+amount}
		take(i,amount)
	elif not split:
		slots[i]=dest
		slots[j]=s
		changed.emit()

func enough(id: String) -> bool:
	for mat: String in recipes[id]:
		if count(mat)<recipes[id][mat]: return false
	return true

func craft(id: String) -> bool:
	if not enough(id): return false
	var before := slots.duplicate(true)
	set_block_signals(true)
	for mat: String in recipes[id]:
		var n := int(recipes[id][mat])
		for i in slots.size():
			if slots[i].get("id")==mat:
				var used := mini(n,slots[i].n)
				take(i,used)
				n-=used
				if n==0: break
	var ok := add(id)
	if not ok: slots=before
	set_block_signals(false)
	changed.emit()
	return ok
