# Oracle Inc. — session handoff

_Last updated 16 December 2026_

## Active work — Starfall 3D

**Current state.** [Town 1 through the day](room_3d/README.md#town-1-through-the-day)
adds a 24-minute day, a weather forecast and a separate saved co-op world.
One player hosts up to three guests on a trusted network. The owner uses
Continue hosting. Guests can Rejoin last host. Keep guest profile keys
private. Closing the host pauses the world. All peers need protocol 4.
The host keeps the co-op checkpoint in `user://starfall_coop.json`. Solo
checkpoint version 2 still reads version 1 and can now store its own clock.

Phase 8 adds [the backpack and trading](room_3d/README.md#phase-8--backpack-and-trading).
Press Y or I to open the bag or a nearby seller’s counter. Six sparkling
baskets supply three free goods. Mara and Toma buy goods and sell two
items each. Player trades require both friends to confirm the same offer.
Co-op wallets and bags persist on the host with the shared market progress.

Phase 7 adds [character creation](room_3d/README.md#phase-7--choose-a-character)
above Play solo. Six quick picks and eight outfits share the same player
rig. The local profile is `user://starfall_character.cfg`. Profiles stay independent
of the items a player owns.

The two streaming passes cover 1,013 repeated
placements and 34 district groups. The map is still 300 × 210 m. View
distance is local to each player and sprint speed is 7.35 m/s. The final
pass prepares scenery at the door and reuses the road surface. See the
[loading results](docs/performance/2026-12-16-loading.md) and the
[Starfall development log](docs/STARFALL_DEV_LOG.md) for checkpoints,
measurements, test results and open work. The earlier phase notes below
are retained for context.

The Phase 8 checkpoint is on `codex/starfall-phase-8-backup`. Neighbour
stories remain on hold per [the design discussion](ideas.txt).
When editing the road layout, follow the
[mask regeneration steps](room_3d/README.md#door-crossings-and-startup-16-december-2026).

Run `Play FULL 3D Room.cmd` or press F6 on `room_3d/room.tscn`. The shop,
Lantern Market, Central Square, riverside, Mara, Toma and Coin are playable.
See [3D controls and systems](room_3d/README.md) and [playtesting](tools/astra/README.md).

Phase 2 covers the controller camera. Start at 13 m with a 2.4–22 m range.
Tap or hold LB to zoom out and RB to zoom in. Click R3 to face along the
character's heading while preserving zoom. The right stick controls the
view. Outdoor scenery stays solid, even when it hides the player.

The Phase 1 `oracle_godot` door test measured 3.43 m minimum lens distance
at 10.7 m selected. The Phase 2 repeat held 13 m at 13 m selected through
the doorway and on the route to Central Square. The town check also crosses
both ways at a custom zoom and samples 2,916 camera poses.

The player chose manual camera control after trying the Phase 2.5 fade.
The outdoor fade shader has been removed. Keep the indoor wall cutaway.
On exit, the camera looks down the street once under cover of the existing
transition. Held movement continues straight through until release or steering.
The optional `--visibility` town test checks both blocked and clear angles
at four landmarks. Use `--capture` to inspect the doorway and dialogue.

The [camera and street research](docs/STARFALL_CAMERA_RESEARCH.md) records
the player's route, five references and the west corner sightline estimates.
The original streets felt cramped. Phase 5A opens the western river corner,
widens the market and adds two crossings. Keep the player's manual camera.

The Oracle keeps the crescent hood and glowing eyes. The shorter split coat
opens independently at each knee, and the cape stays above the boots during
the run. Movement speeds, stick response and turning are unchanged. The
room check covers foot contact, run poses, coat movement and seated clearance.

Phase 4 is backed up on `codex/town-1-phase-4`. All six neighbours use solid bodies.
They anticipate passes, wait at crossings or in narrow gaps and return to
their routes. See `room_3d/pedestrian.gd` for clearance and timing. The
`market` input route reached Central Square at 13 m zoom with a minimum
centre distance of 1.16 m, previously 0.15 m. Town tests cover contact,
head-on passes, overtaking, a lamp, an occupied corner and a blocked lane.

Phase 5A is on `codex/town-1-phase-5a`. The 300 × 210 m plan in
`room_3d/town_layout.gd` drives paving, bridges, river rails and the
north-up outdoor minimap. The six new destinations have exterior models.
Use the standard town suite for three capsule sweeps per road segment,
or `--expedition` for a continuous controller run through both bridges
and Festival Green, returning to the shop. Additional district detail
and a wider population are later phases. See the 3D README for routes.

## 2D campaign — opening visuals paused for review

The title screen, opening shop and Mara's first reading have a visual pass.
The user's next decision is whether to keep this look. The mentor story,
favour and return visit remain unimplemented. Market Street is still paused.

The shop camera keeps the windows and sign in view at spawn and centres the
conversation above the dialogue panel. The shop shader applies only to the
world. The HUD, dialogue, interaction ribbon and reading layout are shared
components, so their new appearance also carries into existing play.
Mara has the first illustrated portrait. Generation notes are in
`art/source/opening/visual_prompts.md`.

All 20 suites and world smoke passed. Windowed checks passed for the room
(81), continuous visit (37), framing (48) and opening layouts (16, also
checked with reduced motion). The visual audit stages the menu, dialogue
and reading at four UI scales. It does not play through a new story.

## Opening shop — furniture side approaches

The waiting-area planter blocks cell (2,10). The console now includes the
lantern row, leaving the evidence drawer accessible from the west. Both use
the same grid for collision and navigation. The two outer waiting-chair
aisles draw standing actors above the arms from seat height southwards.
Seated occupants stay behind the arms.

The room audit now runs 81 checks and records 31 windowed captures. The
new probes stage the player on clear floor and walk into each edge. Review
captures 05 and 15–23 for the side approaches. Physical controller testing
remains open. Market Street is still paused.

**Save warning.** `test_time.gd` and `test_save.gd` delete files in
`user://saves`. Run the suite with a disposable user profile. On Windows,
set the test process's `APPDATA` to a fresh temporary directory and confirm
Godot creates its log there before running the suite.

## Previous verification — 6 September 2026

Final verified checkpoint: all 20 suites PASS; room_audit 68/68;
opening_loop_audit 37/37 (headless and refreshed windowed captures);
shop_framing_audit 48/48 windowed; world_smoke OK. `git diff --check` is clean
and the shop manifest parses. The intentional corrupt-save diagnostics remain;
the former ledger fixture mount warning is fixed. No commits were made.

## Reported cupboard blockage and chair occlusion

The user's four screenshots reopened room acceptance. The cupboard collision
extended through x=112 although its art ends at x=96, blocking the clear floor
at x=104. `CUPBOARD_FOOTPRINT` now ends at x=96. Chair foreground rails also
used an unconditional top layer, hiding standing actors south of the chairs.
The shop now compares actor feet against named foreground depth baselines;
seated actors stay behind rails, standing actors in front stay visible. Light
overlays remain above the depth band, and room exit restores the persistent
player's normal depth. No art regeneration or town changes were needed.

Verification checkpoint: all 20 suites pass; room_audit passes 68 checks in
headless and windowed modes, with 21 captures. The four new captures are
`runtime_m22_fix_*.png` in the concept-art workspace. The cupboard-passage and
consultation-chair front views were visually reviewed. The earlier audit missed
these cases: it proves an input-driven desk route, while later isolated contact
and art checks stage positions; it is not a complete manual walkthrough.

The separate `tools/opening_loop_audit.tscn` now passes 37 checks with seven
windowed captures. It walks continuously from normal spawn through sign opening,
Mara's greeting, owner-chair sit/stand, reading/seal/reaction, departure and both
door round trips. Interaction uses input events; UI buttons are reached with
ui_focus_next and activated with ui_accept. No actors are teleported, no button
focus is assigned by the test, and no gameplay interactions are called directly.
This verifies engine input/focus routing, not physical controller hardware.

That loop exposed and fixed three more problems: player guidance routed through
empty waiting chairs (now snapshots/blocks/restores all four chair cells); sign
hints stayed stale and menu-close hints vanished (text refresh and lock-aware
restoration); the ledger covered Mara's response (live-client sealing now closes
it before the dialogue). Menu-only readings keep their results page. Simulation
and appointment rules are unchanged. Captures: `runtime_m22_opening_*.png`.

The owner chair now exposes a work route: E sits/stands; R (controller Y) opens
the Prophecies ledger while seated. Closing it preserves the seat. The seated
hint advertises the action; waiting chairs cannot open desk work. Default keys
remain in Settings.GAME_ACTIONS, like the existing exploration bindings.

Ledger views now establish keyboard focus on their active tab/template control.
The ledger test fixture was repaired to mount deferred and await ready, removing
its old busy-parent warning and adding real in-tree focus checks.

Framing is now separated from interface scale. At 0.8 UI scale, the world had
shrunk into the top-left 1024x576 of a 1280x720 window. `_fit_stage()` now cancels
the window's UI scale on the world container only, keeps its native 320x180
viewport and whole-screen-pixel zoom, and centres any letterboxing. Controls
still honour interface scale. `shop_framing_audit.tscn` passes 48 checks across
1280x720, 1600x900 and 1280x800 at 0.8/1/1.25/1.5 UI scale, with 12 captures.
Representative `runtime_m22_framing_*.png` are in the concept-art workspace;
the 80% and taller-window captures were reviewed. It changes only the test
window in memory, not settings.cfg.

Remaining room priorities include physical controller testing
and eventual remapping of exploration bindings. Market Street
remains paused. All new work remains uncommitted. Restart an already-running
debug game before testing these source changes; existing processes keep old code.

## Previous checkpoint — 2026-09-05 23:43 · M22 seated client art complete

Per the user's direction, **all work outside the opening Oracle shop is paused.**
The previously completed `street_shopfronts_01` remains safely present in the
working tree as M21 chunk 1 of 7, but it is not the active task. The active work
is M22: make the starting room visually coherent and physically trustworthy.
Nothing in M21 or the older town systems was reverted.

| Commit | Milestone | What |
|---|---|---|
| `6a48812` | M16–M19 | town districts, atmosphere, world integrity, shop production art |
| `15cdc65` | M20a | field operation sites |
| `672325a` | M20b | full field-site set + opening hours |
| `7724912` | M20c | dossier snapshots, town rites, unreachable-temple fix |
| `78d1eaf` | M20d | balance sweep + named verdict thresholds |
| `11df9fe` | M20e | whole-room reachability, 2 map fixes, street chunk plan |
| `08dd7b2` | M20f | exposure reachability measured and guarded |
| `989b59d` | M21/M22 | first street chunk + beginning-room chair, access and HUD pass |
| `9e7e0f7` | M22 | beginning-room audit harness |
| `aa09ace` | M22 | location card cleared below the concept HUD |

**What landed in the room.** The consultation desk's old 6×3 collision sealed
off its owner side, and the adjacent west fixture closed the only possible
route. The desk is now a 6×2 tabletop footprint at rows 5–6, cell `(7,4)` is a
clear west passage, and cell `(10,4)` / world `(168,72)` holds a newly generated
red owner chair. Its `Seat` interaction says “Sit at your desk”, faces the
Oracle down toward the client, and stands the player into the west lane.

Every `Seat` now also owns a small `StaticBody2D` base on dedicated physics
layer 6. The player's mask includes that layer, so the first waiting chair and
the desk chair block walking at their painted bases. Clients retain their old
world-only mask and still reserve/snap into the navigable seat cells. This
separates actor pathing from player furniture collision without duplicating the
room's navigation map.

The old full-width text tracker was replaced by a transparent, centred HUD row
matching the approved gameplay concept: a compact time plaque plus individual
coin, insight, action, credibility and suspicion icon chips. Values remain
live, code-native labels; the six original SVG icons are under `art/ui/hud/`.

**Evidence.** The chair layers pass exact 32×48 RGBA/alpha checks (43-colour
body, 17-colour foreground). `test_navigation` now proves the route reaches the
owner seat, the real player body hits a waiting chair, all three seats work,
and their prompt/facing contracts hold. `world_smoke` proves the chair art,
route, sit/stand flow and physical collision in the mounted game. All 20 suites
and world smoke are green. Live captures are archived as
`runtime_m22_shop_*.png` in the concept-art workspace.

**Room audit harness (M22, done).** `tools/room_audit.tscn` is the repeatable
room-only verification run. It starts the player at the shop's **normal spawn**
and drives the real `CharacterBody2D` with real input along the desk route.
Later contact/art probes stage positions; only continuous walks demonstrate
reachability. **81 checks and 31 captures when run windowed.**

Stages: normal spawn -> walk to the owner chair (and assert the route never
crossed the tabletop) -> sit -> stand -> walk into the first waiting chair ->
sit in the right waiting chair to review the Oracle side pose -> review each
named client in its waiting and desk orientations. Then every
`Interactable`/`Seat` in the room is audited against the three questions:
reachable, prompt present, and the real probe names *that* object from beside
it. Finally the two top-of-screen overlays are checked for collision.

**Overlay collision (fixed 5 Sep).** The concept tracker (y 8..62) and the M17
location card (y 58..118) were overlapping by 4 px at rest and 6.4 px mid-slide,
and since the card is declared after the HUD in `Overlays` it drew over the
tracker's chips on every room entry. The card's rest band moved to 72..132.
`room_audit` now asserts they never intersect, measuring the card's worst case —
its rest rect expanded upward by `SLIDE_OFFSET`, read from the constant. Note
the check must let the slide finish first: measuring mid-slide and then
expanding double-counts the offset and reports an overlap that is not there.

**Dedicated seated Oracle art (done 5 Sep).** Generated one identity-locked
two-pose source from the shipped Oracle walkcycle and the live desk/waiting
captures. The generator returned a baked light checkerboard; the retained
`normalize_oracle_seated.py` removes only its border-connected neutral backdrop,
normalizes both poses with one scale and y=31 baseline, maps colours through the
shipped Oracle palette, and emits `oracle_seated_sheet.png` as 96×32 RGBA:
front/down, left, and an exact mirrored right pose. The runtime sheet has 105
colours and genuine alpha.

`Player._apply_frame()` now swaps to the seated sheet while a chair owns the
player and selects the frame from that chair's authored facing. Standing,
teleporting and forced seat cancellation restore the untouched 3×4 walkcycle.
`room_audit` adds a side-chair stage and two pose assertions; the later
furniture and client-art stages bring the complete room audit to 63 checks.
`test_navigation` covers both the sheet swap and restoration, and `world_smoke`
guards the front/side selection in the mounted game. The two approved live
captures are `runtime_m22_oracle_seated_front_v01.png` and
`runtime_m22_oracle_seated_side_v01.png` in the concept-art workspace.

**Furniture-base review (done 5 Sep).** The tea table, right console and
back-room threshold already stopped the player at their painted contact edges.
The client-facing consultation chair did not have collision at all: its nav cell
must remain open because a `ClientActor` walks and snaps into that position, but
that had also allowed the player to walk through the chair.

`ClientDeskChairSolid` now provides the same 14×10 layer-6 physical base used by
interactive seats. Clients retain their walls-only collision mask. For player
route checks, `OracleShop.player_nav_path()` temporarily mirrors the chair into
the navigation grid, routing the player around it through the west desk lane,
then restores the shared grid so `ClientActor` can still reach the chair. The
room audit now drives the real body into all three furniture bases and the
north doorway, and its four native captures are archived as
`runtime_m22_furniture_*.png` in the concept-art workspace.

**Dedicated seated client art (done 5 Sep).** Mara Venn, Investigator Elian
Rook and Sister Calyx now each have an identity-locked 128×32 RGBA seated row,
ordered front/down, left, mirrored right and back/up. The initial two-pose
generation covered the user's front/side request but exposed a room-specific
need before integration: clients face up toward the Oracle at the consultation
desk, so v02 added a real back-facing pose rather than displaying a face in the
wrong direction.

`normalize_client_seated.py` removes the magenta generated backdrop, keeps the
largest connected figure per source third, uses each existing walk sheet as its
own palette source, preserves that character's established height, and places
all cells on y=31. Final sheet palettes are Mara 94, Rook 70 and Calyx 86
colours. `ClientActor` swaps to these four-cell rows only in seated states and
restores the original 3×4 walk sheet when standing. A save restored directly in
REACTING now explicitly reapplies its back-facing seated pose as well.

`test_client_lifecycle` guards all three sheet swaps, waiting direction,
standing restoration and desk direction. `room_audit` captures all six live
chair combinations as `runtime_m22_{mara,rook,calyx}_seated_*.png`; all were
reviewed against the approved chair foreground layers at native scale.

Two things the room audit taught us, both worth keeping in mind:
- The seat's solid base is 14×10 inside a 16 px cell, so a 9×6 body legitimately
  slips past it along the top/bottom ~3 px of the row. That is furniture, not a
  wall — but a collision check must approach on the seat's centre line or it
  measures nothing.
- The owner-desk route threads a **one-cell corridor at x=7** with ~3.5 px
  clearance per side. Any scripted walk through it has to align precisely; a
  loose deadzone or a diagonal press jams on the corner.

**Next exact task.** Follow the latest 6 September checkpoint above. The scripted
input opening loop, owner-chair work access, engine keyboard focus and the
window-size sweep are done; side-approach review remains. Do not resume Market Street.

## Where we are

**Milestones M0–M19 committed and pushed. M20's gameplay layer is complete
(field sites, town rites, dossier snapshots, balance instrumentation).**
Repo: <https://github.com/Rafiur9Rahman/oracle-inc> (private) · branch `master`.

- **M0–M10** — the full deterministic simulation backend (menu-driven originally,
  now headless): ContentDB, prophecy scoring + resolution, time/resources,
  appointments, prophecy builder, operations + evidence, weekly resolution
  breakdown, investigator chain, endings, versioned saves, settings, export
  preset. All pure/static systems on a `Campaign` object.
- **M11–M13** — the exploration layer: 320×180 SubViewport pixel pipeline with
  crisp UI overlays; `CharacterBody2D` player; `AStarGrid2D` shop navigation;
  the walkable oracle shop + back room; the ledger overlay (the old office
  management panels as an in-world menu); the client lifecycle FSM (a client
  walks in → waits → desk → consults → reacts to the sealed prophecy → leaves),
  persisted in `campaign.flags.npcs`.
- **M14** — the Lantern Market: a second walkable tiled location outside the
  shop, same nav standard, reached through the front door and back. Three
  examine-interactables plant story hooks (missing archivist, permit hearings).
- **M15a** — ambient street life: `AmbientNpc` (IDLE↔WALKING wander FSM, local
  RNG, walls-only collision, no save state) spawned into the Lantern Market by
  `MarketNpcSystem`; `Room.is_walkable()`; nearest-facing interaction pick
  (`Player.nearest_interactable`, replaces first-overlap).
- **M15b** — the street informant: a nameless `Informant` (Area2D) fixed in the
  Lantern Market sells a **prophecy dossier** (`InformantSystem`, `INTEL_COST`
  coin, one per prophecy, stored in `flags["dossiers"]`). `informant_panel`
  overlay lists eligible (sealed, unresolved) prophecies with buy buttons;
  `prophecies_panel` then shows a Difficulty/Exposure/odds block for bought
  prophecies. Not Orso — he stays a scheduled client. See `docs/ARCHITECTURE.md`
  §§"Ambient street life (M15a)" / "The street informant + prophecy dossiers".
- **M16–M17** — the approved shop and three town concepts are connected as
  playable static-background rooms, with hand-authored collision/navigation,
  ambient crowds, rain/lamp atmosphere, location cards and readable exits.
- **M18** — corrected the major art/collision mismatches, aligned the back-room
  transition with its visible door, and added reusable player/client seating in
  the shop. The real player body, seat occupancy and town route are covered by
  automated tests and the world smoke scene.
- **M19 shop environment complete** — all eight production-art chunks pass the
  frame, palette, alpha, layer, collision and live-capture gates documented in
  `docs/ART_DIRECTION.md` and `art/source/shop/asset_manifest.json`: cupboard,
  rain windows, notice/back-room wall, consultation desk, waiting nook,
  evidence/coin workstation, continuous floor/runner, and the final edge/light
  integration. Both chairs and every named shop interaction remain usable.
  Character-specific seated frames remain a separate open polish item.

- **M20 — field sites.** The town's first real gameplay hook. An operation can
  be run **in person** at the district that owns it, through the same
  `OperationSystem` the ledger uses — same coin, same action points, same
  success chance — but it leaves half the evidence
  (`FieldSiteSystem.IN_PERSON_EVIDENCE_SCALE`). Three sites are authored:
  `permit_office`→`bribe_official` (phases 0–3), `market_stalls`→
  `gather_information` (0–1), `square_notice_board`→`spread_rumour` (3–5).
  `forge_letter` stays ledger-only on purpose.
  **Hours are load-bearing:** travel costs no phase and no action points, so
  without them a site would beat the desk every time and the City tab would be
  dead weight. No phase has every site open, and a test asserts it. A shut site
  says "(closed)" in its world prompt and its panel names when it reopens.
  Adding a site is a row in `FieldSiteSystem.SITES` + a `FieldSite` node in the
  room scene, no new code. See `docs/ARCHITECTURE.md` §"Field sites (M20a)".

- **M20c — town rites + dossier snapshots.** The square and the temple now do
  something. A **rite** is the non-operation half of the town: no coin, no
  evidence, cannot fail, and it changes how the city *reads* the result rather
  than the odds. `temple_reading` (2 insight, 1 action) widens what counts as
  fulfilment; `square_proclamation` (1 action) amplifies credibility **and**
  suspicion from the verdict, so a proclaimed failure is worse than a quiet one.
  `ProphecySystem.resolve()` gained two defaulted parameters for this and
  `ResolutionReport` gained `notes`. The informant's dossier is now a reading
  frozen at purchase (it used to recompute live, so one buy gave permanently
  self-updating odds); he sells a fresh one once operations have moved the
  situation.
  **Also fixed a real pre-existing bug:** all 30 cells of the temple garden were
  walled off by M18's canal correction, so the old "Approach the temple" examine
  could never be read and an ambient NPC was spawning into a sealed pocket. The
  temple's garden footbridge is now a canal crossing.

> **Gotcha 2:** a GDScript *parse* error in a suite reads as a hang in the
> runner, not as a failure. If `run_all` stops responding, suspect a parse error
> first. `for step in [Vector2i.RIGHT, ...]` leaves `step` untyped, so a
> following `var n := c + step` will not compile — type the array.

**Test status:** 20 headless suites green (`res://tests/run_all.tscn`) +
`res://tools/world_smoke.tscn` green. M18 adds visual-solid regression points,
real `CharacterBody2D` collision, player sit/stand, occupancy and seated movement
locking to `test_navigation`, plus the live chair flow to the smoke route. M20
adds `test_field_sites` (both routes compared on one seed, delayed resolution,
save round-trip, pre-M20 save compatibility), permit-office reachability in
`test_navigation`, and the live field-site leg in the smoke route.

> **Gotcha:** new `class_name` scripts aren't visible to headless
> `run_all.tscn` until the class cache is rebuilt. After adding one, run
> `"$GODOT" --headless --editor --quit-after 200` once before the tests.

## Character art — DONE

The four AI concept walkcycles are wired in as in-game sprites:
`art/characters/{oracle,mara,rook,calyx}_sheet.png` (96×128, 3 cols × 4 rows =
down/left/right/up, col 1 idle). Regenerate with `tools/make_char_sheets.py`
from `D:\Programs\Oracle inc concept art\` (outside the repo). Still
placeholder-grade (mechanical downscale, not hand-pixelled).

The playable Oracle also has an approved dedicated seated sheet:
`art/characters/oracle_seated_sheet.png` (96×32, front/left/right). Rebuild it
with `tools/art/normalize_oracle_seated.py`; provenance and pose contracts live
in `art/source/characters/asset_manifest.json`.

## Environment/background art status

The concept folder also has environment art:
`oracle_shop_empty_concept_v01.png`, `town_market_street_concept_v01.png`,
`town_central_market_square_concept_v01.png`,
`town_civic_temple_quarter_concept_v01.png`, plus `TOWN_CONCEPT_NOTES_v01.md`.

The concepts are now wired as static prototype backgrounds (M16). M18 tightened
their physical alignment, but they still contain baked props, lighting and
weather. The M19 shop environment slice is now complete: the cupboard, rainy
windows, notice-board/back-room-door wall and consultation-desk chunks have
passed their grid, palette, alpha, layer, collision and in-engine gates. The
waiting nook has also passed, including two real seated-player/client captures.
The lower right-wall evidence/coin workstation is now approved too: both prompts
remain reachable, its console has art-aligned collision, and the corrected front
lip keeps the player readable. The continuous 320×144 floor/runner chunk is now
approved as well; it removes the remaining baked floor props and retires both
temporary copied-floor bridges without changing collision. The approved final
edge-depth and ambient-light pass now unifies cool rain spill and warm work areas
without changing gameplay. Reuse this pipeline on Market Street — but see
`tasklist.txt`: the Market Street rebuild is now sequenced *after* the town's
gameplay anchors (field sites, square/temple hooks), so the street gets painted
around anchors that are already proven in play rather than the other way round.
Do not call the remaining whole-room PNGs or generated source targets final
tiles or production art.

## Open follow-ups (not blocking)

- **Ambient NPC placeholder art** — three tinted Mara sheets read as "three
  Maras". Concept-art request logged: 1–2 generic townsfolk walkcycles + the
  cloaked informant, to `Oracle inc concept art/NPC_ASSET_NOTES_v01.md` spec.
  Drop-in via a `SHEETS`-style map when they land.
- **`IN_PERSON_EVIDENCE_SCALE` is unplayed.** 0.5 is a first guess. It has never
  been through a full seven-week scenario, and with the hours it is the main
  dial deciding whether field sites or the ledger dominate. Tune it after a
  playthrough; it is deliberately expressed in exactly one place.
- **Site hours are unplayed too.** The three `open_phases` tables were chosen so
  the routes trade against each other, not from playtest data. They sit in the
  same authored table as the evidence scale so both retune together.
- **Do not give `forge_letter` a field site** without re-running
  `tools/balance_sweep.tscn`. It is the only operation a site-using player still
  pays full evidence for, and it is the only reason such a player can be exposed
  at all: with a site, their peak trail drops to 0.485 against a 0.60 threshold
  and exposure becomes impossible. Enforced by a test, explained at the top of
  `FieldSiteSystem`.
- **Three measured balance problems, all pre-M20** (see CHANGE_LOG "M20d" and
  `tools/balance_sweep.tscn`): **exposure never fires** (0.1% of resolutions at
  best; needs evidence > `EXPOSURE_THRESHOLD` 0.60, the highest any strategy
  reaches is 0.53, so the game's central threat is dead content); **operations
  are coin-negative** (doing nothing ends richest, 95 coin vs 33), the same
  finding as the M1 sim work; and **endings never vary** (forgotten_street_teller
  in 200/200 runs for every strategy). All three need design calls, not code.
- **Rite numbers are unplayed** — `TEMPLE_INTERPRETIVE_AID` (0.25) and
  `SQUARE_PUBLICITY` (1.6) are first guesses, same caveat as the field-site
  numbers. All the town's tuning sits in authored tables so it retunes together.
- **Code-health #4/#5** from the M15 pre-review are still open (defensive
  nav-cell clear on despawn; `ClientActor._greeting` dead ternary + hardcoded
  Mara line). Neither was in M15 scope.
- Captain Orso Vale's loyal-informant-vs-smuggler arc (design doc §Characters)
  is untouched — a later dedicated milestone, not this nameless street contact.
- **Remaining client art** — Oracle, Mara, Rook and Calyx have dedicated seated
  sheets. Other client identities still use the lowered/tinted fallback.

## How to work here

- The user explicitly asked work to continue without waiting for milestone
  agreement. Still state the goal and acceptance criteria, use the smallest
  safe slice, run all tests, and report what changed.
- **Do not** restart the project, replace the architecture, or discard the
  prophecy / operation / evidence / event / ending / settings / save / testing
  systems. The M0–M10 simulation stays as the backend, untouched.
- **Do not** copy existing game assets or tilesets. Placeholder art until
  proven; original work only.
- Simulation systems (`scripts/systems/*`) never touch Control nodes.
- `GameState` is data only — everything round-trips through `to_dict()`/JSON.
- Content is `.tres` with `StringName` ids, validated by `ContentDB` on load.
- Deterministic seeded RNG via named sub-streams (`scripts/utilities/rng_streams.gd`).

## Commands

Godot 4.7.2 is not on PATH. The working console pair is:
`~/Desktop/Godot_v4.7.2-stable_win64_console.exe`

> **Trap:** `~/Downloads/Godot_v4.7.2-stable_win64.exe/` still contains a
> console wrapper, but its main binary was moved out on 2026-09-04. Running the
> old path fails with `Main executable ... not found`, which reads like a broken
> install rather than a moved file. Delete that folder or ignore it; the Desktop
> pair above is the live one. `CLAUDE.md` / `AGENTS.md` were pointing at the
> dead path until 2026-09-05.

```sh
GODOT=~/Desktop/Godot_v4.7.2-stable_win64_console.exe
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --editor --quit-after 200
"$GODOT" --headless --path . --scene res://tests/run_all.tscn
"$GODOT" --headless --path . --scene res://tools/world_smoke.tscn
"$GODOT" --headless --path . --scene res://tools/room_audit.tscn   # oracle shop only, checks (exit 0/1)
"$GODOT" --path . --scene res://tools/room_audit.tscn              # same + 31 captures to user://
"$GODOT" --headless --path . --scene res://tools/opening_loop_audit.tscn # 37 continuous input checks
"$GODOT" --path . --scene res://tools/opening_loop_audit.tscn      # same + 8 captures
"$GODOT" --path . --scene res://tools/opening_visual_audit.tscn    # title, arrival, dialogue, reading
"$GODOT" --path . --scene res://tools/shop_framing_audit.tscn      # 48 scale/framing checks, 12 captures
"$GODOT" --headless --path . --scene res://tools/balance_sweep.tscn -- --seeds 200
"$GODOT" --headless --path . --scene res://tools/anchor_dump.tscn -- --location lantern_market
"$GODOT" --path . --scene res://tools/shot.tscn
```

Screenshots / saves: `~/AppData/Roaming/Godot/app_userdata/Oracle Inc/`

## Plugins installed this session

`claude plugin` marketplace `awesome-gamedev-agent-skills`
(`gamedev-skills/awesome-gamedev-agent-skills`), plus plugins `router` and
`godot` (Godot 4.7 skill set). Active from the next Claude Code launch — the
router should auto-load the relevant Godot skills when you start a task.

## Key files

| Area | File |
|---|---|
| Post-menu scene | `scripts/ui/game_root.gd` + `scenes/world/game_root.tscn` |
| Player | `scripts/player/player.gd` + `scenes/player/player.tscn` |
| Rooms | `scripts/world/room.gd` (nav), `oracle_shop.gd`, `back_room.gd`, `lantern_market.gd` |
| Client FSM | `scripts/world/client_actor.gd`, `scripts/systems/npc_schedule_system.gd` |
| Ambient NPCs | `scripts/world/ambient_npc.gd`, `scripts/systems/market_npc_system.gd` |
| Informant | `scripts/world/informant.gd`, `scripts/systems/informant_system.gd`, `scripts/ui/informant_panel.gd` |
| Field sites | `scripts/systems/field_site_system.gd` (catalogue + tuning), `scripts/world/field_site.gd`, `scripts/ui/field_site_panel.gd` |
| Town rites | `scripts/systems/town_rite_system.gd` (catalogue + tuning), `scripts/world/town_rite.gd`, `scripts/ui/town_rite_panel.gd` |
| Movement lock | `scripts/systems/exploration_system.gd` (static lock stack) |
| Ledger overlay | `scripts/ui/ledger_overlay.gd` + `scenes/shared/ledger_overlay.tscn` |
| Interactables / doors | `scripts/world/interactable.gd`, `door.gd` |
| Signals | `autoload/event_bus.gd` |
| Retired | `archive/retired_office/`, `archive/retired_greybox/` (`.gdignore`d) |
