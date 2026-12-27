# Project
**Starfall 3D** is the main game in Godot 4.7.2. We are building **Part 1,
Town 1 (A Living Capital)** for real solo and four-player play. Treat this
as the first playable release of the game. Project Manager Run and F5
launch `room_3d/opening.tscn`. F6 on `room_3d/room.tscn` is a direct
development entry. Use F5 or the matching build for the full title and menu. Solo and co-op use separate saves in the existing profile folder.

# Building Part 1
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
- You have standing authority to plan, implement and finish Starfall development
  across files and systems. Make routine design and engineering decisions,
  research, refactor, test, fix, export and back up without waiting for another
  sign-off. Keep going through each agreed goal. Share progress as you work.
- Follow my latest direction and the eight phases in docs/STARFALL_RELEASE_PLAN.md.
  Build Town 1 to a playable standard before expanding beyond it. If I request
  a review or pause, stop at that point. Ask only for decisions that genuinely
  require me, such as changing the game's direction or spending money.
- Protect existing work and solo and hosted saves. Back up before major changes,
  run checks in disposable profiles, keep useful changes small and testable,
  and log decisions, test results, limitations and handoff notes. Preserve
  unrelated files and keep other engine projects separate.
- If something is a quick hack rather than the proper solution, say so
  explicitly and tell me what the proper version would be.
- No magic numbers. Name constants and put tuning values somewhere I can find.
- If I'm about to do something that'll bite me later, tell me. Honest
  pushback is welcome.

# Where things are
- `docs/STARFALL_OPENING.md` — title film, welcome, C3 interface and checks.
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
