extends Node3D
const World = preload("res://scripts/world/valley.gd")
const Hiker = preload("res://scripts/player/hiker.gd")
const Bag = preload("res://scripts/inventory/bag.gd")
const Life = preload("res://scripts/survival/vitals.gd")
const Gather = preload("res://scripts/world/gather.gd")
const Camp = preload("res://scripts/building/camp.gd")
const Climate = preload("res://scripts/weather/climate.gd")
const Animal = preload("res://scripts/ai/fauna.gd")
var wildlife: Array[Animal]=[]
var world: World
var player: Hiker
var sky: Climate
var camp: Camp
var gather: Gather
var vitals: Life
var bag: Bag
var sound := preload("res://scripts/audio/sound.gd").new()
var ui := preload("res://scripts/ui/interface.gd").new()
var store := preload("res://scripts/save/store.gd").new()
var mode := "menu"
var previous := "menu"
var key := 731
var has_save := false
var autosave := 0.0
const Equipment = preload("res://scripts/player/equipment.gd")
var held_model: Equipment
var torch: OmniLight3D
var options := {"Разрешение":["1280×720","1440×900","1920×1080"],"Полный экран":[false,true],"Графика":["Высокая","Средняя","Низкая"],"Тени":["Средние","Выкл","Высокие"],"Дальность":[390,260,180],"VSync":[true,false],"Звук":[80,100,0,20,40,60],"Мышь":[2.0,2.5,3.0,4.0,1.0,1.5],"Качание камеры":[true,false],"FPS":[false,true]}
var settings: Dictionary={}
var live := false
var benchmark := OS.get_cmdline_user_args().has("--benchmark-valley")
var testing := benchmark or OS.get_cmdline_user_args().has("--test")

func _ready() -> void:
	if testing: store.path="user://test-slot.dat"
	has_save=not store.read().is_empty()
	var cfg := ConfigFile.new()
	if not testing and FileAccess.file_exists("user://prefs.cfg"): cfg.load("user://prefs.cfg")
	for opt: String in options:
		var val: Variant=cfg.get_value("game",opt,options[opt][0])
		settings[opt]=val if val in options[opt] else options[opt][0]
	add_child(sound)
	start(731,{})
	live=false
	player.position=world.point(4,6)+Vector3.UP*6.4
	player.rotation.y=-0.12
	player.eye.rotation.x=-0.08
	set_mode("menu")
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.g=self
	get_tree().auto_accept_quit=false
	if benchmark: measure.call_deferred()

func start(seed_value: int,data: Dictionary) -> void:
	for node: Node in [world,player,camp,sky]:
		if node:
			remove_child(node)
			node.queue_free()
	key=seed_value
	world=World.new()
	player=Hiker.new()
	camp=Camp.new()
	sky=Climate.new()
	gather=Gather.new()
	vitals=Life.new()
	bag=Bag.new()
	for node: Node in [world,player,camp,sky]: add_child(node)
	world.generate(key,data.get("removed",{}),data.get("groves",data.is_empty()))
	camp.soil=world.soil
	sky.rng.seed=key
	wildlife.clear()
	for i in 8:
		var animal := Animal.new()
		var loc: Vector2=[Vector2(-6,-8),Vector2(-12,-21),Vector2(-41,-27),Vector2(45,39),Vector2(32,-20),Vector2(-18,19),Vector2(-55,2),Vector2(-25,60)][i]
		world.add_child(animal)
		animal.setup(i%4,key+i)
		animal.position=Vector3(loc.x,world.surface(loc.x,loc.y)+.02,loc.y)
		animal.rotation.y=2.42+i*.63
		if data.get("wildlife",[]).size()==8: animal.resume(data.wildlife[i])
		animal.model.pose(world.field,0.,0.,false,false)
		wildlife.append(animal)
	player.position=world.point(0,0)+Vector3.UP*0.4
	player.rotation.y=-.203
	player.eye.rotation.x=-.068
	player.impact.connect(func(damage: float) -> void: vitals.hp-=damage)
	player.step.connect(func() -> void: sound.play("splash" if player.position.y<0.1 else "step",player.position))
	held_model=Equipment.new()
	player.eye.add_child(held_model)
	player.turned.connect(held_model.look_delta)
	torch=OmniLight3D.new()
	torch.light_color=Color("ffaf57")
	torch.omni_range=11
	torch.position=Vector3(.34,.065,-.75)
	torch.omni_attenuation=1.04
	torch.light_energy=2.8
	torch.visible=false
	player.eye.add_child(torch)
	if not data.is_empty():
		player.position=data.pos
		player.rotation.y=data.angles.x
		player.eye.rotation.x=data.angles.y
		bag.slots=data.slots
		bag.selected=data.selected
		var i := 0
		for stat: String in ["hp","hunger","water","stamina","temp"]:
			vitals.set(stat,data.stats[i])
			i+=1
		for d: Array in data.camp: camp.spawn(d)
		gather.damage=data.get("damage",{})
		gather.drops=data.drops
		for id: int in gather.drops:
			gather.serial=maxi(id,gather.serial)
			world.resource(id,gather.drops[id][0],gather.drops[id][1],1)
		sky.hour=data.time[0]
		sky.weather=data.time[1]
		sky.next=data.time[2]
		sky.rng.state=data.time[3]
	sky.tick(0,player.position,false)
	apply_settings()
	live=true
	autosave=0
	ui.focus_slot=0
	ui.timer=0
	set_mode("play")

