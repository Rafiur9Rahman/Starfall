# Starfall development log

[Play and test the 3D game](../room_3d/README.md) · [Roadmap](STARFALL_ROADMAP.md) · [Handoff](../HANDOFF.md)

Append a dated entry for each round of work. Record what changed, why,
what was tested and what remains open. Include a commit only after it exists.
The first entries reconstruct the project history from the working notes,
measured runs and Git checkpoints.

## From Oracle Inc. to Starfall

The [2D campaign](../CHANGE_LOG.txt) established the shop, market and
grid-based movement. The [2.5D shop](../prototype_3d/README.md) put the
illustration on solid furniture with a limited camera angle. Moving to a
fully modelled 3D room let players look around freely, walk up to furniture,
sit and stand beside the seat. The street added Mara, Toma, Coin and a
permit errand with a persistent solo save.

## 16 December 2026 — Movement and Town 1

| Milestone | What changed and what we learned |
| --- | --- |
| Phases 1–2 | [Isolated playtests](../tools/astra/README.md) caught the doorway zoom dropping to 3.43 m at a selected 10.7 m. The repeat held the new 13 m setting through the door and into Central Square. |
| Phases 2.5–3 | Players preferred manual camera control. We removed the outdoor fade, kept indoor wall cutaways and revised the running stride, coat and cape. The [street review](STARFALL_CAMERA_RESEARCH.md) informed the wider riverside corner. |
| Phase 4 · `25e615e` | Six market walkers gained solid bodies and learned to yield. Minimum centre separation on the market route rose from 0.15 m to 1.16 m. |
| Phase 5A · `96434fd` | Expanded the capital to 300 × 210 m with two river crossings, six district destinations and a north-up minimap. |
| Phase 5B · `98c1b2b` | Added gardens and an orchard, Festival Green, Artisan Row stalls, the harbour café and nine usable benches. Most buildings remain exteriors. |
| Phase 5C · `7795e3d` | Juno, Kit, Bram, Zella, Otis and Lyra joined the original six walkers. The routine test covered all 22 activity stops. The new residents have visual routines. Mara and Toma handle conversations and trade. |

## 16 December 2026 — Phase 6 and the new direction

Starfall became an original social RPG about sharing a town with friends.
Fortune-telling retired from co-op. The old solo prototype and the separate
2D campaign retain their stories. Professions, friendships, properties,
dungeons and progression between floors are design ideas for future work.
The longer-term goal is a world for up to twenty players.

**Playable co-op.** One host and three guests can join by direct IPv4 on a
trusted network. The host manages movement, seats, doors, resident routes
and the shared permit. Friends can split up between Market House and town.
Each keeps their own camera, Coin, discount and deliveries. The visit ends
when the host leaves. There is no persistent party world or public matchmaking.

**Verification.** Four local Godot processes shared a town. The test
rejected a fifth connection, filled a vacated slot and verified the solo
save byte for byte. The menu passed simulated controller and keyboard input
and layout checks at five sizes from 640 × 480 to 1960 × 920. A local test
does not establish performance across separate computers.

## 16 December 2026 — First scenery pass and sprint

Each device now loads repeated trees and cottages in 32 m squares. Low,
Medium and High select 64, 104 and 220 m respectively. Medium is the default.
Roads, landmarks, collisions and residents stay loaded so friends can use
different settings without changing the shared world.

