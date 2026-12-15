extends RefCounted
var path := "user://expedition.dat"

func write(data: Dictionary) -> bool:
	var raw := var_to_bytes(data)
	var f := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f: return false
	f.store_32(1)
	f.store_pascal_string(raw.hex_encode().sha256_text())
	f.store_buffer(raw)
	f.close()
	if read_file(path+".tmp").is_empty(): return false
	if not read_file(path).is_empty():
		if DirAccess.rename_absolute(path,path+".bak")!=OK: return false
	return DirAccess.rename_absolute(path+".tmp",path)==OK

func read_file(file: String) -> Dictionary:
	if not FileAccess.file_exists(file): return {}
	var f := FileAccess.open(file,FileAccess.READ)
	if not f or f.get_length()<73 or f.get_length()>16000000: return {}
	if f.get_32()!=1 or f.get_32()!=64: return {}
	var checksum := f.get_buffer(64).get_string_from_ascii()
	var raw := f.get_buffer(f.get_length()-72)
	if checksum!=raw.hex_encode().sha256_text(): return {}
	var data: Variant=bytes_to_var(raw)
	if not data is Dictionary or not data.has_all(["seed","pos","angles","stats","slots","selected","camp","removed","drops","time"]): return {}
	if data.slots.size()!=24 or data.stats.size()!=5: return {}
	return data

func read() -> Dictionary:
	var data := read_file(path)
	return read_file(path+".bak") if data.is_empty() else data