func apply_settings() -> void:
	player.sensitivity=settings["Мышь"]*0.001
	player.bob=settings["Качание камеры"]
	player.eye.far=1260
	world.set_distance(settings["Дальность"])
	var quality := ["Низкая","Средняя","Высокая"].find(settings["Графика"])
	world.cover.set_quality(quality)
	world.water.quality=quality
	sky.sun.shadow_enabled=settings["Тени"]!="Выкл"
	sky.sun.directional_shadow_max_distance=115 if settings["Тени"]=="Высокие" else 58
	get_viewport().scaling_3d_scale={"Средняя":0.78,"Высокая":1.0,"Низкая":0.55}[settings["Графика"]]
	AudioServer.set_bus_volume_db(0,linear_to_db(settings["Звук"]/100.0))
	if DisplayServer.get_name()=="headless": return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings["VSync"] else DisplayServer.VSYNC_DISABLED)
	var win := get_window()
	win.mode=Window.MODE_FULLSCREEN if settings["Полный экран"] else Window.MODE_WINDOWED
	if not settings["Полный экран"]:
		var xy: PackedStringArray=settings["Разрешение"].split("×")
		win.size=Vector2i(int(xy[0]),int(xy[1]))

func save_game() -> bool:
	var v := vitals
	var creatures: Array[Array]=[]
	for animal in wildlife: creatures.append(animal.snapshot())
	var ok := store.write({"seed":key,"wildlife":creatures,"groves":world.extended,"pos":player.position,"angles":Vector2(player.rotation.y,player.eye.rotation.x),"stats":[v.hp,v.hunger,v.water,v.stamina,v.temp],"slots":bag.slots,"selected":bag.selected,"camp":camp.records.values(),"removed":world.removed,"damage":gather.damage,"drops":gather.drops,"time":[sky.hour,sky.weather,sky.next,sky.rng.state]})
	if ok: has_save=true
	notify("Экспедиция сохранена" if ok else "Ошибка записи")
	autosave=0
	return ok

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if not live or save_game(): shutdown()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="play" and player and not testing: set_mode("pause")

func notify(msg: String) -> void:
	ui.message=msg
	ui.timer=2.6

func set_mode(next: String) -> void:
	mode=next
	player.active=mode=="play"
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if player.active else Input.MOUSE_MODE_VISIBLE
	ui.drag=-1
	if not player.active:
		camp.select("")
		gather.cancel()
		player.jump_buffer=0.

func menu_rows() -> Dictionary:
	if mode=="pause": return {"resume":"Вернуться","save":"Сохранить","settings":"Настройки","home":"Сохранить и выйти в меню"}
	if mode=="dead": return {"new":"Новая игра","home":"Главное меню"}
	return {"new":"Новая игра","continue":"Продолжить","settings":"Настройки","exit":"Выйти"}

