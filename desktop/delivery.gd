extends Node
# This module ships with the offline desktop build. Mount *before* loading
# Square so its script dependencies are resolved from the selected version.
const BASE="6.1.0"
const FAMILY="lasttram-win64-610"
const ROOT="user://desktop61/"
const ORIGIN="https://raw.githubusercontent.com/Andrew201456/LastTram/windows/updates/desktop61/"
const PUB="""-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAxDaDXMeLEySe5n5F50X0
u4I7Jv8PcqLNE72dIL1aEhAROE/9Dw+0mxBJuLgyxH8S03E9F4B7b/+NFc6rrV8s
tUweEl9Ih/ddP5FODVGaAeqItWQW+FzB1/2KuUEEiic8RZVw7z4ojBxlye0BpgBX
i6fR0piCK62ONOWfb0zfDlEqHrUy4tgp6C7cr4gijyUWjogxAijZTOXfDu5XkMIs
SwYUjKdZzmvRO/4V6Xmn8PASBayYmq4gh2Xzc6a2EUqEK8UDR+AvpBpBcyX0d5qy
9EE9Z1uajhIoS4ozH0HOTFpP/Y2XPzwsjt8zsBs43FQS8uXruT4ABHnput9pmlvi
zu2qmou8OPJot8bPcWKrOTzRhGVD+OmE/JDPfOc3p3BXuSHey583+04G8tGDcCnG
tUotCWy72Qjj9mR1QM+hX/XwqWViYPe3DC0kvNF0Ry0RDH0g6Ewta/gcz5f0+jGn
bgO3fbM6MMbM57PeuG3Ceowb4t6xcyix0X9GxBgXlYLRAgMBAAE=
-----END PUBLIC KEY-----
"""
const MAX_BYTES=100*1024*1024
var running=BASE
var serial=0
var pending=""
var high_water=0
var message=""
var busy=false
var requested=false
var cooldown=0.
var delay=6.
var net:HTTPRequest
var game
var hash_job=Thread.new()
var file_pending=""
var nonce=""
var staged={}
var document=PackedByteArray()
func _ready():
	nonce=str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ROOT)
	mount_latest()
	var scene=load("res://Square.tscn")
	if scene==null:
		get_tree().quit(1)
		return
	game=scene.instantiate()
	game.delivery=self
	add_child(game)
	net=HTTPRequest.new()
	net.use_threads=true
	net.max_redirects=0
	net.accept_gzip=false
	net.request_completed.connect(response)
	add_child(net)

func _process(dt):
	if !game or !game.loaded or game.quitting:return
	if !confirmed:confirm_launch()
	cooldown=maxf(0.,cooldown-dt)
	if hash_job.is_started() and !hash_job.is_alive():
		commit(hash_job.wait_to_finish())
	if busy:return
	delay-=dt
	if delay<=0.:check(false)

func _exit_tree():
	if net:net.cancel_request()
	if hash_job.is_started():hash_job.wait_to_finish()
	remove(file_pending)

func remove(path):
	if path!="" and FileAccess.file_exists(path):DirAccess.remove_absolute(path)

func write_atomic(path,data):
	var part=path+"."+nonce+".part"
	var f=FileAccess.open(part,FileAccess.WRITE)
	if !f:return false
	f.store_buffer(data)
	f.flush()
	var ok=f.get_error()==OK and f.get_length()==data.size()
	f.close()
	if ok and DirAccess.rename_absolute(part,path)==OK:return true
	remove(part)
	return false

func parse(data):
	if data.size()>4096 or data.is_empty():return {}
	var d=JSON.parse_string(data.get_string_from_utf8())
	if !(d is Dictionary):return {}
	for k in ["family","serial","version","bytes","sha256","signature"]:
		if !(d.get(k) is String):return {}
	if d.family!=FAMILY or !d.serial.is_valid_int() or !d.bytes.is_valid_int():return {}
	if d.serial!=str(int(d.serial)) or int(d.serial)<1 or int(d.serial)>999999999:return {}
	if int(d.bytes)<32 or int(d.bytes)>MAX_BYTES:return {}
	if d.version.length()>24 or d.version.split(".").size()!=3:return {}
	for v in d.version.split("."):
		if !v.is_valid_int() or str(int(v))!=v or int(v)<0:return {}
	if d.sha256.length()!=64 or !d.sha256.is_valid_hex_number(false):return {}
	var payload="\n".join([FAMILY,d.serial,d.version,d.bytes,d.sha256,""])
	var key=CryptoKey.new()
	if key.load_from_string(PUB,true)!=OK:return {}
	var sig=Marshalls.base64_to_raw(d.signature)
	if sig.size()!=384 or !Crypto.new().verify(HashingContext.HASH_SHA256,payload.sha256_buffer(),sig,key):return {}
	return d

