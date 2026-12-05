# Getting Phantom Protocol onto Steam

The game is self-contained (no network, no accounts, saves in the user data
folder), so most of the work is packaging. This is the checklist.

## Already done

- Windows (x86_64), macOS (universal) and Linux (x86_64) export presets in
  `export_presets.cfg`; `tools/export.sh` builds all three.
- GitHub Actions builds and tests every push and keeps the builds as artifacts.
- Keyboard, mouse and controller support with rebinding, hot-swapped button
  prompts and vibration. Godot reads Steam Input's XInput emulation without
  any extra code, so Steam Deck and most pads work as they are.
- 16:9 pixel-perfect scaling to any resolution, fullscreen or windowed.
- Pause, options, three difficulty levels, checkpoints, full campaign flow.
- Original assets throughout; the one third-party file is an OFL font.

## To do before submitting

1. **Steamworks account and app**: pay the Steam Direct fee, create the app,
   note the App ID.
2. **Code signing**
   - macOS: the export is ad-hoc signed, which Gatekeeper blocks on other
     machines. Export on a Mac with a Developer ID certificate and notarise
     (set the identity and Apple team ID in the macOS preset), or sign the
     exported app with `rcodesign`. Steam itself does not require
     notarisation, but players launching outside Steam will.
   - Windows: optional. An unsigned exe shows a SmartScreen prompt when run
     outside Steam.
3. **Windows icon and metadata**: install `rcedit` and point Godot at it
   (Editor Settings, Export, Windows), then turn on "Modify Resources" in the
   Windows preset so the exe carries the icon and version.
4. **Depots**: one depot per platform. Upload `build/windows`, the unzipped
   `.app` from `build/macos`, and `build/linux` with SteamPipe (`steamcmd`
   and an `app_build.vdf`). Set the launch options to
   `PhantomProtocol.exe`, `Phantom Protocol.app` and `PhantomProtocol.x86_64`.
5. **Steamworks SDK (optional)**: achievements, cloud saves and rich presence
   need the GodotSteam extension. The hooks are easy to find: stage results
   are recorded in `G.record_result`, shards in `G.add_shard`, endings in
   `G.after_stage`. For cloud saves without the SDK, enable Steam Auto-Cloud
   on the save folder:
   - Windows: `%APPDATA%/Godot/app_userdata/Phantom Protocol/`
   - macOS: `~/Library/Application Support/Godot/app_userdata/Phantom Protocol/`
   - Linux: `~/.local/share/godot/app_userdata/Phantom Protocol/`
   (file `save.json`). Setting `application/config/use_custom_user_dir` in
   `project.godot` gives it a cleaner path first.
6. **Store page**: capsule art, at least five screenshots (press F12 in game
   to save one), a trailer, description, content survey (violence: mild,
   non-graphic), supported languages (English).
7. **Steam Deck**: runs through the Linux build or Proton; text is drawn at
   16 px on a 480x270 canvas and scales cleanly to the Deck's 1280x800.
   Request verification once the build is up.
8. **Human playtest**: the automated bot proves every stage can be finished;
   it does not judge difficulty. Have a few people play start to finish and
   tune guard counts and par times from what they report.

## Suggested achievements

One per stage cleared, one per ending, all 21 shards, a no-alert run of each
stage ("Ghost"), an S rank on every stage, finishing on PHANTOM difficulty,
and beating Kurobe without firing a shot.
