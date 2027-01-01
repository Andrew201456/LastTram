extends RefCounted
# Discrete resolution steps and a quiet period prevent resizes on isolated spikes.
const STEPS=[.70,.78,.85,.92,1.]
var enabled=false
var index=2
var ceiling=1.
var samples=0
var slow=0
var fast=0
var gpu=0.
var cpu=0.
var frame=0.
var sampled=0.
var last=0
var pause=0.
var rid:RID
var lens:RID
func setup(vp,optic,adaptive,ratio):
	enabled=adaptive
	ceiling=minf(1.,ratio) if enabled else ratio
	index=2 if enabled else 4
	last=0
	reset()
	if optic:
		rid=vp.get_viewport_rid()
		lens=optic.target.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(rid,true)
		RenderingServer.viewport_set_measure_render_time(lens,true)
	apply(vp)
func reset():
	samples=0
	slow=0
	fast=0
	pause=1.5
func apply(vp):
	var next=ceiling*STEPS[index]
	if !is_equal_approx(vp.scaling_3d_scale,next):vp.scaling_3d_scale=next
func tick(vp,active):
	if !rid.is_valid():return
	var now=Time.get_ticks_usec()
	var ms=float(now-last)*.001
	last=now
	if ms>250. or !active:
		reset()
		return
	frame=lerpf(frame,ms,.09)
	sampled+=ms
	if sampled>=120.:
		sampled=0.
		gpu=RenderingServer.viewport_get_measured_render_time_gpu(rid)+RenderingServer.viewport_get_measured_render_time_gpu(lens)
		cpu=RenderingServer.viewport_get_measured_render_time_cpu(rid)+RenderingServer.viewport_get_measured_render_time_cpu(lens)
	if enabled and sample(ms,gpu):apply(vp)
func sample(ms,render_ms):
	if pause>0.:
		pause-=ms*.001
		return false
	samples+=1
	var cost=ms if render_ms<=0. else render_ms
	if ms>17.1 and cost>14.7:slow+=1
	if ms<15.2 and cost<12.5:fast+=1
	if samples<60:return false
	var next=index
	if slow>36:next=maxi(0,index-1)
	elif fast>55:next=mini(4,index+1)
	samples=0
	slow=0
	fast=0
	if next==index:return false
	index=next
	pause=2.5
	return true