func action(id: String) -> void:
	match id:
		"new": start(randi_range(1,2147483646),{})
		"continue":
			var data := store.read()
			if not data.is_empty(): start(data.seed,data)
			else: notify("Не удалось прочесть сохранение")
		"exit": shutdown()
		"resume": set_mode("play")
		"settings":
			previous=mode
			set_mode("settings")
		"back": set_mode(previous if mode=="settings" else "play")
		"save": save_game()
		"home":
			if not live or save_game():
				live=false
				set_mode("menu")
		"use": use_item(ui.focus_slot)
		"drop": gather.drop(self,ui.focus_slot)
		_:
			if id.begins_with("make_"):
				var kind := id.substr(5)
				if mode=="craft":
					notify("Создано · "+bag.items[kind].title if bag.craft(kind) else "Нет материалов или места")
				else:
					set_mode("play")
					camp.select(kind)
			elif id.begins_with("opt_"):
				var opt := id.substr(4)
				var list: Array=options[opt]
				settings[opt]=list[(list.find(settings[opt])+1)%list.size()]
				apply_settings()
				var cfg := ConfigFile.new()
				for k: String in settings: cfg.set_value("game",k,settings[k])
				if not testing: cfg.save("user://prefs.cfg")

func use_item(i: int) -> void:
	var id: String=bag.slots[i].get("id","")
	if vitals.eat(id):
		if mode=="play": held_model.use_food=1.
		bag.take(i)
		sound.play("pickup",player.position)
	elif id in Bag.BUILD:
		set_mode("play")
		camp.select(id)
	elif mode=="bag":
		if i>=9: bag.move(i,bag.selected)
		else: bag.selected=i
		set_mode("play")
	else:
		gather.begin_swing(self)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int=e.physical_keycode if e.physical_keycode else e.keycode
		if k==KEY_ESCAPE:
			if mode=="play": set_mode("pause")
			elif mode not in ["menu","dead"]: action("back")
			return
		var tabs := {KEY_I:"bag",KEY_TAB:"bag",KEY_C:"craft",KEY_B:"build"}
		if tabs.has(k) and mode in ["play","bag","craft","build"]:
			set_mode("play" if mode==tabs[k] else tabs[k])
			return
		if mode!="play": return
		if k>=KEY_1 and k<=KEY_9: bag.selected=k-KEY_1
		if k==KEY_E:
			gather.aim(self)
			gather.collect(self,false)
		if k==KEY_F:
			gather.aim(self)
			camp.fuel(gather.target,self)
		if k==KEY_R: camp.turns=(camp.turns+1)%4
	if mode=="play" and e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			bag.selected=posmod(bag.selected+(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),9)
		if e.button_index==MOUSE_BUTTON_LEFT:
			if camp.choice!="": camp.place(self)
			else: use_item(bag.selected)
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if camp.choice!="": camp.select("")
			else: gather.collect(self,false)

func _physics_process(dt: float) -> void:
	if mode!="play": return
	var p := player.position
	world.soil.refresh()
	camp.tick(self,dt)
	for refuge: Node3D in get_tree().get_nodes_in_group("refuge"):
		if refuge.position.distance_to(p)<2: camp.sheltered=true
	for animal in wildlife: animal.tick(self,dt)
	sky.tick(dt,p,camp.sheltered)
	vitals.tick(dt,player.running,sky.air,camp.heat,camp.sheltered)
	player.can_run=not vitals.winded
	held_model.update_item(bag.held(),dt,player.view_offset)
	torch.visible=bag.held()=="torch"
	if torch.visible: torch.light_energy=2.82+.21*sin(Time.get_ticks_msec()*.021)
	sound.tick(self)
	if camp.choice=="":
		if Engine.get_physics_frames()%2==0: gather.aim(self)
		gather.tick(self,dt)
	else: gather.cancel()
	camp.preview(self)
	autosave+=dt
	if vitals.hp<=0:
		live=false
		set_mode("dead")
	elif autosave>90: save_game()

func shutdown() -> void:
	set_mode("menu")
	sound.stop_all()
	await get_tree().create_timer(0.4).timeout
	get_tree().quit()

func measure() -> void:
	start(731,{})
	for i in 90: await get_tree().process_frame
	var times := PackedInt64Array()
	var started := Time.get_ticks_usec()
	var last := started
	for i in 600:
		player.rotation.y=i*TAU/600.0
		player.eye.rotation.x=-0.08
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append(now-last)
		last=now
	times.sort()
	print("Valley 731 | ",get_window().size," | scale ",get_viewport().scaling_3d_scale," | 600 frames | %.2f FPS | p95 %.2f ms | p99 %.2f ms"%[600000000.0/(last-started),times[569]/1000.0,times[593]/1000.0])
	shutdown()
