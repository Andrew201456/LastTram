extends Node
@export_range(-24.,0.) var bus_db=-.5
@export_range(-12.,-1.) var ceiling=-2.
@export_range(1,12) var polyphony=6
@export var pitch_ratio=1.038
@export var variation_db=.85
@export var crack_db=-5.
@export var thump_db=-5.4
@export var click_db=-8.5
@export var tail_db=-14.
@export var interior_wet=.23
@export var outdoor_wet=.068
var reflections=AudioEffectReverb.new()
var voices={}
var bus=-1
func setup(_sfx):
	bus=AudioServer.get_bus_index("Weapons")
	if bus<0:
		AudioServer.add_bus()
		bus=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"Weapons")
		reflections.dry=1.
		reflections.damping=.63
		AudioServer.add_bus_effect(bus,reflections)
		var limit=AudioEffectHardLimiter.new()
		limit.ceiling_db=ceiling
		limit.release=.065
		AudioServer.add_bus_effect(bus,limit)
	else:
		reflections=AudioServer.get_bus_effect(bus,0)
	AudioServer.set_bus_volume_db(bus,bus_db)
	for id in ["crack","thump","bolt","street"]:
		var p=AudioStreamPlayer.new()
		p.name=id
		p.bus="Weapons"
		p.max_polyphony=polyphony
		var rng=AudioStreamRandomizer.new()
		rng.add_stream(0,load("res://fx/vm_"+id+".wav"))
		rng.random_pitch=pitch_ratio
		rng.random_volume_offset_db=variation_db
		p.stream=rng
		add_child(p)
		voices[id]=p
	prepare_shotgun()
func fire(heavy,inside,slot=0):
	reflections.predelay_msec=19. if inside else 68.
	reflections.room_size=.43 if inside else .78
	reflections.wet=interior_wet if inside else outdoor_wet
	if heavy or slot==2:
		fire_shotgun(inside)
		return
	for id in voices:
		var p=voices[id]
		p.pitch_scale=[1.,1.16,.82,1.065][slot] if id!="bolt" else 1.
		match id:
			"crack":p.volume_db=crack_db
			"thump":p.volume_db=thump_db
			"bolt":p.volume_db=click_db
			"street":p.volume_db=tail_db+(-4. if inside else 0.)
		p.play()

# Only the pump uses this stereo pressure pulse and separate street returns.
# Eject and close events remain on the original animation timeline.
@export_group("Pump shotgun")
@export_range(-8.,4.) var shotgun_db=-.85
@export_range(-20.,-3.) var street_return_db=-9.5
@export_range(-20.,-3.) var enclosed_return_db=-14.
var report=AudioStreamPlayer.new()
var slap=AudioStreamPlayer.new()
func prepare_shotgun():
	report.stream=preload("res://fx/sg_report.wav")
	slap.stream=preload("res://fx/sg_return.wav")
	for layer in [report,slap]:
		layer.bus="Weapons"
		layer.max_polyphony=2
		add_child(layer)
func fire_shotgun(inside):
	var pitch=randf_range(.968,1.016)
	report.pitch_scale=pitch
	slap.pitch_scale=pitch*(1.12 if inside else .98)
	report.volume_db=shotgun_db+randf_range(-.24,.24)
	slap.volume_db=enclosed_return_db if inside else street_return_db
	report.play()
	slap.play()
	voices.bolt.pitch_scale=.88
	voices.bolt.volume_db=-12.5
	voices.bolt.play()
