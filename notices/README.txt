LAST TRAM   /   SURVIVAL                                    WINDOWS x64   6.0

Run LastTram.exe directly. This standalone
build is unsigned. Allow time for shader compilation on the first launch.
Select NEW SURVIVAL to begin. All game resources are embedded in the EXE.

Includes lightning, gunfire, blood, sudden sounds and camera motion.
Settings can disable lightning and camera sway. Other flashes remain.

NOVY MOST   /   21:46

Wave 1 starts as soon as you enter the street. Eliminate all nine infected.
ALIVE counts living enemies. INBOUND counts enemies waiting to enter.
Each wave adds three infected. Later waves have faster, tougher enemies.
Use the nine-second break to reload, heal and reposition. Ammunition and
a bandage are issued after a clear, up to their respective inventory limits.

Fight indefinitely or extract. The evacuation route is optional. Recover the
two traction fuses from the west hospital and the east depot in either order.
Use the switch at the barricade. Start tram 07 and hold for 48 seconds.
Waves continue during startup. Board on the left when the tram is ready.

Move                    W A S D
Slide                   Hold Shift and W to sprint, then hold Ctrl
Look                    Mouse
Run, crouch, jump       Shift, Ctrl, Space
Fire, aim               Left mouse, right mouse
Rifle, sidearm          1, 2 or mouse wheel
Inspect weapon          I   (twice for a pistol ammunition check)
Reload, close strike    R, V
Take item or use panel  E
Use bandage             H
Toggle lamp             F   (recharges when off)
Map                     M
Pause or back           Esc
Performance counters    F8

Press M for supplies and objectives. Your marker is teal. The distance at
the top of the HUD is a bearing, so the route may go around a corner.
Damage is higher on head hits. Running and shooting attract nearby infected.
The field notes are optional. Survival checkpoints are written when
a wave starts or ends and at evacuation milestones. You can save from Pause.
After death you can restart from Wave 1, retry your checkpoint or leave.
New Survival replaces the Survival checkpoint when confirmed.

Save folder   %APPDATA%/Godot/app_userdata/Last Tram/
Survival uses survival07.json. The 1.0 route07.json save is kept separately
and only the former version can load it. Keyboard and settings are shared.

GRAPHICS

Use F8 to monitor performance. Try Medium first on older graphics cards.
Select either half of a setting or use the arrow keys to change it.
Choose Display for the desktop size in fullscreen or 1280 x 720 windowed.
1080p, 1440p and 2160p set window dimensions or a fullscreen render target.
Fullscreen keeps the desktop mode and uses scaling capped at 2x per axis.
Resolution scale below is applied to that target. FOV is vertical, 60-95
degrees. Aim down sights sets it to 51. The UI uses a 16:9 canvas.

Low       72% scale, distance fog, up to 16 simultaneous opponents
Medium    89% scale, shadows, SSR, rain splashes and volumetric fog
High      Native scale, SSIL, SSAO, local smoke volumes and extra shadows
Ultra     High plus SDFGI and more rain.
Cinematic Additional GI resolution, 4x MSAA and longer shadows.

The upper four presets allow 24 simultaneous living enemies. Additional
enemies wait until there is room. Switching to Low does not remove existing
enemies. Depth of field is reserved for selected non-combat screens.
For OpenGL, run LastTram.exe --rendering-method gl_compatibility.
OpenGL uses simpler distance fog and lighting, without SSR or SDFGI.

See CREDITS.txt for the model, materials and licenses.



5.0   /   STORM

For a slide, build up speed, hold Sprint and press Crouch. Keep Crouch
down to finish sliding. It costs 12 stamina. Release to stop early.
Disable Camera sway to reduce camera banking and sprint FOV changes.
Use the flashlight in dark areas. A red arc points toward incoming hits.
The rain softens indoors. High and above add local reflection probes
on the Vulkan renderer. Medium is a good starting point on a 4 GB GPU.

This build uses eight variations of the same captured-motion character
rig. The head, jaw and clothes use a common mesh and two texture views.
You may still see texture stretching from the side or some foot drift
on tight turns and during collisions. Death blends a performed fall
with the physics simulation. The enemy type and wave rules are unchanged.

6.0   /   IMPACT

R releases the magazine. Your support hand draws a replacement from below
the camera, inserts it and cycles the action when reloading from empty.
A switch before the reload finishes cancels ammunition transfer. As in 5.0,
unused rounds stay in the ammunition pool.

Hit indicators are white for a body hit, gold for a head shot and red for
a kill. The extra outer marks indicate head contact. Leg hits slow pursuit
and persist across checkpoints. A raised arm can intercept a head shot.
This version includes graphic head impacts, blood spray and flying debris.

5.0 checkpoints are accepted. Jolt handles spent cases, discarded magazines
and articulated reactions. The number of loose objects is limited to 54.
