extends Resource
@export_group("Viewmodel")
@export_range(50.,70.) var fov=59.
@export var aim_fov=56.
@export var carry=Vector3(.138,-.114,-.37)
@export var reload_shift=Vector3(-.024,.114,.019)
@export var reload_angle=Vector3(.047,.24,-.31)
@export var tube_shift=Vector3(-.047,.07,.018)
@export var tube_angle=Vector3(.016,.145,.16)
@export var ads_seconds=.205
@export var sway_decay=10.
@export_group("Recoil")
@export var gun_frequency=26.
@export var gun_damping=.69
@export var camera_frequency=29.
@export var camera_damping=.84
@export var gun_impulse=Vector3(0,1.33,4.2)
@export var pitch_impulse=3.9
@export var roll_impulse=1.05
@export var lateral_impulse=.37
@export var camera_impulse=1.38
@export var fov_kick=.62
@export var shake=.0022
@export var ads_scale=.38
@export var shotgun_scale=1.52
@export_group("Effects")
@export var flash_seconds=.03
@export var flash_energy=6.
@export var tracer_every=3
@export var tracer_life=.052
@export var shell_force=2.1
@export var smoke_gain=1.
@export var hit_volume=-8.
@export var fill_strength=1.28
@export var flash_range=6.
@export var flash_tint=Color("ffb762")
@export var flash_size=1.
@export var shot_heat=.21
@export var smoke_threshold=.37
@export var tracer_distance=63.
@export var casing_lifetime=3.8
@export var hit_seconds=.168
@export var critical_seconds=.205
@export var kill_seconds=.25
@export_group("Camera response")
@export var camera_yaw=.23
@export var camera_roll=.18
@export var camera_ads_scale=.44
@export_range(.01,.25) var shake_seconds=.065
@export var aim_zoom=51.
@export var bob_strength=1.
@export var breathing=.0024
@export var aim_drift=.00012
@export var sway_lag=23.
@export var strafe_tilt=1.76
@export var rifle_aim=Vector3(0,-.056,-.402)
@export var shotgun_aim=Vector3(0,-.077,-.358)
