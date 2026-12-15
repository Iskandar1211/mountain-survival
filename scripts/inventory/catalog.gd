extends RefCounted
## The atlas layout is fixed so save and recipe order are independent of artwork.
const IDS := ["wood","stick","stone","grass","berry","mushroom",
	"water","axe","pick","hammer","rope","torch",
	"fire","floor","wall","door","roof","shelter"]
const TILE := 256
const COLUMNS := 6

static func origin(i: int) -> Vector2i:
	return Vector2i(i%COLUMNS,floori(float(i)/COLUMNS))*TILE
