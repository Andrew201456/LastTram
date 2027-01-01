# Last Tram • Windows x64

LastTram-Shotgun.exe is the standalone 7.2.0 build. Its SHA-256 is 8cd36ec45ecc92d246db3058c26cac1a210b315f2511eb5c0a27f89138205665. The 7.2.0 executable ignores older and equivalent patches. The previous base remains LastTram-AKM.exe version 7.1.0. It contains the original BURNER AKM and hands together in a single GLB, plus the previous zombie GLB. The Windows build uses the same save slots and renderer as the previous base. Older installations keep their own update feeds. The web build is unchanged.

## Controls

A new run starts with the shotgun. Press 3 to equip it on a resumed run. Fire once per click. R tops up the six-round tube one shell at a time. Left click during reload finishes the current insertion and returns to a firing grip. Click again to fire. From empty, the gun also cycles the pump. The wheel cycles all available slots.

Use 1 for the AK-47, 2 for the Mark 23 and 4 for the scoped Carbine. Hold right mouse to aim, left mouse to shoot, R to reload and I to inspect. Switching is locked during magazine transfer. F8 shows renderer statistics.

## Assets and playback

The Windows branch carries scripts and patch data. Keep production art in the private project. Overlay desktop on that project and place the original GLBs listed in desktop/production/Credits.txt at the matching paths with the Keep descriptors. Verify each SHA-256 before building. Keep old weapon and hand GLBs outside the export directory.

The runtime GLTFDocument path keeps original resolution, mipmaps, surfaces and tracks. For the zombie, the shader handles separate specular alpha and the five UV sets have identical coordinates. Its 19-joint motion and hit driver runs on the 66-bone rig.

The AKM Scene timeline uses source samples at 60 Hz with continuous interpolation. Attachment events on the first reload are at samples 455, 490, 568 and 674. These transfer the spent magazine to the left palm, drop it under physics, take a second instance from a camera-relative pouch anchor, then seat it. The magazine and cartridge are rigid single-influence meshes. Their original buffers and skins are retained while transforms on the runtime instances come from the attachment nodes. The casing is a separate physics instance of the source mesh. The side camera used in QA reveals the normally offscreen sleeve ends and spare anchor. The asset has no player torso or pouch mesh.

## Shotgun

ShotgunViewmodel.tscn mounts the original combined hand and weapon asset credited in production/Credits.txt. The source timeline stays on the imported player. Eight runtime copies use these source intervals at 30 samples per second.

| Clip | First | Last |
| --- | ---: | ---: |
| Fire | 0 | 12 |
| Pump | 12 | 34 |
| Reach | 34 | 47 |
| Insert | 47 | 74 |
| Return | 74 | 88 |
| Rack | 88 | 128 |
| Idle | 128 | 159 |
| Inspect | 159 | 180 |

The labels describe uses in the game. Ejection occurs at sample 20. A shell enters the count at 11/27 of each insert. The left arm is free during reload and constrained to the pump in the other phases. The arm adjustments run after sampling, without changing skeleton data or editing animation resources. The AKM keeps its own rig.

Run tests/shotgun_test.gd with -- qa in a clean test profile. Run tests/shotgun_pose.gd to compare 728 samples of all six mesh transforms and 50 bones with the original timeline before additive adjustments, then check wrist drift on the pump.

## Build and update

Use Godot 4.8 and matching Windows export templates with the Windows Desktop preset and embedded PCK. Keep the 7.2.0 base matching base.sha256. For cumulative updates use publish.py with the serial, version, --project, --base and --key. Keep the signing key outside the repository. Publish the content-addressed PCK and latest.json together on windows under updates/desktop72. Startup and periodic checks stage signed packs for the next launch. A manual check is in Settings.

7.2.1 adds a per-shell counter and distinguishes cycling from inserting rounds. The first download of 7.2.0 includes the combined rig, the corrected below-frame shell pickup and the complete AKM. The previous branch snapshot 50772f2 retains 7.1.1 and its separate feed.

Run the gameplay tests with `godot --headless --path desktop --script res://tests/feedback.gd -- qa` in a complete asset checkout. Run the external desktop/tests/updates_test.gd script against the original 7.2.0 main pack with FEED pointing at the absolute signed feed directory and TEST_MODE set to stage then patched, using a fresh user data directory.

## Windows 7.2.2

The automatic and semi-auto profiles now draw the original shotgun gloves and sleeves. The AKM rig still drives the wrists and fingers but its bare mesh is hidden. The pump keeps its authored hand tracks. The separate layer 2 camera uses 59° at rest and 56° in ADS. It draws on top of the street with an independent near plane. Magazine sounds follow the grip, release, spare, seat and action events.

