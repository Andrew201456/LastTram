extends SceneTree
func _initialize():call_deferred("go")
func go():
	seed(819)
	var mix=load("res://src/weapon_mix.gd").new()
	root.add_child(mix)
	mix.setup({})
	var limit=AudioEffectHardLimiter.new()
	limit.ceiling_db=-1.2
	AudioServer.add_bus_effect(0,limit)
	AudioServer.set_bus_volume_db(0,linear_to_db(.679))
	var capture=AudioEffectCapture.new()
	capture.buffer_length=11.
	AudioServer.add_bus_effect(0,capture)
	var mechanism=AudioStreamPlayer.new()
	root.add_child(mechanism)
	mechanism.bus="Weapons"
	mechanism.max_polyphony=2
	var back=load("res://fx/rack.wav")
	var close=load("res://fx/action.wav")
	await create_timer(.11).timeout
	capture.clear_buffer()
	var rate=AudioServer.get_mix_rate()
	for k in 6:
		for phase in [0,20,29]:
			while capture.get_frames_available()<rate*.87*(k+phase/34.):await process_frame
			if phase==0:
				print("PULSE ",capture.get_frames_available())
				mix.fire(true,k>=3,2)
			else:
				mechanism.stream=back if phase==20 else close
				mechanism.volume_db=-6. if phase==20 else -7.
				mechanism.pitch_scale=.96 if phase==20 else 1.
				mechanism.play()
	while capture.get_frames_available()<rate*5.45:await process_frame
	var n=capture.get_frames_available()
	var d=capture.get_buffer(n)
	var file=FileAccess.open(OS.get_environment("SAMPLES"),FileAccess.WRITE)
	file.store_buffer(d.to_byte_array())
	print("MIX rate=",rate," frames=",n," dropped=",capture.get_discarded_frames())
	file.close()
	AudioServer.remove_bus_effect(0,1)
	quit()
