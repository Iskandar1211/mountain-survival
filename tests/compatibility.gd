extends SceneTree
## The 784-byte fixture was written by the archived Godot 0.2 project using
## start(731, {}), 7 berries, a stone axe, a lit fire and a shelter at 20:15.
const LEGACY := "res://tests/fixtures/legacy-0.2.dat"
var g := preload("res://scripts/core/main.gd").new()

func emit_payload(path: String,data: Dictionary,version: int) -> void:
	var raw := var_to_bytes(data)
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_32(version)
	file.store_pascal_string(raw.hex_encode().sha256_text())
	file.store_buffer(raw)
	file.close()

func _initialize() -> void:
	g.testing=true
	root.add_child(g)
	await process_frame
	var store := g.store
	store.path="user://migration-test-%d.dat"%Time.get_ticks_usec()
	store.legacy_path=LEGACY
	var digest := FileAccess.get_sha256(LEGACY)
	g.action("continue")
	assert(store.migrated and g.key==731 and not g.world.extended)
	assert(g.world.nodes.size()==3371 and g.bag.count("berry")==7 and g.bag.held()=="axe")
	assert(g.sky.hour==20.25 and g.camp.records.size()==2 and g.camp.records[1][3])
	assert(is_equal_approx(g.camp.records[1][4],g.vitals.B.initial_fuel))
	g.vitals.winded=true
	g.vitals.stamina=6.
	g.sky.tick(2.,g.player.position,false)
	g.gather.damage[4006]=2
	var front := g.sky.snapshot()
	var animals := g.wildlife[2].snapshot()
	assert(g.save_game() and g.save_game())
	assert(FileAccess.get_sha256(LEGACY)==digest)
	g.action("continue")
	assert(not store.migrated and not g.world.extended)
	assert(g.gather.damage[4006]==2 and g.sky.snapshot()==front)
	assert(g.vitals.winded and not g.player.can_run)
	assert(g.wildlife[2].snapshot()==animals)
	var loaded := store.read()
	var invalid := {"seed":"731","camp":[["fire"]],"stats":{},"slots":42,"selected":10,
		"wildlife":[42],"marker":Vector2(INF,0.),"drops":{10021:["missing",Vector3.ZERO]},
		"time":[25,91,0,0],"removed":{1:9},"day":-1,"pos":Vector3(NAN,1,0),"angles":true}
	for key: String in invalid:
		var bad := loaded.duplicate(true)
		bad[key]=invalid[key]
		assert(not store.schema.valid(bad,2),key)
	var bad_stack := loaded.duplicate(true)
	bad_stack.slots[0].n=200000
	emit_payload(store.path,bad_stack,2)
	assert(not store.read().is_empty() and store.recovered)
	emit_payload(store.path,loaded,9)
	assert(not store.read().is_empty() and store.recovered)
	assert(store.write(loaded) and not store.read().is_empty() and not store.recovered)
	for suffix: String in ["",".bak"]:
		assert(DirAccess.remove_absolute(store.path+suffix)==OK)
	loaded.day=3
	emit_payload(store.path+".tmp",loaded,2)
	assert(store.read().day==3 and store.recovered and not store.migrated)
	assert(DirAccess.remove_absolute(store.path+".tmp")==OK)
	assert(store.read().get("day",1)==1 and store.migrated)
	print("PASS actual v1 fixture, isolated migration to v2, wildlife, weather, fatigue, damage, corrupt fields, backup and first-write recovery")
	g.shutdown()