Select Handling.tres in Godot to adjust viewmodel framing, sight positions, inertia, spring damping, feedback and muzzle effects. See src/weapon_mix.gd for channel levels, limiter, randomization and polyphony. Night.tres is the Environment resource for the world camera. Tune exposure, ambient tint and energy, fog, bloom and SSAO there. The weather script controls the runtime quality flags.

Settings > Lighting > Night uses ACES with cool fill, warm street lights and fire. Low disables planar reflections and moon shadows. Medium adds short shadow cascades, planar reflections, SSR and volumetric fog on Forward+. High adds SSAO and alternating fire shadows. Ultra and Cinematic enable SSIL and SDFGI. FSR 2 renders the street at 70 percent per axis before scaling to the chosen resolution. The viewmodel stays native. Compatibility offers off or 2x MSAA.

Gore defaults to Normal. Off suppresses new blood effects. Extreme enables lethal head removal and close shotgun limb damage. Existing debris and stains expire on their own. The six surface sets are derived once from the original indexed skin before play. The intact model stays in use until the first separation. A leg injury can force crawling at any setting.

Run the combat73, feedback and shotgun_test scripts with -- qa in separate disposable test profiles. For the dry 30-shot comparison, run qa/mix_test.gd in separate processes with and without -- new. The fixture keeps the same master limiter across runs and samples before and after it. Use mix_layers.py with the complete project's directory to regenerate the five one-shots from the original recordings. The update contains no replacement source GLBs.

The qa visual scripts require Godot 4.8, a complete desktop project, a writable SHOTS directory with a trailing slash, and -- qa. Run with a fixed 60 Hz simulation. For all reload frames set ALL=1 with studio73.gd. The controlled AA test mini73.gd uses a small section of boulevard geometry and a moving camera. It is not a GPU benchmark for the full map.

## 7.2.3 • First ambush test

Use Settings → Check for updates on LastTram-Shotgun.exe. Restart once after READY NEXT LAUNCH. The original executable stays in place. Start a fresh run and look down the rails a few metres ahead. Aim at the prone head to prevent the ambush or walk straight up to the body. Strike (default V) frees your ankle. A surviving attacker can still crawl. This hazard is separate from the wave roster. Older saves resume without adding the encounter. An in-progress grip restores as a crawler to prevent a repeated grab.

Intensity controls this encounter only. Zero hides an untriggered sleeper. Reduce camera shake dampens movement while preserving aim and recoil. Options persist in user://options.json. Other scares and the director are deferred until playtesting.

F8 shows diagnostics. Check %APPDATA%\Godot\app_userdata\Last Tram\frames-723.csv after closing the game normally. One previous session is kept as frames-723.csv.prev. Slow rows use elapsed wall time between process frames above 33 ms and include events occurring in that interval. Association alone does not establish cause. Settings rows measure individual CPU steps. The to_post_draw row measures through the next render callback, which is not a GPU fence. Unsupported driver counters can read zero.

For a reproducible script benchmark use a clean test profile with the 7.2.0 base. Set PATCH to an absolute Windows feed pack path for the version being tested. Run Godot 4.8 with --headless --debug --profiling --main-pack LastTram-Shotgun.exe --script /absolute/path/to/qa/perf74.gd -- qa. For a graphical trace, remove --headless and add --gpu-profile. The fixture fixes the random seed, edits two presets and two unrelated settings, then times six spawn, fire and lethal impact cycles. The qa flag bypasses interactive shader warm-up. Test regular startup separately. Run desktop/tests/ambush.gd in an isolated profile against the complete matching project with -- qa.

Preparing rigs and the first visible shader variants moves some cost into initial loading. The pool covers the common combat effects and bodies. Unique severed surfaces, casings and some sparks still incur work on demand. No model or texture data is replaced by this patch.

## 7.2.4 • Three infected rigs

Apply the cumulative update on LastTram-Shotgun.exe and restart once when ready. Spawn serials 0, 1 and 2 use the David Glynch, pxltiger and OSCAR CREATIVO characters respectively. The order repeats every three normal spawns and is stable on save and restore. The special prone attacker still uses the original rig. The pool starts with twelve of each model. The first menu and wave include the new skins.

The cast adapter reads all ten clips from pxltiger and the single four-second walk from OSCAR CREATIVO. Idle, Walk_InPlace, Walk1_InPlace, Run_InPlace, Attack, FallingBack, FallingForward and ANIMATION ZOMBIE are sampled once at load into a shared 19-joint driver. The forward-moving duplicates stay in the GLB. AI retains control of world travel. Walk selection rotates across spawn groups, including the Mixamo stagger. The run repeats twice in its source take. The second hand extension at about 63% of Attack is the single damage window. The two falls contribute to the initial ragdoll transition. The existing hit reaction, crawl, prone grab and physical simulation still operate. Secondary finger, face and toe tracks are sampled on compatible bones only.

