extends SceneTree
const Library = preload("res://scripts/audio/library.gd")

func _initialize() -> void:
	var samples := 0
	for id: String in Library.all():
		var stream := load(Library.path(id)) as AudioStreamWAV
		assert(stream and stream.mix_rate==Library.RATE and not stream.stereo)
		var pcm := stream.data
		var n := pcm.size()>>1
		var energy := 0.
		var peak := 0.
		var diff := 0.
		var last := pcm.decode_s16(0)/32768.
		for j in n:
			var now := pcm.decode_s16(2*j)/32768.
			peak=maxf(absf(now),peak)
			energy+=now*now
			diff+=(now-last)*(now-last)
			last=now
		var rms_db := linear_to_db(sqrt(energy/n))
		assert(peak>.48 and peak<.85 and rms_db> -46. and rms_db< -3.,id)
		if Library.LOOPS.has(id):
			assert(stream.loop_end==n and stream.loop_mode==AudioStreamWAV.LOOP_FORWARD)
			var delta := absf(pcm.decode_s16(0)/32768.-last)
			var step := sqrt(diff/n)
			print("%s rms %.2f dB  seam %.4f, mean step %.4f"%[id,rms_db,delta,step])
			assert(delta<step*4.0)
		else: assert(stream.loop_mode==AudioStreamWAV.LOOP_DISABLED)
		samples+=n
	print("PASS %d audio clips, %.2f seconds, peak and loop boundaries"%[Library.all().size(),samples/float(Library.RATE)])
	quit()
