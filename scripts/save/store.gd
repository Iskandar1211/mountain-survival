extends RefCounted
const VERSION := 2
const CURRENT := "user://expedition-v2.dat"
const LEGACY := "user://expedition.dat"
const LIMIT := 16000000
var path := CURRENT
var legacy_path := LEGACY
var recovered := false
var migrated := false
var schema := preload("res://scripts/save/schema.gd").new()

func write(data: Dictionary) -> bool:
	if not schema.valid(data,VERSION): return false
	var raw := var_to_bytes(data)
	if raw.size()+72>LIMIT: return false
	var tmp := path+".tmp"
	var f := FileAccess.open(tmp,FileAccess.WRITE)
	if not f: return false
	f.store_32(VERSION)
	f.store_pascal_string(raw.hex_encode().sha256_text())
	f.store_buffer(raw)
	f.flush()
	var ok := f.get_error()==OK
	f.close()
	if not ok or read_file(tmp).is_empty(): return false
	# Preserve a valid fallback even if a previous write was interrupted.
	if not read_file(path).is_empty():
		if DirAccess.rename_absolute(path,path+".bak")!=OK: return false
	return DirAccess.rename_absolute(tmp,path)==OK

func read_file(file: String) -> Dictionary:
	if not FileAccess.file_exists(file): return {}
	var f := FileAccess.open(file,FileAccess.READ)
	if not f or f.get_length()<73 or f.get_length()>LIMIT: return {}
	var version := f.get_32()
	if version not in [1,VERSION] or f.get_32()!=64: return {}
	var checksum := f.get_buffer(64).get_string_from_ascii()
	var raw := f.get_buffer(f.get_length()-72)
	if checksum!=raw.hex_encode().sha256_text(): return {}
	var data: Variant=bytes_to_var(raw)
	return data if schema.valid(data,version) else {}

func read() -> Dictionary:
	recovered=false
	migrated=false
	var base := path
	var fresh := not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak")
	# A crash can leave a fully flushed first save before the first rename.
	# Prefer that newer expedition over a read-only legacy slot.
	if fresh:
		var pending := read_file(path+".tmp")
		if not pending.is_empty():
			recovered=true
			return pending
	if fresh and legacy_path!="" and (path==CURRENT or legacy_path!=LEGACY):
		base=legacy_path
		migrated=true
	var data := read_file(base)
	if data.is_empty():
		data=read_file(base+".bak")
		recovered=not data.is_empty()
	if data.is_empty() and base==path:
		data=read_file(path+".tmp")
		recovered=not data.is_empty()
	migrated=migrated and not data.is_empty()
	return data