static func matches(path,d):
	if !FileAccess.file_exists(path):return false
	var f=FileAccess.open(path,FileAccess.READ)
	if !f or f.get_length()!=int(d.bytes):return false
	f.close()
	return FileAccess.get_sha256(path)==d.sha256

var confirmed=false
var active_path=""
var valid_versions=[]
func mount_latest():
	var versions=[]
	for name in DirAccess.get_files_at(ROOT):
		if name.ends_with(".json") and name.get_basename().is_valid_int():
			versions.append(int(name.get_basename()))
		elif name.ends_with(".part") and Time.get_unix_time_from_system()-FileAccess.get_modified_time(ROOT+name)>86400:
			remove(ROOT+name)
	versions.sort()
	versions.reverse()
	for id in versions:
		var path=ROOT+str(id)
		var d=parse(FileAccess.get_file_as_bytes(path+".json"))
		if d.is_empty() or int(d.serial)!=id:continue
		if FileAccess.file_exists(path+".failed"):
			high_water=maxi(id,high_water)
			continue
		if FileAccess.file_exists(path+".trial") and !FileAccess.file_exists(path+".good"):
			var pid=FileAccess.get_file_as_string(path+".trial").to_int()
			if pid>0 and pid!=OS.get_process_id() and OS.is_process_running(pid):
				high_water=maxi(id,high_water)
				continue
			DirAccess.rename_absolute(path+".trial",path+".failed")
			high_water=maxi(id,high_water)
			continue
		if serial>0:
			valid_versions.append(path)
			continue
		if !matches(path+".pck",d):
			remove(path+".json")
			remove(path+".good")
			remove(path+".pck")
			continue
		if !FileAccess.file_exists(path+".good") and !write_atomic(path+".trial",str(OS.get_process_id()).to_utf8_buffer()):continue
		high_water=maxi(id,high_water)
		if !ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(path+".pck"),true):
			DirAccess.rename_absolute(path+".trial",path+".failed")
			continue
		serial=id
		running=d.version
		active_path=path

func confirm_launch():
	confirmed=true
	if active_path=="":return
	if !FileAccess.file_exists(active_path+".good") and !write_atomic(active_path+".good","ready".to_utf8_buffer()):return
	remove(active_path+".trial")
	# Preserve one earlier release for recovery, plus the embedded game.
	for i in range(1,valid_versions.size()):
		for ext in [".json",".pck",".good"]:remove(valid_versions[i]+ext)

func check(manual=true):
	if manual:requested=true
	if busy or cooldown>0.:return
	busy=true
	cooldown=8.
	message="CHECKING"
	delay=1200.
	file_pending=""
	net.download_file=""
	net.body_size_limit=4096
	net.timeout=18.
	if net.request(ORIGIN+"latest.json",["Cache-Control: no-cache"])!=OK:fail()

func response(result,status,_headers,body):
	if result!=HTTPRequest.RESULT_SUCCESS or status!=200:
		fail()
		return
	if file_pending=="":
		var d=parse(body)
		if d.is_empty():
			fail()
			return
		if int(d.serial)<=high_water:
			busy=false
			message="READY NEXT LAUNCH" if pending!="" else ("UP TO DATE" if serial==int(d.serial) else "LAST GOOD BUILD")
			return
		message="DOWNLOADING"
		document=body
		staged=d
		file_pending=ROOT+d.serial+"."+nonce+".part"
		net.body_size_limit=int(d.bytes)
		net.download_file=file_pending
		net.timeout=300.
		if net.request(ORIGIN+d.sha256+".pck")!=OK:fail()
	else:
		message="VERIFYING"
		if hash_job.start(matches.bind(file_pending,staged),Thread.PRIORITY_LOW)!=OK:fail()

func commit(verified):
	var dest=ROOT+staged.serial
	if !verified:
		fail()
		return
	if FileAccess.file_exists(dest+".pck") and matches(dest+".pck",staged):
		remove(file_pending)
	elif DirAccess.rename_absolute(file_pending,dest+".pck")!=OK:
		fail()
		return
	file_pending=""
	# Publish the signed index last. Incomplete transfers are never selected.
	if !write_atomic(dest+".json",document):
		fail()
		return
	pending=staged.version
	high_water=int(staged.serial)
	message="READY NEXT LAUNCH"
	busy=false

func fail():
	remove(file_pending)
	file_pending=""
	busy=false
	message="CHECK UNAVAILABLE"
	delay=180.
