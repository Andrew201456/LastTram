# Last Tram • Windows x64

LastTram-Shotgun.exe is the standalone 7.2.0 build. Its SHA-256 is 8cd36ec45ecc92d246db3058c26cac1a210b315f2511eb5c0a27f89138205665. The 7.2.0 executable ignores older and equivalent patches. The previous base remains LastTram-AKM.exe version 7.1.0. It contains the original BURNER AKM and hands together in a single GLB, plus the previous zombie GLB. The Windows build uses the same save slots and renderer as the previous base. Older installations keep their own update feeds. The web build is unchanged.

## Controls

A new run starts with the shotgun. Press 3 to equip it on a resumed run. Fire once per click. R tops up the six-round tube one shell at a time. Left click during reload finishes the current insertion and returns to a firing grip. Click again to fire. From empty, the gun also cycles the pump. The wheel cycles all three slots.

Use 1 for the AKM automatic profile and 2 for the secondary magazine and semi-automatic profile. Hold right mouse to aim, left mouse to shoot, R to reload and I to inspect. Switching is locked during magazine transfer. F8 shows renderer statistics.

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