For development place the two files named pxl.glb and oscar.glb in desktop/production with the digests and CC BY 4.0 attributions in Credits.txt. The publisher prepares lossless gzip copies, the Windows export excludes these two loose originals, and the loader unpacks them before GLTFDocument import. Each unpacked stream must match its original. The OSCAR skin uses the embedded specular-glossiness PNG directly, avoiding the importer's intermediate metallic approximation.

Run desktop/tests/cast75.gd with -- qa in a clean profile. Optionally point PATCH at an absolute cumulative update path and run the test via --main-pack on the base EXE. The test checks 300 steps per skin plus injury, death, head tracking, geometry counts and reuse. Also run ambush and combat73. qa/reel75.gd is a controlled animation preview at 30 output frames per second with two simulation steps per frame. qa/street75.gd uses the in-game map and a staged group. Both expect an existing absolute SHOTS directory with a trailing slash. The performance log is now frames-724.csv.

## 7.2.5 • Night departure

The title screen uses twelve pooled actors in three lanes. Each actor uses the captured gait, with a pose committed before visibility and a correction for simultaneous arm spread. The walkers pass the edges of the camera before looping. Controls and checkpoints work as before.

Gameplay removes the internal 120 FPS cap. Menu screens use a 90 FPS ceiling. The main camera skips the second render-time skeleton pass outside a padded horizontal frustum. Hit areas and simulation stay live. The animation sampler drops covered layers, the rain avoids repeated mesh rebuilds and the planar pass reuses its last projection while stationary. ACES, reduced fire shadow counts, tighter sun cascades and selective SSIL keep existing quality levels. SDFGI remains at the two highest levels on Forward+. F8 displays diagnostics. See user://frames-725.csv for slow frames and graphics settings timings.

Tune recoil, pump motion and magazine seating through Handling.tres. Shotgun impact sounds are grouped per material with individual marks and hit areas. The weapon mix adds room response before limiting. The muzzle shader includes alpha coverage for the transparent viewmodel target. Existing production models and captured clips are unchanged.

Run qa/profile76.gd with -- qa in a clean profile. Set PATCH to an absolute update path when using --main-pack with the base Windows executable. LONG=1 adds a full menu loop and the spark pool test. The benchmark reports CPU microseconds for scripted poses and their presentation, excluding rasterization. qa/menu76.gd writes staged in-engine captures to an existing SHOTS directory with a trailing slash. The script advances animation between frames to show the approach, firing and both reloads.

## 7.2.6 • Scoped carbine and Mark 23

Keys 1, 2, 3 and 4 select AKM Auto, Mark 23, shotgun and scoped Carbine. V now uses the relative weapon track of Take 001 from Javelin-Yu's FPS Melee Animation. The active rig moves with the weapon. Contacts at frames 10 and 28 trace separately. The effort voice and impact effects are separate. The original AKM automatic and shotgun rigs remain available. A pre-7.2.6 secondary magazine is carried over to the pistol.

Two checksummed blocks of the carbine are downloaded once at startup and cached in user://field/. Each block and the full model must verify against SHA-256 values pinned inside the signed update. The asset is parsed in memory as GLB. No additional code is downloaded from the asset channel. If offline before the first successful sync, the other three weapons work and startup retries missing blocks on the next launch. Keep both content-addressed blocks in updates/desktop72/assets/. The Mark 23 is embedded in the update. For a development checkout use the original GLBs listed in desktop/production/Credits.txt under their import filenames. Keep the original melee source with the authoring files. Its weapon transforms are baked in melee_motion.gd.

Zombies now have two soft contact shadows following their animated feet in both title and gameplay. Intensity controls the new positional horror cues and stress responses. Lightning also gates the brief flashlight dip. The Weapons bus is 3.5 dB louder and its limiter ceiling is -2 dB.

For a headless field test, use an isolated profile with cached blocks or the full local project. Run qa/field77.gd with -- qa. For a packed run set PATCH to the absolute path of the signed PCK and load the base executable with --main-pack. Use qa/offline77.gd in an isolated profile with one missing block. The qa flag disables external asset requests. qa/visual77.gd writes gameplay captures to SHOTS (include a trailing slash). qa/reel77.gd is a 24 FPS controlled gameplay recording for --write-movie.

## 7.2.7 • Shoulder framing

The source track remains intact. A per-grip correction reduces pitch and vertical travel during the second strike so the cut ends of first-person sleeves stay outside the lens. The cross-body hit is raised slightly. Timing, both strike traces, reach, damage and voice cues stay unchanged.

## 7.2.8 • AK-47, weapon handling and afternoon storm

Slot 1 uses the AK-47 credited in desktop/production/Credits.txt. The old action rig still supplies timing and hand poses. Its rifle is removed at mount. The new rifle keeps four meshes, 22,968 vertices, 24,713 triangles, five joints, two materials and six 4096 × 4096 maps. Both magazine surfaces follow the same palm, pouch and socket events as before. The Mark 23 uses the shotgun glove mesh with its own wrist and finger motion. The shared viewmodel root controls the draw, holster and sight transitions. Per-weapon offsets in src/handling.gd align the hip line and lower the shotgun during shell insertion.

