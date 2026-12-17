# Starfall 3D handoff

_Last updated 17 December 2026_

## Open the current game

Double-click **Starfall** on the desktop or open `Starfall.exe` in the project
root. It runs the current source with Godot. To edit the game, open
`D:\Programs\Starfall\project.godot` in Godot 4.7.2 and press **F5**.
The main scene is `room_3d/room.tscn`. Start with the
[quick guide](README.md) and [current context](STARFALL_CONTEXT.txt).

## Current build

- Town 1 supports solo play and one host with up to three guests. The
  Sleeping Stag is the starting lodge. The Adventurers’ Guild offers
  registration and a shared five-apple order. The Northern Road stops
  at the damaged bridge.
- Visit The Starling, Honey Loaf, Ink & Quill, Tide & Tea and the four
  Artisan Row workshops. Toma remembers your conversations. Other
  residents have daily routines. Time and weather affect activity,
  music and ambient sounds.
- Use matching builds with party protocol 10. The host saves the town.
  Solo story version 8 and co-op world version 7 migrate older records.
  Windows keeps `%APPDATA%\Godot\app_userdata\Oracle Inc` for compatibility.
  Leave guest keys and saves in place. Keep them out of builds and Git.
- [Ideas](ideas.txt) and the [roadmap](docs/STARFALL_ROADMAP.md) separate
  playable content from future origins, professions and dungeons.
  See the [development log](docs/STARFALL_DEV_LOG.md) for test results.

## Still to verify

Rebuild the desktop releases before sharing. Older Phase 9 downloads
use protocol 4. Verify Windows and macOS on separate machines, including
a host restart and guest rejoin. Native Mac testing remains open.
Use a trusted private network. Keep the game port off the public internet.

## Commands

Rebuild the Windows launcher after cloning or moving the project.
It uses the .NET Framework compiler and both Godot 4.7.2 Windows
executables on the desktop. The generated launcher stays local.

```powershell
.\tools\starfall\build_launcher.ps1 -DesktopShortcut
```

From the project folder on the development PC, run the Starfall checks
and the separate four-player test in disposable profiles.

```powershell
node tools/astra/check.mjs all
node room_3d/party_check.mjs
```

For distribution, use Python 3.11 or later and the Godot 4.7.2 console
executable on the Desktop. These paths work on the development PC. If
the temporary download is cleared, download the [official 4.7.2 templates](https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz)
again and point `$templates` to the archive. The builder checks its SHA-256
and extracts the required templates in a disposable profile.

```powershell
$python = Join-Path $HOME ".cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe"
$templates = Join-Path $HOME "AppData/Local/Temp/StarfallExports-4.7.2/Godot_v4.7.2-stable_export_templates.tpz"
& $python -B tools/starfall/build_desktop.py --templates $templates
& $python -B tools/starfall/test_desktop.py build/Starfall-0.9.0-Windows-x64.zip build/Starfall-0.9.0-macOS-Universal.zip
```

See [the Starfall file map and tests](room_3d/README.md#development-notes)
and the [controller routes](tools/astra/README.md) for focused checks.
