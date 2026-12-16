# Project
Active work is **Starfall 3D** in Godot 4.7.2. Launch `room_3d/room.tscn`
with F6 or `Play FULL 3D Room.cmd`. F5 opens the separate 2D campaign
(AStarGrid2D). Keep their save data and changes separate.

# Working on the 3D demo
- Use the file map in `room_3d/README.md` for the affected system. The
  campaign design and architecture docs are for 2D work.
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
- `docs/ARCHITECTURE.md` — milestone tracker + architecture rules.
- `Oracle_Inc_Complete_Game_Design.md` — design source of truth.
- Godot 4.7.2 (not on PATH): `~/Desktop/Godot_v4.7.2-stable_win64_console.exe`
  (moved here from `~/Downloads/...` on 2026-09-04; the old folder still holds
  a console wrapper with no main binary, which fails with a misleading
  "Main executable not found")
- `node tools/astra/check.mjs all` runs the 3D suites, campaign and smoke in
  a temporary profile. The campaign tests overwrite saves in their profile.
- Full command list in `HANDOFF.md` § Commands.
