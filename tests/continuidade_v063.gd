extends SceneTree
## Captura PCM em memória do driver Dummy. Sem microfone, sons externos ou amostras pessoais.
var errors:=0
var checks:=0
var finishes:=0
func _init()->void:
	run.call_deferred()
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:errors+=1
	print("OK " if ok else "FALHA ",what)
func run()->void:
	Settings.extra_voice=false
	Settings.voice=Settings.STEPS
	Settings.music=Settings.STEPS
	var audio:=GameAudio.new()
	audio.folders.clear()
	root.add_child(audio)
	audio.folders.clear()
	var cap:=AudioEffectCapture.new()
	cap.buffer_length=3.
	var bus:=AudioServer.get_bus_index("Vozes")
	AudioServer.add_bus_effect(bus,cap)
	var voice:AudioStreamPlayer=audio.speakers.dupla
	voice.finished.connect(func():finishes+=1)
	for key in ["area1_carrossel","bosque_ponte"]:
		audio.play_music(key)
		await create_timer(.98).timeout
		var track:=audio.music
		var before:=track.get_playback_position()
		paused=true
		await create_timer(.2).timeout
		paused=false
		await create_timer(.19).timeout
		var after:=track.get_playback_position()
		check(track==audio.music and audio.music.playing and not audio.old.playing and after>before and after-before<1.,"T10.1E %s %.3f -> %.3f"%[key,before,after])
	var n:=0
	for line in ["Cadê?","Aqui!","SUSTO","...","Pronto"]:
		cap.clear_buffer()
		audio.react("ISIS",line)
		var clip:=voice.stream
		if clip==null:
			check(false,"sem sinal "+line)
			continue
		var duration:=clip.get_length()
		var start:=Time.get_ticks_usec()
		while voice.playing and Time.get_ticks_usec()-start<2000000:
			# Nova reação durante uma frase não deve cortar o trecho em curso.
			audio.react("MARIA FLOR","Au!")
			await process_frame
		var elapsed:=(Time.get_ticks_usec()-start)/1e6
		await create_timer(.09).timeout
		var data:=cap.get_buffer(cap.get_frames_available())
		var first:=-1
		var final:=-1
		var peak:=0.
		for i in data.size():
			var v:=maxf(absf(data[i].x),absf(data[i].y))
			peak=maxf(peak,v)
			if v>.00001:
				if first<0:first=i
				final=i
		var signal_time:=float(final-first)/AudioServer.get_mix_rate()
		check(finishes==n+1 and voice.stream==clip and elapsed>=duration-.07 and signal_time>=duration-.12 and peak>0 and peak<1 and cap.get_discarded_frames()==0,"T10.4A %s dur=%.3f ativo=%.3f motor=%.3f pico=%.4f fim=%d"%[clip.resource_path.get_file(),duration,signal_time,elapsed,peak,finishes])
		n+=1
		await create_timer(.21).timeout
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	audio.queue_free()
	await process_frame
	await create_timer(.4).timeout
	print("MIX63 ",checks," erros ",errors)
	quit(int(errors>0))
