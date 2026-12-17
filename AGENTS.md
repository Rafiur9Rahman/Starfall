# Project
Active work is **Starfall 3D** in Godot 4.7.2. Project Manager Run and F5
launch `room_3d/room.tscn`. F6 on that scene and `Starfall.exe`
also work. Solo and co-op use separate saves in the existing profile folder.

# Working on the 3D demo
- Use the file map in `room_3d/README.md` for the affected system.
  Read `STARFALL_CONTEXT.txt` for the latest handoff.
- Prefer the local `oracle_godot` tools. Look up a specific 4.7.2 member
  with `godot_reference` when an engine detail is uncertain.
- Run `godot_checks` for the affected scope and `godot_playtest` for feel
  or controller changes. Check the measurements and any review flags.
  Request screenshots only where the picture matters. For command-line
  equivalents and custom routes see `tools/astra/README.md`.

# How to work with me
- Explain the reasoning behind any non-obvious code decision. I need to
  understand it, not just run it.
- Before any change touching more than one file or system, give me a short
  plan and wait for me to agree. Don't scaffold first.
- Don't rewrite working code unless I ask.
- Prefer small, testable changes over large ones.
- If something is a quick hack rather than the proper solution, say so
  explicitly and tell me what the proper version would be.
- No magic numbers. Name constants and put tuning values somewhere I can find.
- If I'm about to do something that'll bite me later, tell me. Honest
  pushback is welcome.

# Where things are
- `HANDOFF.md` — current status, what's done, what's open, key commands.
- `docs/STARFALL_ROADMAP.md` — Starfall design direction and milestones.
- `docs/STARFALL_DEV_LOG.md` — decisions, test results and benchmarks.
- `ideas.txt` and `docs/STARFALL_*` — game design and future plans.
- `tools/starfall/build_launcher.ps1 -DesktopShortcut` rebuilds Starfall.exe.
- Godot 4.7.2 (not on PATH): `~/Desktop/Godot_v4.7.2-stable_win64_console.exe`
  (moved here from `~/Downloads/...` on 2026-09-04; the old folder still holds
  a console wrapper with no main binary, which fails with a misleading
  "Main executable not found")
- `node tools/astra/check.mjs all` runs Starfall checks in a temporary profile.
- `node room_3d/party_check.mjs` tests multiplayer in separate local profiles.
- Full command list in `HANDOFF.md` § Commands.
