# Last Tram • Windows x64

The standalone 7.0.0 distribution is LastTram-7.exe. It includes the three production GLBs. Version 6 uses a separate signed update feed and cannot accept a patch of their combined size. Keep the 6.x feed in place for existing installations. The website is unchanged.

## Playing

- Use 1 for the M4A4 automatic profile and 2 for the secondary magazine and semi-automatic profile. Both use the same weapon. Existing control IDs and ammo slots remain compatible with saves.
- Hold the right mouse button to aim, fire with the left button, reload with R and inspect with I. F8 shows renderer statistics.
- The in-game updater checks at startup and every 20 minutes during play. A verified cumulative patch takes effect on the next launch. A manual check is available in Settings. No update process runs after exit.
- 7.0.1 adjusts elbow placement and inspection, reload framing, muzzle flash and indoor reverb. It also adds renderer memory and primitive counters to F8 and limits semi-automatic fire to successive presses.

## Source and build

Use Godot 4.8 with matching Windows export templates. This branch carries code and patch data. The art library remains in the private development project. Overlay desktop on that project. Place the original GLBs listed in desktop/production/Credits.txt at the matching paths with the supplied Keep descriptors. Check each SHA-256 before building. Run the Windows Desktop export preset with the PCK embedded. Do not distribute raw commercial art in this repository.

The runtime GLTFDocument path uses uncompressed images, original texture sizes, generated mip chains, separate skinned surfaces, preserved animation tracks and no generated LODs. For zombie textures the source contains five identical UV sets. The shader handles the separate specular alpha map. The untouched M4A4 GLB carries alternate sleeves and gloves. These four mesh instances are hidden and their animation skeleton drives the separate arm rig. Only the two gun nodes need a uniform negative unit conversion at the attachment. The receiver has no independent moving bolt or trigger node. The original zombie clip is retained for inspection and the 19-joint locomotion, hit and physics driver supplies live poses to the 66-bone rig.

## Updating

Keep the original base EXE matching base.sha256. Create signed cumulative updates with publish.py, the serial, the semantic version, --project, --base and --key. Keep the private key outside this tree. Commit the new content-addressed PCK and latest.json together on windows. Do not change the pinned key or family in a patch. The 7.x updater reads updates/desktop70.
