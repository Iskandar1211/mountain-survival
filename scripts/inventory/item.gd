extends Resource
@export var title: String
@export var info: String
@export var limit: int
@export var tint: Color

func _init(name := "",description := "",color := "ffffff",capacity := 20) -> void:
	title=name
	info=description
	tint=Color(color)
	limit=capacity
