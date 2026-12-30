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
