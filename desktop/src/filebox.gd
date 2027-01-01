extends RefCounted
const SAVE="user://survival07.json"
const PREF="user://options.json"
const BINDS={"Forward":KEY_W,"Reverse":KEY_S,"Strafe left":KEY_A,"Strafe right":KEY_D,"Sprint":KEY_SHIFT,"Crouch":KEY_CTRL,"Jump":KEY_SPACE,"Fire":-1,"Aim":-2,"Reload":KEY_R,"Rifle":KEY_1,"Pistol":KEY_2,"Strike":KEY_V,"Lamp":KEY_F,"Interact":KEY_E,"Bandage":KEY_H,"Map":KEY_M,"Inspect":KEY_I,"Shotgun":KEY_3,"Carbine":KEY_4}
const RANGE={"Sensitivity":[1,12],"Audio":[0,10],"Graphics":[0,5],"Lamp power":[1,9],"Lightning":[0,1],"Camera sway":[0,1],"Fullscreen":[0,1],"FOV":[60,95],"Resolution":[0,3],"Lighting":[0,2],"Anti-aliasing":[0,3],"Gore":[0,2],"Intensity":[0,100]}
var commands=BINDS.duplicate()
var opts={"Sensitivity":5,"Audio":7,"Graphics":2,"Lamp power":5,"Lightning":1,"Camera sway":1,"Fullscreen":0 if OS.has_feature("web") else 1,"FOV":72,"Resolution":0,"Lighting":2,"Anti-aliasing":1,"Gore":1,"Intensity":65}
func fetch(path):
	if !FileAccess.file_exists(path):return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if !f or f.get_length()>96000:return {}
	var parser=JSON.new()
	if parser.parse(f.get_as_text()) or !(parser.data is Dictionary):return {}
	return parser.data
func put(path,obj):
	var f=FileAccess.open(path+".new",FileAccess.WRITE)
	if !f:return false
	f.store_string(JSON.stringify(obj))
	f.flush()
	if f.get_error()!=OK:return false
	f.close()
	if fetch(path+".new").is_empty():return false
	if FileAccess.file_exists(path):
		if DirAccess.rename_absolute(path,path+".prev")!=OK:return false
	return DirAccess.rename_absolute(path+".new",path)==OK
func between(v,x,y):
	return (v is float or v is int) and is_finite(v) and v>=x and v<=y
func preferences():
	if "GTX 970" in RenderingServer.get_video_adapter_name():opts.Graphics=5
	var d=fetch(PREF)
	if d.get("settings") is Dictionary:
		for key in opts:
			var v=d.settings.get(key)
			if between(v,RANGE[key][0],RANGE[key][1]):opts[key]=int(v)
	if d.get("shortcuts") is Dictionary:
		var changed={}
		for key in commands:
			var v=d.shortcuts.get(key)
			if key in ["Shotgun","Carbine"] and v==null:
				for fallback in [BINDS[key],KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_Q,KEY_T,KEY_Y,KEY_U,KEY_O,KEY_P,KEY_Z,KEY_X,KEY_C,KEY_B,KEY_N,KEY_G,KEY_J,KEY_K,KEY_L]:
					if !changed.values().has(fallback):
						v=fallback
						break
			if key=="Inspect" and v==null:
				for fallback in [KEY_I,KEY_O,KEY_J,KEY_B,KEY_U,KEY_K,KEY_P,KEY_N,KEY_Y,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_F6,KEY_F7,KEY_F9]:
					if !changed.values().has(fallback):
						v=fallback
						break
			if !between(v,-9,50000000) or int(v) in [0,KEY_ESCAPE,KEY_F8] or int(v) in changed.values():return
			changed[key]=int(v)
		commands=changed
func remember():
	return put(PREF,{"settings":opts,"shortcuts":commands})
func record(g):
	var foes=[]
	for e in g.crowd:
		if e.hp>0:foes.append([e.position.x,e.position.z,e.serial,e.hp,int(e.alerted or e.status=="Hunt")])
	return {"version":2,"ankle":g.trap.save(),"siege":[g.siege.pending,g.siege.rest,g.siege.delay,g.siege.title,g.siege.round_size],"player":[g.hero.position.x,g.hero.position.z,wrapf(g.yaw,-PI,PI),g.pitch,g.life,g.bandages,g.charge,int(g.beam.visible)],"weapon":[g.arms.slot,g.arms.loaded[0],g.arms.loaded[1],g.arms.pockets[0],g.arms.pockets[1]],"carbine":[g.arms.loaded[3],g.arms.pockets[3]],"shotgun":[g.arms.loaded[2],g.arms.pockets[2]],"mission":[g.remaining,g.wave,g.kills,g.minutes,g.counter],"events":g.done.duplicate(),"injured":g.crowd.filter(func(z):return z.hp>0).map(func(z):return z.injured),"loss":g.crowd.filter(func(z):return z.hp>0).map(func(z):return z.sections.detached),"crowd":foes}
func values(row,edges):
	if !(row is Array) or row.size()!=edges.size():return false
	for i in row.size():
		if !between(row[i],edges[i][0],edges[i][1]):return false
	return true
func valid(g,d):
	if !between(d.get("version"),2,2):return false
	if !values(d.get("player"),[[-35,35],[-75,19],[-3.15,3.15],[-1.48,1.48],[1,100],[0,30],[0,100],[0,1]]):return false
	if abs(d.player[0])>12.74 and abs(d.player[1]+12.)>6.:return false
	if d.has("carbine") and !values(d.carbine,[[0,30],[0,999]]):return false
	if d.has("shotgun") and !values(d.shotgun,[[0,6],[0,999]]):return false
	if !values(d.get("weapon"),[[0,3 if d.has("carbine") else (2 if d.has("shotgun") else 1)],[0,30],[0,14],[0,999],[0,999]]):return false
	if !values(d.get("mission"),[[0,48],[1,100000],[0,1e11],[0,1e11],[0,1e11]]):return false
	if !(d.get("events") is Array and d.get("crowd") is Array) or d.crowd.size()>140:return false
	if !values(d.get("siege"),[[0,300006],[0,9],[0,2],[0,3.2],[9,300006]]):return false
	if d.siege[4]!=6+3*d.mission[1] or d.siege[0]+d.crowd.size()>d.siege[4]:return false
	if d.siege[1]>0 and (d.siege[0]>0 or !d.crowd.is_empty()):return false
	for key in d.events:
		if !(key is String) or !g.street.points.has(key):return false
	if "switch" in d.events and !("east" in d.events and "west" in d.events):return false
	if "call" in d.events and "switch" not in d.events:return false
	if d.mission[0]>0 and "call" not in d.events:return false
	if d.has("ankle"):
		if !values(d.ankle,[[0,3],[-42,42],[-84,26],[0,100]]):return false
		if d.ankle[0] not in [0,2,3] or (d.ankle[0]!=3 and d.ankle[3]<=0.):return false
	if d.has("loss"):
		if !(d.loss is Array) or d.loss.size()!=d.crowd.size():return false
		for bits in d.loss:
			if !between(bits,0,60) or int(bits)%4!=0:return false
	if d.has("injured"):
		if !(d.injured is Array) or d.injured.size()!=d.crowd.size():return false
		for leg in d.injured:
			if !(leg is int or leg is float) or int(leg) not in [-1,13,14,15,16,17,18]:return false
	for zombie in d.crowd:
		if !values(zombie,[[-35,35],[-75,19],[0,1e11],[.01,2e6],[0,1]]):return false
	return true
func read_save(g):
	for path in [SAVE,SAVE+".prev"]:
		var d=fetch(path)
		if valid(g,d):return d
	return {}
