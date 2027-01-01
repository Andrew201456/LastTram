extends RefCounted
# Signed patch pins the original model and both transport blocks.
const LOCAL="res://production/fps_animated_carbine.glb"
const ORIGIN="https://raw.githubusercontent.com/Andrew201456/LastTram/windows/updates/desktop72/assets/"
const HASH="c2c946ad48f65bedb8a6c2a055b658788c492d6dd238ccdae990ef83a4b7e61c"
const BLOCKS=["e7f38bce00681aefe4aea7b2ace9c98dda111298cc0e1ea2225357178116a52a","ab0145fed2a8dd52d83c7003a50fec22c2b9a35188355a9bae114c1e5d968b4a"]
const SIZE=11686902
const DIR="user://field/"
static var model=PackedByteArray()
static func available():
	return FileAccess.file_exists(LOCAL) or !model.is_empty()
static func matches(data,expected):
	var ctx=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data)
	return ctx.finish().hex_encode()==expected
static func cached(id):
	var path=DIR+id
	if !FileAccess.file_exists(path):return PackedByteArray()
	var f=FileAccess.open(path,FileAccess.READ)
	if !f or f.get_length()!=SIZE:return PackedByteArray()
	var block=f.get_buffer(SIZE)
	return block if matches(block,id) else PackedByteArray()
static func cache(block,id):
	DirAccess.make_dir_recursive_absolute(DIR)
	var path=DIR+id
	var temp=path+"."+str(OS.get_process_id())+".tmp"
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if !f:return
	f.store_buffer(block)
	f.close()
	if DirAccess.rename_absolute(temp,path)!=OK:DirAccess.remove_absolute(temp)
static func prepare(g):
	if available():return
	var data=PackedByteArray()
	for id in BLOCKS:
		var block=cached(id)
		if block.is_empty():
			if "qa" in OS.get_cmdline_user_args():return
			var req=HTTPRequest.new()
			g.add_child(req)
			req.use_threads=true
			req.accept_gzip=false
			req.max_redirects=0
			req.body_size_limit=SIZE
			req.timeout=45.
			if req.request(ORIGIN+id+".part")!=OK:
				req.queue_free()
				return
			var result=await req.request_completed
			req.queue_free()
			if result[0]!=HTTPRequest.RESULT_SUCCESS or result[1]!=200:return
			block=result[3]
			if block.size()!=SIZE or !matches(block,id):return
			cache(block,id)
		data.append_array(block)
	if matches(data,HASH):model=data
