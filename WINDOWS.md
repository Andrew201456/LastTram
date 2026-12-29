# Last Tram for Windows x64

The windows branch is the release channel for the standalone 6.1.0 game.
The existing web build in public/ is unchanged. The native game, engine,
and base asset library are distributed separately in the standalone EXE.

## Playing

Launch LastTram.exe. The game checks this branch for signed cumulative
patches six seconds after launch and every 20 minutes during play. A failed
check retries in three minutes. Settings also has a silent manual check.
No installer, second program, account, administrator privileges or browser
is needed. No update service runs once you exit. Open the game normally
next time to use a verified patch. Saves are separate from the update cache.
The menu footer shows the running version.

* 6.1.0 adds offline startup, automatic checking, staged updates and recovery.
* 6.1.1 displays the running build on F8 and excludes dead enemies from the active counter.

* 6.2.0 adds overcast lighting, a tessellated wet street, planar reflections,
  illuminated windows, roof details and foliage. K-43 has a raised sight guard
  and revised shoulder position. Both sets of sleeves react to movement and
  wind. Two infected variants wear rigged plates. These are cosmetic.
  To dive, sprint forward, jump and press crouch in the air. Hold crouch to
  slide on landing. All three actions follow your current key bindings.
  Choose Settings → Lighting to switch back to Night. Medium or above
  enables planar reflections and directional shadows. High adds searchlight
  shadows. The OpenGL fallback integrates shafts against the depth buffer.

## Maintaining the channel

The desktop directory contains game scripts, scenes, shaders and tests.
It is a source overlay for the asset-equipped development project.
Keep the original 6.1.0 executable matching base.sha256. Always build
cumulative patches against it with Godot 4.8 and the Windows Desktop preset.
Keep the RSA private signing key offline, outside source control. The
included public key alone cannot sign or change releases.

1. Apply game changes to the complete local project. Import with Godot 4.8.
2. Run `python publish.py NUMBER VERSION --base PATH_TO_ORIGINAL_EXE --project FULL_PROJECT_DIR --key PRIVATE_KEY_PATH`. Increase both serial and version.
3. Exercise the clean boot, staging, patched launch, corruption and interrupted
   launch cases using isolated data directories and desktop/tests/updates_test.gd.
4. Commit the source changes, content-addressed PCK and latest.json together
   to windows. Never overwrite an existing content-addressed file.
5. Check the raw GitHub endpoints and test an upgrade from a previously
   installed copy. Allow for GitHub CDN cache propagation.

The signed message binds the channel, increasing serial, version, byte
count and SHA-256 digest. The game verifies the pack again before mounting
it. A trial that never reaches the main menu is skipped on the next launch.
A failed release should be corrected with a higher serial. Per-patch size
is limited to 100 MiB. Engine, bootstrap, signing-key and native changes
require a new standalone base. Licenses are in notices/.
