extends Node
@export_range(-24.,0.) var bus_db=-4.
@export_range(-12.,-1.) var ceiling=-2.5
@export_range(1,12) var polyphony=6
@export var pitch_ratio=1.038
@export var variation_db=.85
@export var crack_db=-5.
@export var thump_db=-6.
@export var click_db=-10.
@export var tail_db=-14.
var voices={}
var bus=-1
func setup(sfx):
	bus=AudioServer.get_bus_index("Weapons")
	if bus<0:
		AudioServer.add_bus()
		bus=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"Weapons")
		var limit=AudioEffectHardLimiter.new()
		limit.ceiling_db=ceiling
		limit.release=.065
		AudioServer.add_bus_effect(bus,limit)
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
func fire(heavy,inside):
	for id in voices:
		var p=voices[id]
		p.pitch_scale=(.82 if heavy else 1.) if id!="bolt" else 1.
		match id:
			"crack":p.volume_db=crack_db
			"thump":p.volume_db=thump_db+(2. if heavy else 0.)
			"bolt":p.volume_db=click_db
			"street":p.volume_db=tail_db+(-4. if inside else 0.)
		p.play()
