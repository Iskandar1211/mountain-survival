extends RefCounted
const RATE := 24000
const LOOPS := {"wind":13.,"water":9.,"rain":8.,"fire":7.}
const FLOOR := ["grass","gravel","planks","snow","splash"]
const EFFECTS := {
	"tree":.58, "ore":.79, "swing":.26, "pickup":.28, "craft":.55,
	"place":.54, "hinge":.54, "fallen":2., "strike":.62, "drink":.74, "eat":.56,
	"hare":.41, "stag":.91, "wolf":3.8, "bear":1.92,
	"snarl":.74, "bird":1.41, "finch":1.8, "click":.12}

static func all() -> Array[String]:
	var result: Array[String]=[]
	for id: String in LOOPS: result.append(id)
	for id: String in EFFECTS: result.append(id)
	for family: String in FLOOR:
		for variant in 3: result.append(family+str(variant))
	return result

static func path(id: String) -> String:
	return "res://assets/audio/"+id+".res"
