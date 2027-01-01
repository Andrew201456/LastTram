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
func fire(heavy,inside,slot=0):
	reflections.predelay_msec=19. if inside else 68.
	reflections.room_size=.43 if inside else .78
	reflections.wet=interior_wet if inside else outdoor_wet
	for id in voices:
		var p=voices[id]
		p.pitch_scale=[1.,1.16,.82,1.065][2 if heavy else slot] if id!="bolt" else 1.
		match id:
			"crack":p.volume_db=crack_db
			"thump":p.volume_db=thump_db+(2. if heavy else 0.)
			"bolt":p.volume_db=click_db
			"street":p.volume_db=tail_db+(-4. if inside else 0.)
		p.play()