To prepare a private development checkout, run `python qa/prepare_ak.py /path/to/ak-47.glb desktop/production/ak47.glb updates/desktop72/assets`. The selection retains the original rifle buffer bytes. The separate outfit and camera branches stay in the source file. The signed patch pins SHA-256 for each of the seven blocks and the assembled file. First launch downloads 80,568,892 bytes for the rifle. A missing or corrupt block disables slot 1 until a successful online restart. Slot 4 has its own independent cache. In an empty offline profile the pistol and shotgun remain usable and saves selecting either missing weapon resume on the shotgun.

To ship a new standalone with both optional weapons already installed, prepare the regular patch as above, then run `python qa/standalone728.py desktop /path/to/LastTram-7.2.8-Win64.exe`. This builds in a temporary directory, skips patches through serial 8 and accepts subsequent signed updates on the 7.2 channel. Continue to generate cumulative updates against the archived 7.2.0 base.

Lighting now offers Storm / Late PM as well as Night and Overcast. Existing preferences take precedence. Rain intensity and gusts drive surface wetness, pavement ripple density and fire movement. Screen reflections, SSAO, SDFGI and SSIL are tiered. The GTX 970 preset uses two directional splits to 21 m, planar reflections at 320 pixels wide, distance fog, four active ragdolls, a smaller particle budget and adaptive world scale. A sustained slow GPU reduces scale as far as 70%, with hysteresis before recovery to 100%. The viewmodel stays native. Choose TAA or FSR 2 in Forward+. F8 reports measured main and viewmodel viewport rendering times, frame time, scale and renderer memory. Unavailable GPU timings show N/A. These are diagnostics, not a 60 FPS guarantee.

Run qa/loadout80.gd and qa/field77.gd with -- qa on a full project or the base with PATCH and a populated cache. Run qa/offline77.gd with an empty isolated cache. For in-engine captures use qa/show80.gd with a writable absolute SHOTS directory ending in a slash. qa/profile80.gd samples the same checkpoint at High and GTX 970. Set OLD=1 for the prior High build.

### Offline export size

The standalone export stages the legacy animation driver in a temporary directory, including its original joint channels, geometry and visible casing textures. It excludes the superseded AKM and bare arm material maps from that temporary driver. All six original AK-47 maps and the production glove, pistol, shotgun, zombie and carbine data remain unchanged. The extra excluded maps and meshes belonged to unused studies. The signed update path still uses the original driver from its installed 7.2.0 base. The tested offline executable is 532,167,304 bytes with SHA-256 `15eb2dbfc172a03bc4c96ecb7a74d44b6edc442eba3c5149e4c956df06f1a438`.

## 7.2.9 • Storm lighting and pump shotgun

The same HDR sky now drives the world, puddles and first-person reflections. The measured highlight in Kloppenheim 07 tracks the directional light. Exposure settles as the camera moves between shelter, sky and burning vehicles. Fire colour spills onto the viewmodel. Wet masonry, recessed glass, paint and rail surfaces have separate roughness responses. Footprints under street props are batched by block. Peripheral shutter blur engages only on fast unscoped turns at High or above with Camera sway enabled. Existing graphics and lighting choices are retained.

The shotgun uses a dedicated stereo report and separately pitched street returns. These two sound effects were produced for Last Tram from an original Sound recording with a layered bass transient. The existing pump cues, clips, ammo, hits and cadence are unchanged. In a Godot audio bus capture of six pump cycles, the first 250 ms averaged −12.70 dBFS RMS versus −16.36 previously. The 40–200 Hz band averaged −14.05 versus −18.34 dBFS. The capture tap was after the Master effects. No samples reached full scale. These are digital mix measurements, not sound pressure levels.

The signed cumulative patch uses lossless gzip for the Mark 23 during transport. Its uncompressed file matches the original hash. The full standalone build has the raw pistol GLB. Use qa/standalone729.py to export it. It is 532,418,856 bytes, SHA-256 666472b590932803895aa26584258cec47c375d73be7ea7b1308719efc0a3bba.

Godot 4.8 on Linux loaded the exported Windows package for testing. Run qa/views.gd with SHOTS set to an absolute directory ending in a slash and the user argument qa. Run qa/sound_check.gd with SAMPLES set to an output path for stereo float32 PCM. Use qa/review.gd for settings logic only. Six matched 960 × 540 scene captures on the Compatibility software renderer include 559 draws at the street spawn versus 561 previously. Windows Forward+ frame rate and GPU image quality remain unverified. The existing glTF UV and specular conversion warnings are still present.
