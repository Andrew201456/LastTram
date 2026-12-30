# Last Tram • Windows x64

Use LastTram-AKM.exe for version 7.1.0. It contains the original BURNER AKM and hands together in a single GLB, plus the previous zombie GLB. The Windows build uses the same save slots and renderer as the previous base. Older installations keep their own update feeds. The web build is unchanged.

## Controls

Use 1 for the AKM automatic profile and 2 for the secondary magazine and semi-automatic profile. Hold right mouse to aim, left mouse to shoot, R to reload and I to inspect. Switching is locked during magazine transfer. F8 shows renderer statistics.

## Assets and playback

The Windows branch carries scripts and patch data. Keep production art in the private project. Overlay desktop on that project and place the original GLBs listed in desktop/production/Credits.txt at the matching paths with the Keep descriptors. Verify each SHA-256 before building. Keep old weapon and hand GLBs outside the export directory.

The runtime GLTFDocument path keeps original resolution, mipmaps, surfaces and tracks. For the zombie, the shader handles separate specular alpha and the five UV sets have identical coordinates. Its 19-joint motion and hit driver runs on the 66-bone rig.

The AKM Scene timeline uses source samples at 60 Hz with continuous interpolation. Attachment events on the first reload are at samples 455, 490, 568 and 674. These transfer the spent magazine to the left palm, drop it under physics, take a second instance from a camera-relative pouch anchor, then seat it. The magazine and cartridge are rigid single-influence meshes. Their original buffers and skins are retained while transforms on the runtime instances come from the attachment nodes. The casing is a separate physics instance of the source mesh. The side camera used in QA reveals the normally offscreen sleeve ends and spare anchor. The asset has no player torso or pouch mesh.

## Build and update

Use Godot 4.8 and matching Windows export templates with the Windows Desktop preset and embedded PCK. Keep the 7.1.0 base matching base.sha256. For cumulative updates use publish.py with the serial, version, --project, --base and --key. Keep the signing key outside the repository. Publish the content-addressed PCK and latest.json together on windows under updates/desktop71. Startup and periodic checks stage signed packs for the next launch. A manual check is in Settings.

7.1.1 adds a reload progress indicator driven by the existing ammo timer. The Windows base includes the complete AKM and reload even when offline.

Run the gameplay tests with `godot --headless --path desktop --script res://tests/feedback.gd -- qa` in a complete asset checkout. Run res://tests/updates_test.gd with FEED pointing at the absolute signed feed directory and TEST_MODE set to stage then patched, using a fresh user data directory.
