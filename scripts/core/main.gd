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
var rest := preload("res://scripts/survival/rest.gd").new()
var bag: Bag
const Bearing = preload("res://scripts/world/bearing.gd")
var bearing := Bearing.new()
var panorama_time := 0.
var vista := Vector3.ZERO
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
var options := {
	"Разрешение":["1280×720","1440×900","1920×1080","2048×1280"],
	"Полный экран":[false,true],"Графика":["Высокая","Средняя","Низкая"],
	"Тени":["Средние","Выкл","Высокие"],"Дальность":[390,260,180],"VSync":[true,false],
	"Звук":[80,90,100,0,10,20,30,40,50,60,70],"Мышь":[2.0,2.5,3.0,4.0,1.0,1.5],
	"Поле зрения":[68,72,76,82,88,60,64],"Качание камеры":[true,false],
	"Подсказки":[true,false],"FPS":[false,true]}
var settings: Dictionary={}
var live := false
var benchmark := OS.get_cmdline_user_args().has("--benchmark-valley")
var trail := OS.get_cmdline_user_args().has("--benchmark-trail")
var testing := trail or benchmark or OS.get_cmdline_user_args().has("--test")

func _ready() -> void:
	if testing:
		store.path="user://test-slot-03.dat"
		store.legacy_path=""
	has_save=not store.read().is_empty()
	var cfg := ConfigFile.new()
	if not testing and FileAccess.file_exists("user://prefs.cfg"): cfg.load("user://prefs.cfg")
	for opt: String in options:
		var val: Variant=cfg.get_value("game",opt,options[opt][0])
		settings[opt]=val if val in options[opt] else options[opt][0]
	add_child(sound)
	start(731,{})
	live=false
	panorama()
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.g=self
	get_tree().auto_accept_quit=false
	if benchmark: measure.call_deferred()
	elif trail: run_trail.call_deferred()

func run_trail() -> void:
	var test := preload("res://scripts/core/trail_benchmark.gd").new()
	await test.run(self)

func panorama() -> void:
	live=false
	set_mode("menu")
	panorama_time=0.
	vista=world.point(4,6)+Vector3.UP*6.27
	held_model.visible=false
	torch.visible=false
	sky.hour=15.42
	sky.weather=0
	sky.next=90
	sky.tick(0.,vista,false)
	_process(0.)

func _process(dt: float) -> void:
	if mode!="menu" and not (mode=="settings" and previous=="menu"): return
	panorama_time+=dt
	player.position=vista+Vector3(1.83*sin(panorama_time*.062),.17*sin(panorama_time*.09),0.)
	player.rotation.y=-.026+.036*sin(panorama_time*.052)
	player.eye.rotation=Vector3(-.067+.009*sin(panorama_time*.079),0,0)
	player.eye.position=Vector3.UP*1.61
	player.eye.fov=67.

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
	bearing=Bearing.new()
	bearing.restore(data)
	vitals=Life.new()
	bag=Bag.new()
	for node: Node in [world,player,camp,sky]: add_child(node)
	world.generate(key,data.get("removed",{}),data.get("groves",data.is_empty()))
	camp.soil=world.soil
	world.sites.restore(data)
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
	player.eye.rotation.x=-.101
	player.impact.connect(func(damage: float) -> void: vitals.hp-=damage)
	player.step.connect(footstep)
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
		vitals.winded=data.get("winded",vitals.stamina<1.)
		player.can_run=not vitals.winded
		for d: Array in data.camp: camp.spawn(d)
		gather.damage=data.get("damage",{})
		gather.drops=data.drops
		for id: int in gather.drops:
			gather.serial=maxi(id,gather.serial)
			world.resource(id,gather.drops[id][0],gather.drops[id][1],1)
		sky.day=data.get("day",1)
		sky.hour=data.time[0]
		sky.weather=data.time[1]
		sky.next=data.time[2]
		sky.rng.state=data.time[3]
	bearing.update(self)
	camp.tick(self)
	sky.tick(0,player.position,camp.sheltered)
	if data.has("front"): sky.restore(data.front)
	apply_settings()
	player.eye.fov=player.rest_fov
	live=true
	autosave=0
	ui.hud=preload("res://scripts/ui/hud.gd").new()
	ui.pack.recipe="axe"
	ui.hidden_hud=false
	ui.focus_slot=0
	ui.timer=0
	set_mode("play")

func footstep() -> void:
	sound.step(self)
	if player.position.y<.08: world.water.splash(player.position)

func apply_settings() -> void:
	player.sensitivity=settings["Мышь"]*0.001
	player.bob=settings["Качание камеры"]
	player.rest_fov=settings["Поле зрения"]
	player.eye.far=1260
	world.set_distance(settings["Дальность"])
	var quality := ["Низкая","Средняя","Высокая"].find(settings["Графика"])
	world.cover.set_quality(quality)
	world.water.quality=quality
	world.airspace.banks.visible=quality>0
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
	var data := {
		"seed":key, "groves":world.extended, "day":sky.day,
		"front":sky.snapshot(), "winded":v.winded,
		"pos":player.position, "angles":Vector2(player.rotation.y,player.eye.rotation.x),
		"stats":[v.hp,v.hunger,v.water,v.stamina,v.temp],
		"slots":bag.slots, "selected":bag.selected,
		"camp":camp.records.values(), "removed":world.removed,
		"damage":gather.damage, "drops":gather.drops, "wildlife":creatures,
		"discovered":world.sites.discovered, "searched":world.sites.searched,
		"time":[sky.hour,sky.weather,sky.next,sky.rng.state]
	}
	if bearing.marked: data.marker=bearing.pin
	var ok := store.write(data)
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
	ui.change(mode)
	sound.pause(mode!="play")
	if not player.active:
		camp.select("")
		gather.cancel()
		player.jump_buffer=0.

