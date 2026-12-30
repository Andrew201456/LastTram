extends RefCounted
# Per-run wave director. All timers advance on the same physics clock as player input.
const INTERVAL=9.
var pending=0
var rest=0.
var delay=0.
var title=0.
var alive=0
var round_size=0
var pressure=0.
var g: Node
var random=RandomNumberGenerator.new()
func reset(game):
	g=game
	random.randomize()
	pending=0
	rest=0.
	delay=0.
	title=0.
	alive=0
	pressure=0.
func restore(record):
	var state=record.siege
	pending=int(state[0])
	rest=state[1]
	delay=state[2]
	title=state[3]
	round_size=int(state[4])
	count()
func count():
	alive=0
	for z in g.crowd:
		if z.hp>0:alive+=1
func begin():
	g.wave+=1
	round_size=6+3*g.wave
	pending=round_size
	rest=0.
	delay=0.
	title=3.15
	g.play("wave",-5.,clampf(1.02-g.wave*.015,.78,1.))
	if g.wave>1:g.blast()
func location():
	# Sample the connected component around the player. Never spawn across a locked gate.
	var hero=g.hero.position
	var best=null
	var score=-INF
	for attempt in 20:
		var angle=random.randf_range(-PI,PI)
		var radius=random.randf_range(11.,20.)
		var dest=hero+Vector3(sin(angle),0,cos(angle))*radius
		var cell=g.street.nearcell(dest)
		var p=Vector3(cell.x,0,cell.y)
		var dist=p.distance_to(hero)
		if dist<9. or dist>23. or p.distance_to(dest)>4.4:continue
		if g.crowd.any(func(z):return z.hp>0 and z.position.distance_squared_to(p)<2.25):continue
		var route=g.street.path(p,hero)
		if route.size()<2 or route.size()>38:continue
		var hidden=g.line(g.eye.global_position,p+Vector3.UP*1.3,1)
		var rear=g.eye.global_basis.z.dot(hero.direction_to(p))
		var rating=random.randf()*3.-abs(dist-14.)*.13
		if hidden:rating+=3.
		if rear>-.48:rating+=1.8
		if rating>score:
			score=rating
			best=p
		if rating>5.:break
	return best
func tune(e):
	var n=maxi(0,g.wave-1)
	e.hp=roundi(e.hp*(1.+.112*n))
	e.pace*=1.+.95*(1.-exp(-.073*n))
	e.strength+=mini(23,n)
	e.alerted=true
	e.status="Hunt"
func tick(dt):
	count()
	title=maxf(0.,title-dt)
	pressure=lerpf(pressure,clampf(g.wave*.065+alive*.041,0.,1.) if rest<=0 else .03,dt*1.6)
	g.storm.volume_db=-17.+pressure*4.
	if rest>0:
		rest=maxf(0.,rest-dt)
		if rest>0:return
		begin()
		g.save()
	if pending>0:
		delay=maxf(0.,delay-dt)
		var limit=16 if g.files.opts.Graphics==0 else 24
		if delay<=0 and alive<limit:
			var spot=Vector3(-1.,0.,1.) if g.counter==0 and g.wave==1 and g.hero.position.distance_to(Vector3(0,0,14.1))<.25 else location()
			if spot==null:
				delay=.18
				return
			g.spawn(spot,true)
			alive+=1
			pending-=1
			delay=maxf(.27,1.14-.067*g.wave)*random.randf_range(.8,1.17)
	elif alive==0:
		rest=INTERVAL
		title=0.
		g.play("clang",-7.,.85)
		g.arms.pockets[0]=mini(999,g.arms.pockets[0]+45+g.wave*10)
		g.arms.pockets[1]=mini(999,g.arms.pockets[1]+14+g.wave*3)
		g.arms.pockets[2]=mini(999,g.arms.pockets[2]+6+g.wave)
		g.bandages=mini(30,g.bandages+1)
		g.message("Area clear     /     Ammunition replenished     +1 bandage")
		g.save()
