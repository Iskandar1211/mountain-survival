extends SceneTree
func _initialize() -> void:
	var svg := FileAccess.get_file_as_string("res://assets/brand/pamir.svg")
	for size in [1024,224]:
		var img := Image.new()
		if img.load_svg_from_string(svg,float(size)/1024.)!=OK:
			push_error("Cannot load the vector mark")
			quit(1)
			return
		var dest := "app" if size==1024 else "splash"
		if img.save_png("res://assets/brand/"+dest+".png")!=OK:
			quit(1)
			return
	print("Pamir brand baked")
	quit()
