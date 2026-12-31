extends RefCounted
# Wall clock, not scaled simulation delta. Event names belong to the interval
# from one process frame to the next. Include GPU pipeline counters if available.
var file:FileAccess
var events={}
var last=0
var flushed=0
var change=0
var changes=[]
var pipeline=0
var count=0
func begin(tree):
	var path="user://frames-723.csv"
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path,path+".prev")
	file=FileAccess.open(path,FileAccess.WRITE)
	if file:
		file.store_line("ticks_us,frame,kind,ms,events,draws,objects,renderer_MiB,compiled_pipelines")
		last=Time.get_ticks_usec()
		flushed=last
		tree.process_frame.connect(frame)
		RenderingServer.frame_post_draw.connect(drawn)
func event(tag):
	events[tag]=events.get(tag,0)+1
func row(kind,us,label,compiled=0):
	if !file:return
	file.store_csv_line(PackedStringArray([str(Time.get_ticks_usec()),str(Engine.get_process_frames()),kind,"%.3f"%(us*.001),label,str(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))),str(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))),str(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.)),str(compiled)]))
func step(tag,start):
	var now=Time.get_ticks_usec()
	row("settings",now-start,tag)
	return Time.get_ticks_usec()
func applying(ids):
	if !change:change=Time.get_ticks_usec()
	changes.append("+".join(ids))
	event("settings")
func drawn():
	if change:
		row("to_post_draw",Time.get_ticks_usec()-change,";".join(changes))
		changes.clear()
		change=0
func frame():
	var now=Time.get_ticks_usec()
	var total=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
	if now-last>33000:
		var tags=PackedStringArray()
		for key in events:tags.append(key+"="+str(events[key]))
		row("slow",now-last,";".join(tags) if tags.size() else "no tagged event",maxi(0,total-pipeline))
		count+=1
	last=now
	pipeline=total
	events.clear()
	if file and now-flushed>=2000000:
		file.flush()
		flushed=now
func close(tree):
	if tree.process_frame.is_connected(frame):tree.process_frame.disconnect(frame)
	if RenderingServer.frame_post_draw.is_connected(drawn):RenderingServer.frame_post_draw.disconnect(drawn)
	if file:file.close()
	file=null