At the opening market view, Medium reduced loaded trees and cottages from
455 to 249, median frame time from 4.69 to 4.24 ms and draw calls from
3,189 to 2,900. These are medians of three runs at 1280 × 720 on an RTX
4080 SUPER. Gains varied by district. Total memory savings remain unproven.
See the [benchmark and test commands](../room_3d/README.md#market-benchmark-16-december-2026).

Walking stayed at 2.65 m/s. Sprint rose from 4.9 to 7.35 m/s. The faster
run initially failed a sharp turn and caused 0.272 m of drift when passing
a walker. After tuning, the head-on and overtaking checks measured zero
drift with the original thresholds. Controller, door and market routes
were exercised at 13 m zoom.

**Passed** — 352 checks across the room (84), town (201), expedition (40)
and routines (27), plus 11 scenery checks. Phase 6 and the first scenery
pass were local work at this point. The latest Git checkpoint was Phase 5C.

## 16 December 2026 — Streaming across Town 1

**Decision.** Keep the map at 300 × 210 m. The [roadmap](STARFALL_ROADMAP.md)
now connects everyday town life to preparing for expeditions, exploring
dungeon floors with friends and bringing discoveries back to residents.
That is the direction for future work. The four-player cap and the current
activities are unchanged.

**What changed**

- Profiled the market, orchard, Willowbank, Festival Green, harbour,
  Artisan Row, observatory, bridge and windmill, then returned to the market.
- Moved crop rows, gardens, willows, orchard trees, lamps, benches and stalls
  into the existing 32 m grid. The stream now covers 1,013 placements.
  Another 34 tasks assemble landmarks, fair attractions, café sections,
  piers, boats, field furrows and other one-off scenery near the player.
- Kept the shared survey and physical world in place. A device may unload
  a café while another player is sitting outside it. Its seats, collision,
  map footprint and the host's resident routes still exist.
- Grouped painted geometry on buildings, bridges and resident joints.
  Separate lit surfaces preserve the warm windows and lanterns. Near the
  player, characters keep their usual animation rate. Beyond 54 m, walking
  poses update about 12 times per second. Nearby boats, fountain spray,
  windmill and carousel animate while the player is outside.
- Fade all 86 outdoor point lights over 36–50 m. Their visible lamp models
  stay opaque. The water keeps its original reflection map. Interior lamp
  flicker stops outdoors. Hidden party members skip pose updates while
  their movement still synchronises.

**Issues found during testing**

- The original unload hook tried to bind a dictionary method directly.
  It left a freed animation node registered. A one-shot exit callback now
  removes each entry. The reload check verifies all twelve boats and three
  animated landmarks return exactly once.
- The door spill was created separately from the street lights. The new
  light check found it still active at a distance. It now uses the same
  fade settings as the other lights.
- Equal-distance parts now follow build order so the café walls precede
  the roof. A longer view selected outdoors waits for its new area before
  moving the far plane. Shrinking the view applies immediately.

**Verification**

- All 352 room, town, expedition and routine checks passed. The 24 scenery
  checks passed, including rapid setting changes, unloading indoors,
  re-entry, stable collision bodies, benches, reflections and minimap.
- Four rendered obstruction and four reveal checks passed. Scripted
  controller, door and market routes held 13 m zoom. The market run's
  closest walker was 1.16 m away.
- Four independent Godot processes played together on loopback. One guest
  explored Windmill Farm on Low while the host stayed at Toma on Medium.
  The host also simulated walkers from indoors. Shared market state,
  independent wallets, seats, rejoining, fifth-player rejection, host
  shutdown and byte-for-byte solo save isolation passed.
- On Medium, median frame time fell from 4.72 to 2.95 ms at the market and
  from 4.98 to 2.83 ms at Festival Green. Scene construction fell from
  766.57 to 640.29 ms. Opening scene nodes fell from 7,014 to 4,314.
  [Measurements and limits](performance/2026-12-16-town.md) ·
  [168 raw views](performance/2026-12-16-town.tsv) ·
  [Passing test output](performance/2026-12-16-checks.md)

**Still open.** The first rendered view can hitch, and some jumps between
districts have slower peak frames. A job already in progress can run past
the soft time budget. The ground, central storefronts, collision, shared
simulation and reusable models are still resident. Measure real crossings,
whole-process memory and lower-spec hardware before extending the map.
The multiplayer test ran on a single PC. A multi-machine test remains open.
These changes are local. The last recorded remote checkpoint is Phase 5C.

## 16 December 2026 — Shop exits, startup and GitHub backup

**Backup.** Created `codex/starfall-phase-6-town-streaming` from the
Phase 5C checkpoint. Commit `c967e4c` preserves earlier campaign work
and the 2.5D prototype. Commit `d5e0c74` preserves 3D multiplayer, the
first two streaming passes, project tools and history. Verified both on
the new GitHub branch before tuning. The older branches remain intact.
The project's ignore rules leave the Godot cache and offline source PNGs
on the workstation. The runtime art, prompts and manifests are tracked.

**Why the benchmark changed.** The earlier 223.54 ms maximum included
the first render after a direct jump to town. A separate timing route
now measures the shop's first frame and subsequent real door crossings.
A restored copy of the backup received the same timing probe. The new
test used the existing map and view settings.

**Changes.** Stored the road mask with a survey key and an automatic
fallback. Prepared nearby scenery while the local player opens the door.
Rendered one tiny sample of the outdoor materials at startup. Reused a
single mesh for 77 windows on four landmarks and avoided duplicate
vertex reads when grouping repeated geometry.

**Results.** Across three launches per build, the median first shop
frame fell from 744.58 to 604.88 ms and the first street frame from
45.13 to 18.97 ms. Repeat exits rose from 8.84 to 9.73 ms with 48
placements ready instead of 13. The worst new first exit still took
68.45 ms. Memory readings varied. There is no claim of an overall RAM
saving. See [measurements and all series](performance/2026-12-16-loading.md).

**Verification.** Passed 383 room, town, expedition, routine and
streaming checks. The rendered controller and visibility routes passed
with 13 m zoom. Four players, fifth-player rejection, a reconnect and
solo save isolation passed on loopback. A clean archive imported without
errors in a fresh temporary profile. The 2.5D prototype, 2D campaign
and smoke checks passed too. See the [final test log](performance/2026-12-16-final-checks.md).

**Next.** Phase 7 gives each friend a name, look and outfit that other
players can recognise. Keep character appearance separate from session
wallets. Before committing to a large expansion, try one short road
out of town with players on both sides of the streaming boundary.
Test on a second, lower-spec machine when one is available.

## 16 December 2026 — Phase 7 · Character creation

**Starting looks.** Added Wayfarer, Tidekeeper, Ember, Briar, Skylark and
Nightfall to [Character on the main menu](../room_3d/README.md#phase-7--choose-a-character).
Each can be saved immediately or edited. The wardrobe combines eight
outfits including a hoodie and plate armour, eight hairstyles or hoods,
ten hair colours, eight skin tones and ten fabric dyes. Armour is cosmetic.
Players can name their character with a keyboard or the controller letter pad.

**Models and saves.** A single rotating preview uses the gameplay rig for
idle, walk and run. The six portraits render once when the picker opens.
Changing a look keeps the existing body, collision capsule and seat logic.
The first review caught a blink on each outfit change. Delayed the first
blink so players can compare faces. Saving replaces one local profile in
`user://starfall_character.cfg` after writing a complete temporary file.
Cancelled drafts leave the old profile alone.

**Co-op.** Protocol 2 validates names and catalogue indices on the host.
It sends appearances on joining and provides the current roster to a late
arrival. Clothing does not increase the size of the 30 Hz motion frames.
Player numbers and colours distinguish friends with matching outfits.
The same build is required on all devices. Names are display labels only.

**Verification.** Used isolated profiles on Windows with Godot 4.7.2.

| Check | Result |
| --- | --- |
| `character_check.tscn` | 62 passes, including 32 movement and seating checks across eight outfit and hairstyle pairs. Verified mouse, keyboard and simulated controller input, a direct preset save, customisation, cancellation, overwrite, invalid data and name validation. |
| Rendered review | 42 passes including 12 screenshots. Reviewed clothing, names, the six portraits and the animated preview. A separate staged party preview showed name tags and minimap markers. |
| `node room_3d/party_check.mjs` | Four real local ENet peers exchanged distinct looks. Rejected an invalid outfit and a fifth player. Late join, replacement in a released slot, chair ownership, door crossings, host shutdown and solo save isolation passed. |
| Room, town, expedition, routines and scenery | 84 + 201 + 40 + 27 + 31 = 383 passes. The rendered visibility check and controller, door and market routes passed. Zoom held at 13 m. |
| `node tools/astra/check.mjs all` | Room, town, 2.5D prototype, campaign and smoke passed. |

**Next.** Try the picker on a physical controller and a second computer.
Phase 8 covers inventory and trading. Keep any future item ownership
separate from editable appearance data and display names.

## 16 December 2026 — Phase 8 · Inventory, equipment and trading

**First route.** Gather an apple just east of the shop door and sell it
to Mara. Use Y or I to open the bag or a nearby counter. The
[controls, locations and prices](../room_3d/README.md#phase-8--backpack-and-trading)
include six collection points, three free goods, two shop goods and two
wearable accessories. Toma’s honey roll has a protected delivery slot.
All eight outfits remain free. Each player has a separate 20-second
cooldown per gatherable type. Six small colliders stay loaded while
basket meshes use the existing scenery stream.

**Ownership.** Solo checkpoint version 2 migrates version 1 without
changing the permit, balances, deliveries or location. Inventory and
equipment share the wallet checkpoint so a backup restores them
together. Character appearance stays in its own profile. Co-op keeps
these goods and Coin in memory for the current visit only.

**Trading.** Party protocol 3 adds host-checked purchases, gathering,
sales and equipment changes. Other players receive the worn item and
their own inventory. Trade partners see the two offers. Either person
can offer a stack, Coin or both. Changing terms resets both approvals.
The host checks both resulting inventories and wallets before changing
either. Invitations expire after 30 seconds. A trade ends on separation,
disconnect, cancellation or two idle minutes. Motion packets are unchanged.

**Verification.** Ran on Windows with Godot 4.7.2 in disposable profiles.

| Check | Result |
| --- | --- |
| Bag and restart | 165 checks and a separate new-process restore passed. Covered both counters, zero-Coin earnings, physical basket access, equipment on eight outfits, a controller exchange, limits, recovery, migration and future-save protection. |
| Rendered review | 178 checks including 13 captures. Reviewed the six baskets, icons, shop, wearable courier bag and trade screen. Fixed a focus issue when a fresh invitation immediately followed a closed panel. |
| Network | Four local ENet processes passed a revised apple and Coin exchange, rejected stale approval, private balances, protective checks on worn items, late joins, rejection of a fifth player and slot reuse after leaving a pending gift. |
| Existing game | 62 character checks and 383 room, town, expedition, routine and streaming checks passed. The new harbour basket initially blocked the route to the view bench. Moved it beside the path and retested with the original collision check. |
| Controller and regression | The controller, door and market routes held 13 m zoom. Visibility passed. The 2.5D prototype, campaign and smoke checks passed. |

**Limits and next work.** Controller input was simulated. Repeat the
test on two devices with a physical controller. Each visit still starts
with 5 Coin, so friends could rejoin to obtain extra starting funds.
Before carrying value into persistent worlds, tie inventory and first-time
grants to durable identities. Phase 9 focuses on residents and friendships.

## 16 December 2026 — Town 1 · Living world and saved co-op

**Decision.** Keep the current map. Give the town a shared day and a
weather forecast first. Leave the character stories in the design
notebooks. One player owns the save and hosts up to three friends on a
trusted private network. No rental, public listener setup, in-game relay,
host migration or always-on service. The host menu can display an existing
Tailscale adapter's IPv4 address. No network software was installed.

**One sky.** New worlds start at 17:00. Each hour lasts one real minute.
The first evening moves from sunset through a shower to a cloudy night.
Afterwards the forecast depends on the saved seed and the current two-hour
period. Transitions take 39 real seconds. The host sends day, seconds and
seed at admission and every two seconds. Clients gradually correct small
differences. Each device draws its own sky, shadows, wet streets, lanterns,
reflections, window glass and rain. The mantel clock follows the HUD.
Reduced Motion stops moving weather. Graphics distance remains local.

**One checkpoint per host.** Protocol 4 uses a local guest key and a
fresh signed challenge. Returning guests can change their name, outfit
and join order. Their inventory, equipment, Coin, quest details, gather
timers and safe position remain theirs. The current permit belongs to
the whole town. Save everyone together after changes, on disconnect,
every 15 seconds and at shutdown. Restore the previous backup on damage.
Refuse unsupported saves. Discard unfinished offers, release seats and
start the resident routes again. Solo keeps its own clock and checkpoint.

**Verification.** Godot 4.7.2 on Windows with disposable profiles.

| Check | Result |
| --- | --- |
| Clock and save files | 14 clock checks and 23 co-op persistence checks passed, including a shower in progress, midnight, drift, corruption recovery and newer saves. |
| Four players | Real ENet processes on loopback. Shared weather while split between the shop and street, corrected an intentionally wrong clock, admitted late arrivals and rejected a fifth. Confirmed a trade, interrupted a gift and reused a seat. All passed. |
| Restart | Closed all processes. Reopened the same world mid-shower. The controller Rejoin button brought players back in a different order. A renamed guest kept the pin, wallet and delivery progress. Rejected a duplicate key. Checked the last checkpoint on disk after a direct host quit. |
| Visual review | Seven rendered views at 1280 × 720. Reviewed the market, bridge, river and indoor glass. Tuned cloud shapes, rain visibility and midday highlights. Checked Low, Medium, High and Reduced Motion. |
| Local performance sample | RTX 4080 SUPER, fixed market view, two 140-frame runs per condition before the last cloud and ripple adjustments. Clear median frame 2.76–2.94 ms with updates and 2.60–2.82 ms frozen. Rain 2.58–2.66 ms with updates and 2.54–2.55 ms frozen. Median CPU cost per weather refresh was 0.03–0.14 ms. These are short samples on one PC. |
| Regression | 165 bag checks and 2 checks after relaunch, 62 character checks, 40 expedition and 27 routine checks passed. The simulated door route held 13 m zoom. The room, town, 2.5D prototype, campaign and smoke checks passed. |

**Boundaries.** The player key proves control of an existing profile.
Anyone with network access can still create a new profile and receive
starting Coin. Treat this as a friends-only game. Never share private
keys. The next network test needs two separate PCs and real latency.
No external connection or physical controller was tested in this pass.
