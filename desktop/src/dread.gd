extends RefCounted
# Environmental cues never change the wave clock, hit probability or spawns.
var rng=RandomNumberGenerator.new()
var wait=4.
var follow=0.
var previous=-1
var source=Vector3.ZERO
var level=0.
var dip=0.
var dim=0.
var last_power=-1.
func reset(g):
	wait=3.4
	previous=-1
	follow=0.
	level=0.
	dip=0.
	dim=0.
	restore(g)
func restore(g):
	if last_power>=0.:
		g.beam.light_energy=g.files.opts["Lamp power"]*.92
		last_power=-1.
	g.edge.material.set_shader_parameter("dread",0.)
func menu(g,dt):
	var amount=g.files.opts.Intensity*.01
	if amount<=0.:return
	wait-=dt
	if wait>0.:return
	wait=rng.randf_range(4.5,9.5)
	var z=g.stage[rng.randi_range(0,5)]
	g.noise("voice"+str(rng.randi_range(0,4)),z.position+Vector3.UP*1.54,-18.+6.*amount,rng.randf_range(.68,.88),z)
func tick(g,dt):
	var amount=g.files.opts.Intensity*.01
	if amount<=0.:
		if level>0. or last_power>=0. or dip>0.:reset(g)
		return
	var near=null
	var best=64.
	for z in g.crowd:
		if z.hp<=0:continue
		var distance=z.position.distance_squared_to(g.hero.position)
		if distance<best:
			near=z
			best=distance
	var behind=near!=null and g.eye.global_basis.z.dot(near.position-g.hero.position)>.35
	var close=1.-smoothstep(1.2,7.8,sqrt(best))
	var pressure=close*(1. if behind else .67)+.25*g.pain
	level=move_toward(level,clampf(pressure*amount,.0,1.),dt*(2.3 if pressure*amount>level else .34))
	g.edge.material.set_shader_parameter("dread",level)
	dip=maxf(.0,dip-dt)
	dim=maxf(.0,dim-dt)
	if dim>0. and g.beam.visible and g.files.opts.Lightning:
		last_power=g.files.opts["Lamp power"]*.92
		g.beam.light_energy=last_power*(1.-.72*amount*sin(PI*dim/.42))
	elif last_power>=0.:
		g.beam.light_energy=g.files.opts["Lamp power"]*.92
		last_power=-1.
	if dip>0.:g.storm.volume_db-=sin(PI*dip/2.6)*9.*amount
	if follow>0.:
		follow-=dt
		if follow<=0.:g.noise("step"+str(rng.randi_range(0,5)),source+Vector3(.32,0,-.35),-13.,.84)
	wait-=dt*(.52+amount+float(behind)*.41)
	if wait>0. or g.arms.shot_age<.55:return
	wait=rng.randf_range(6.7,12.2)
	dip=2.6
	var cue=2 if behind and previous!=2 else rng.randi_range(0,1)
	if cue==previous:cue=1-cue
	previous=cue
	if cue==2:
		near.call_out(rng.randi_range(0,4),-12.+amount*5.,rng.randf_range(.66,.83))
		dim=.42
	elif cue==0:
		source=g.hero.to_global(Vector3(rng.randf_range(-1.6,1.6),.04,3.8))
		g.noise("step"+str(rng.randi_range(0,5)),source,-15.,.73)
		follow=.43
	else:
		var far=g.hero.to_global(Vector3(rng.randf_range(-6.,6.),1.8,-10.))
		g.noise("voice"+str(rng.randi_range(0,4)),far,-8.+4.*amount,rng.randf_range(.73,.97))