func menu_rows() -> Dictionary:
	if mode=="pause": return {"resume":"Вернуться","save":"Сохранить","settings":"Настройки","help":"Управление","home":"Сохранить и выйти в меню"}
	if mode=="dead": return {"new":"Новая игра","home":"Главное меню"}
	return {"new":"Новая игра","continue":"Продолжить","settings":"Настройки","exit":"Выйти"}

func action(id: String) -> void:
	match id:
		"new":
			previous=mode
			ui.expedition.choose(randi_range(1,2147483646))
			set_mode("setup")
		"depart":
			if ui.expedition.valid(): start(ui.expedition.digits.to_int(),{})
		"continue":
			var data := store.read()
			if not data.is_empty():
				start(data.seed,data)
				if store.recovered: notify("Экспедиция восстановлена из копии")
				elif store.migrated: notify("Экспедиция 0.2 перенесена · старый слот сохранён")
			else:
				panorama()
				has_save=false
				notify("Не удалось прочесть сохранение")
		"exit": shutdown()
		"resume": set_mode("play")
		"nap","dawn": rest.begin(self,id=="dawn")
		"settings","help":
			previous=mode
			set_mode(id)
		"back": set_mode(previous if mode in ["settings","help","setup"] else "play")
		"save": save_game()
		"home":
			if not live or save_game():
				panorama()
				ui.timer=0.
		"use": use_item(ui.focus_slot)
		"drop": gather.drop(self,ui.focus_slot)
		_:
			if id.begins_with("make_"):
				var kind := id.substr(5)
				if not bag.recipes.has(kind): return
				if mode=="craft":
					if bag.craft(kind):
						notify("Создано · "+bag.items[kind].title)
						sound.play("craft",player.position)
					else: notify("Нет материалов или места")
				elif mode=="build" and kind in Bag.BUILD:
					if bag.count(kind)==0 and not bag.craft(kind):
						notify("Нет материалов или места")
						return
					set_mode("play")
					camp.select(kind)
			elif id.begins_with("opt_") or id.begins_with("prev_"):
				var sign_step := -1 if id.begins_with("prev_") else 1
				var opt := id.substr(5 if sign_step<0 else 4)
				var list: Array=options[opt]
				settings[opt]=list[posmod(list.find(settings[opt])+sign_step,list.size())]
				apply_settings()
				var cfg := ConfigFile.new()
				for k: String in settings: cfg.set_value("game",k,settings[k])
				if not testing: cfg.save("user://prefs.cfg")

func use_item(i: int) -> void:
	var id: String=bag.slots[i].get("id","")
	if vitals.eat(id):
		if mode=="play": held_model.use_food=1.
		bag.take(i)
		sound.play("drink" if id=="water" else "eat",player.position)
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
		if mode=="loading": return
		if mode=="sleep":
			if k==KEY_ESCAPE: rest.wake(self,"Вы проснулись")
			return
		if ui.navigation(k): return
		if k==KEY_F1 and mode in ["play","pause","help"]:
			action("back" if mode=="help" else "help")
			return
		if k==KEY_ESCAPE:
			if mode=="play" and camp.choice!="": camp.select("")
			elif mode=="play": set_mode("pause")
			elif mode not in ["menu","dead"]: action("back")
			return
		var tabs := {KEY_I:"bag",KEY_TAB:"bag",KEY_C:"craft",KEY_B:"build",KEY_M:"map"}
		if tabs.has(k) and mode in ["play","bag","craft","build","map"]:
			set_mode("play" if mode==tabs[k] else tabs[k])
			return
		if mode!="play": return
		if k==KEY_T:
			rest.open(self)
			return
		if k==KEY_H: ui.hidden_hud=not ui.hidden_hud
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
			var step := 1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			if camp.choice!="": camp.adjust(-step)
			else: bag.selected=posmod(bag.selected+step,9)
		if e.button_index==MOUSE_BUTTON_LEFT:
			if camp.choice!="": camp.place(self)
			else: use_item(bag.selected)
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if camp.choice!="": camp.select("")
			else: gather.collect(self,false)

func _physics_process(dt: float) -> void:
	if mode=="sleep":
		rest.tick(self,dt)
		return
	if mode!="play": return
	var p := player.position
	world.airspace.birds.visible=sky.daylight>.12 and sky.weather not in [3,6]
	world.soil.refresh()
	world.water.advance(dt)
	camp.tick(self,dt)
	world.sites.visit(self)
	bearing.update(self)
	for animal in wildlife: animal.tick(self,dt)
	sky.tick(dt,p,camp.sheltered)
	vitals.tick(dt,player.running,sky.air,camp.heat,camp.sheltered)
	player.can_run=not vitals.winded
	held_model.update_item(bag.held(),dt,player.view_offset)
	torch.visible=bag.held()=="torch"
	if torch.visible: torch.light_energy=2.82+.21*sin(Time.get_ticks_msec()*.021)
	sound.tick(self,dt)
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
