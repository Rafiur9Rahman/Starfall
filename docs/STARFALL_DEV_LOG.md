# Starfall development log

[Play and test the 3D game](../room_3d/README.md) · [Roadmap](STARFALL_ROADMAP.md) · [Handoff](../HANDOFF.md)

Append a dated entry for each round of work. Record what changed, why,
what was tested and what remains open. Include a commit only after it exists.
The first entries reconstruct the project history from the working notes,
measured runs and Git checkpoints.

## From Oracle Inc. to Starfall

The [2D campaign](https://github.com/Rafiur9Rahman/Starfall/blob/4cf2cc29463e2574bcc00a795a0129b2297d2197/CHANGE_LOG.txt) established the shop, market and
grid-based movement. The [retired 2.5D shop](https://github.com/Rafiur9Rahman/Starfall/tree/4cf2cc29463e2574bcc00a795a0129b2297d2197/prototype_3d) put the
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

## 16 December 2026 — Phase 9 · Standalone desktop playtest and 3D cleanup

**Starfall 0.9.0** uses protocol 4. Run and F5 now open the 3D game menu.
Removed the 2D campaign and the 2.5D shop, their launch paths, game assets,
tests and tools. Kept the input actions, settings, event bus, two themes
and audio bus layout used by Starfall. The project name changed, so the
explicit user directory keeps existing solo saves, hosted worlds and
guest identities in their original Windows location. Original art,
design notes and archives remain available. The [previous GitHub checkpoint](https://github.com/Rafiur9Rahman/Starfall/tree/4cf2cc29463e2574bcc00a795a0129b2297d2197)
contains both retired games.

**Builds.** The [desktop builder](../tools/starfall/build_desktop.py)
verifies the Godot 4.7.2 template archive and stages just the runtime.
It creates Windows x64 and universal macOS ZIPs in `build/`, with launch
and hosting instructions, engine notices and a separate SHA-256 manifest.
Enabled ETC2/ASTC import for Apple Silicon. The Windows build is unsigned.
The Mac app is ad-hoc signed and has no Apple notarization. See the
[rebuild commands](../HANDOFF.md#commands).

**Verification on Windows** used disposable profiles.

| Check | Result |
| --- | --- |
| Project after cleanup | Godot import and all 551 Starfall checks passed. Four-player loopback checks passed, including restart, rejoin, shared weather and rejection of duplicate identities. |
| Extracted Windows ZIP | Menu, solo save and relaunch passed. The clock advanced with the same world seed. A 150-frame solo run with the OpenGL renderer also saved and exited cleanly. |
| Both archives | ZIP integrity, game data, launch guides, checksums and checks for private files passed. The Mac app includes executable Intel and Apple Silicon slices. |
| Release data over loopback | The Godot console ran the Windows pack as a local host. Three Windows clients joined, one using the Mac data pack beside a copy of the Windows executable. The host saved four players. The release executable did not accept the external test script or pack override, so this check used separate folders. |

**Still to test.** Launch the app on a Mac and try a visit from a second
computer. Tailscale setup is deferred. No public ports were opened.

## 17 December 2026 — The Sleeping Stag, separate lodge preview

Open `room_3d/lodge_preview.tscn` and press F6. F5 still opens the original
room and town. The preview uses one temporary stay, with no save or network
changes. The root's Starting Look property previews any existing preset.

Pick up the Oak key beside the book with E or controller A. Open room 01,
follow the hall to the right turn past room 02 and walk downstairs. The
three other doors are locked fronts. Sit at breakfast or approach reception.
Keep the key to go back upstairs, or return it to check out. The street
exit marks the end of this preview.

The set reuses Starfall's traveller, camera, lighting materials, furniture,
window and floor shaders, resident model and dialogue controls. The existing
traveller locks vertical movement. A continuous height along the guarded
stair run lets the guest turn back mid-flight without changing movement
elsewhere. The camera cuts away obstructing upper steps and the landing.
Before integration, co-op would need floor-aware saves and room access
controlled by the host. The world clock, rent and bed use are outside this test.

Godot 4.7.2 passed the headless and rendered lodge route, including gamepad
interaction, three locked doors, sitting, both checkout replies, re-entry
and the final lock. Run with `--headless --fixed-fps 60 --scene res://room_3d/lodge_check.tscn`.
The existing room suite passed 84 checks. The separate controller route
measured 2.65 m/s walking, 7.35 m/s sprinting and a 13 m minimum lens at
13 m zoom, with no review flag. No cross-computer test in this pass.

## 17 December 2026 — The Sleeping Stag in the main game

Use `Play FULL 3D Room.cmd`, F5 or `room_3d/room.tscn` for continued work.
The game uses the same character menu and profile in solo and co-op.
The old preview remains available for design reference. Phase 9 binaries
and ZIPs have not been rebuilt.

The four bedrooms have independent doors. A guest's collision mask can
ignore only their own latch, so other players cannot follow them inside
when the hinge swings. The host validates the target again when a player
answers a dialogue or moves goods. Room access, the desk candle and chest
belong to the visitor identity. Returning friends can change slots or
receive a different room without losing anything. Protocol 5 adds height,
door, rest and public key rack information. Everyone needs the same build.

Solo save v3 and co-op v2 bring older visitors upstairs once. Their wallet,
items, permit progress and saved world time carry over. The previous indoor
layout has gone and leaving the new key upstairs could lock out an outdoor
visitor. The next visit uses floor-aware checkpoints. A resting or seated
guest resumes on clear ground. The clock continues during a ten-second
rest. Lodging is free and the existing Coin economy is unchanged.

Verified on Windows with Godot 4.7.2 in isolated profiles

- The actual CMD launcher opened a responsive game window. Copies of the
  older solo and host files both migrated into Oak.
- `godot_checks` with scope all passed room 84, town 201, clock 14,
  saves 24, character 62 and bag 167, plus the main-scene lodge route.
  The rendered route also completed with zero failures. It covered all
  four exits, locked rooms, seats, bed, book, candle, chest transfers,
  stairs, a mid-flight save, breakfast, reception and another stay.
- The controller tool reported a stale layout. The project CLI routes
  passed with walk/run speeds of 2.65 and 7.35 m/s and a 13 m minimum
  lens distance at 13 m zoom. The door opened, crossed and closed.
- `node room_3d/party_check.mjs` passed with one host and three guests
  on loopback. A guest rested, collected a key, stored an apple, returned
  the key, booked again and recovered key and chest after a host restart
  with a changed name and slot. Separate computers still need a visit.

## 17 December 2026 · Phase 10C.3 · The guild and Northern Road

The innkeeper can point each player to the guild beside Ink & Quill.
The sealed door notice offers a walk around the block to the closed
bridge. The hall, jobs and countryside remain future work. The compass
tracks the walk locally so one guest can explore while another keeps
following Mara's errand. No new save fields or shared quest state.

The guild uses an existing lot. One cottage shifted west to make room
for the road. The arch and barricade keep their collision when distant
scenery streams out. Rebuilt the road mask and checked the survey and
streaming with the scenery bench.

- Full checks passed in temporary profiles. Room 84, lodge passed, town
  229, clock 14, saves 24, character 62 and bag 167.
- Rendered `town_check.tscn -- --north --capture` passed. Controller
  input followed the markers to both notices and stopped at the barrier.
  Reviewed the innkeeper, guild, arch and bridge at dusk.
- The playtest tool was busy. `node tools/astra/play.mjs market` passed
  with a 13 m minimum lens distance at 13 m zoom and 1.16 m to the
  nearest walker. No review flags.
- `node room_3d/party_check.mjs` passed on loopback with a host and
  three guests. Checked guest directions, key retention, independent
  guidance, public notices, trades and restart recovery. A second
  computer and a native Mac launch still need testing.

## 17 December 2026 · Phases 12A–C · The first guild order

Opened the hall from the main game ahead of origins. Its own indoor
floor keeps collisions separate from the lodge while players visit both.
Nell offers optional 1 Coin registration. The card in the bag shows the
character and their order. The map pins one of three destinations.

The host checks proximity, card, inventory and order state. Each signer
gets 5 Coin once for the group's five apples. The town advances the
order number after delivery. A returning signer with an earlier unpaid
number receives their share without reserving a party slot. The bakery
window changes independently of Mara's permit. See `guild_order.gd`
for the values. Further requests and rank progression remain open.

Party protocol 6 carries the hall flag. Story version 4 and party save
version 3 upgrade older records. A migration test caught a JSON number
comparison that skipped old party files. Both pre-lodge and pre-guild
fixtures pass with the corrected version check.

- Full checks passed in disposable profiles. Room 84, lodge passed,
  town 269, clock 14, saves 28, character 62 and bag 167.
- Rendered the main scene through `town_check.tscn -- --guild --capture`.
  Checked reception, four seats, table, notes, board, map and card.
  The controller reached the basket at (2.62, -3.74). The test clears
  gather timers between pickups. The game keeps its 20-second wait.
  Solo balance went from 5 to 4 to 9. Reviewed the bakery display.
- Market controller route passed with 13 m zoom, 13 m minimum lens
  distance and 1.16 m nearest walker. No review flags.
- Four local ENet processes passed restart and rejoin, seat contention,
  registration, staged contributions of four apples and one apple,
  two payouts and two nonparticipants. A separate save test covers an
  absent signer and replay rejection. Separate PCs remain untested.

## 17 December 2026 · Trees across town

Rebuilt the street planters, maple and linden groves, orchard crowns,
willows and pines with opaque faceted foliage. Roots, low plants and
flowers fill the gaps around the trunks and along the Northern Road.
`tree_foliage.gd` builds indexed pieces for the existing colour batching
and scenery instancing. No new collision bodies or changes to tree poses.
Reduced the grove canopy height after a Willowbank shot hid the player.

For repeatable views run `scenery_bench.tscn` with `-- --trees --shot`.
The standard ten stops at Medium, 1280 × 720, averaged 2.55 ms before
and 2.59 ms after across their median frame times on this PC. Mean
primitives rose from 433,063 to 517,312. Mean draw calls rose from
1,120 to 1,122. Recheck performance on less powerful devices.

Town 269 passed. Scenery checks passed at all three distances, including
the collision and minimap checks. The rendered tree visibility test
showed the full player after turning. The market controller route passed
at 13 m zoom and 13 m minimum lens distance, nearest walker 1.16 m.

## 17 December 2026 — Wind and meadows

Original grass, flowers and drifting leaves share the weather with the
tree crowns. The visual reference was [Luiza Tanaka’s Kilima Village
foliage](https://luizatanaka.artstation.com/projects/VJ4Agb). Each client
draws the field around its own player. Whole tiles move outside the fade
distance to avoid sliding blades and a town-wide field of geometry.
Roots stay put, and orchard fruit bends with its tree. Reduced Motion
stops the wind clock and hides loose leaves. Existing save data, terrain
height, planted tree positions and collision are unchanged.

Tested the full Starfall check suite and the market input route. The
scenery checks cover wind, Reduced Motion, planting exclusions and all
three view distances. The player was fully visible after turning away
from the obstructing trunk. Reviewed two five-second captures and fixed
black leaf fragments by reading the per-instance colour directly.

On this PC the mean of ten view medians at 1280 × 720 Medium changed
from 2.59 to 2.62 ms. Mean primitives rose from 517,312 to 607,234 and
draw calls from 1,122 to 1,132. Check lower-end graphics hardware before
raising planting density. The animation is local and has no network state.

## 17 December 2026 · Wilderness and first outdoor sound

Added rolling terrain, outcrops, pines and scrub beyond the level rails.
The new ground follows the existing water openings. A height texture
lets the meadow tiles grow up the slopes. The bridge remains closed and
the new scenery does not expand the walkable map. The old ridge generator
keeps its random sequence so that tree colliders stay in place.

Butterflies and fireflies use instanced wings and glowing sprites near
surveyed trees. Rain and daylight govern activity. Four original mono
bird phrases are synthesized once per scene and played through a local
3D source on the new Ambience bus. Volume and mute live with device
settings. Birds are quiet indoors, at night and during heavy rain.

The full check suite, market input, scenery and four-player restart tests
passed. The controller test muted ambience and verified the preference
after returning to the main menu. Recorded about 12 seconds of orchard
audio from Master, with a sample peak of 1,844 out of 32,767. A separate
check entered the lodge during an active call and verified it stopped.
Tested with Godot's dummy audio driver. Speaker and headphone balance
still need listening on the intended hardware.

Ten view medians averaged 2.65 ms at 1280 × 720 Medium on this PC,
up from 2.62 ms. The benchmark reported 797 ms to build the scene,
up from 679 ms before this pass. Revisit startup cost before adding
another large region. Future audio candidates include wind in the grass,
river and rain beds, then footsteps selected by surface and indoor cues.

## 17 December 2026 · Audio phases 2 and 3

Added original stereo loops for wind, leaf rustle, running water and
rain. Each device fades the layers with local tree cover, bank distance,
weather and shelter. The river remains audible across the full bridge.
Only quieter rain carries indoors. The town uses four ambient players
and one boot player per audible traveller. No new network messages.

Boot contact comes from the animated stride. The road mask, terrace
boards and interior rugs determine which of four sets of five variants
plays. The existing Ambience and new Effects controls save independently.
Run `tools/audio/bake.gd` to regenerate the eight native resources.

The full check suite, four-player loopback and restart test, market
controller route, audio bus and project checks passed. Accelerated
headless runs skip the new playback because the dummy driver held
unmixed clips at shutdown. The separate real-time `audio_check.tscn`
enables mixing, tests near and distant guests, and exercises all four
surfaces. Master recordings peaked at 6,167 for the steps and 5,139
for weather on a signed 16-bit scale. Reviewed both recordings. These
are sample peaks on the test driver. Speaker balance remains unverified.

## 17 December 2026 · Audio phase 4

Added an original stereo fireplace loop and eleven synthesized interaction
sounds. The hearth follows distance and stair height on Ambience. Effects
covers furniture, hinges, latches, chests, the bell, books, keys, watering,
candles and personal coin changes. The client reads the existing door and
seat poses. A few one-off actions use the existing reliable cue channel.
The reception bell is audible to nearby friends in the common room.
No save format or network packet layout changed.

The full game checks, four-player loopback and restart, market controller
route, project scan, bus check and both real-time audio routes passed.
Reviewed the interaction recording from Master. Its sample peak was
4,656 out of 32,767. The test covered silent loading, one lid opening
while browsing, sitting and rising, a rejected purchase, a sale, bedroom
and entrance doors, the guild threshold and hearth attenuation. The
four-player test checks gameplay with silent drivers. Listen on separate
devices to confirm the perceived loudness of shared sounds.

## 17 December 2026 · Audio phase 5 and rain gear

Added nine original sounds baked by `tools/audio/town_life.gd`. Two stereo
crowds use overlapping wordless voices. Market activity fades with rain
and dusk. Lunch and supper are audible outside The Starling and downstairs
in the Sleeping Stag. The church is off-map. Local listeners count one,
three, two and one strikes at 06:00, noon, 18:00 and 21:00. Joining or
correcting the clock avoids replaying past chimes. Artisan Row has daytime
hammering. Zella's mallet animation drives her drum on Festival Green.
Mara, Toma, the innkeeper and Nell have individual wordless greetings.

The shared rain threshold opens umbrellas for standing outdoor players,
the six market walkers and both vendors. The six district workers keep
their existing equipment. The mesh follows the free hand after posing.
No new collision, weather messages, save fields or gameplay items.

Passed full game checks, the market controller route, the four-player
loopback and restart, project and bus scans and all three audio routes.
Host and guest checked separate umbrella states while sharing rain.
Reviewed the rendered market, conversation and clear weather. Reviewed
the new Master recording from `audio_check.tscn -- --town-life`. Peak
was 5,606 of 32,767. The co-op test uses silent drivers. Separate devices
and physical speaker balance remain untested.

## 17 December 2026 · Phase 5 recording replacement

Replaced all nine Phase 5 synthesized clips with recordings marked CC0
on the individual Freesound pages. See `room_3d/audio/SOURCES.md` for
credits, links and rebuild instructions. The offline preparation checks
source hashes. The Godot bake now imports the prepared WAVs. Market and
tavern loops run for 41 and 39 seconds. Mara, Toma, the innkeeper and
Nell use short English performances at their recorded pitch. A 12-second
cooldown per NPC prevents repeats on quick reopen. Weather and clock
logic, rain gear and the sounds from phases 1–4 are unchanged.

Reviewed both loop joins and the in-game recording. Master peaked at
5,594 out of 32,767. The town audio route, full game checks, controller
market route, bus and project scans, and silent four-player loopback
and restart passed. Hardware listening on separate devices is untested.

## 17 December 2026 · Recorded ambience, movement and objects

Replaced the remaining synthesized game sounds using 22 more recordings
listed as CC0 by the source pages. See `room_3d/audio/SOURCES.md` for all
31 credits and rebuild instructions. The two older Godot bake scripts
now import the output of `tools/audio/prepare_world.py`. Source hashes
guard against moving the cut points onto a different recording.

The 48 cuts supply five environmental loops, 24 boot contacts across
four surfaces, eight blackbird and robin phrases, and 11 object sounds.
Natural calls play at the recorded pitch from existing tree positions.
The river mixes current and brook recordings. After listening in the
orchard, reduced the river range from 23 to 16 metres to leave room
for the birds. A combined orchard recording is available with
`scenery_bench.tscn -- --song --orchard-mix`.

All five loop joins measured below their 99th percentile sample change.
Reviewed the game recordings. Final Master peaks were 2,341 for the
orchard mix, 6,177 for boots, 4,759 for weather and 4,796 for objects
on a signed 16-bit scale. An intermittent shutdown warning in the
isolated bird test cleared after allowing the audio thread to release
the final stopped clip. Both isolated and combined reruns exited cleanly.
Passed full game checks, controller market route, all audio routes, bus
and project scans and four-player loopback and restart. The network test
uses silent drivers. Physical playback across devices remains untested.

## 17 December 2026 · Audio phase 6

Added eight CC0 tracks by RandomMind from OpenGameArt, about 21 minutes
46 seconds in all. The original compressed MP3s are wrapped in native
resources. See room_3d/audio/SOURCES.md for links and tools/audio/music.gd
for the importer and hashes. The new resources add about 42.4 MiB on disk.

The local player’s position, shared hour and weather choose the music.
The Sleeping Stag and The Starling’s entrance use the tavern selection.
Music softens upstairs and during conversations. The guild uses town
music. Background loading and two alternating players keep inactive
tracks out of memory. The 1.25-second wait at boundaries avoids a song
change when passing the door. Separate rain thresholds keep the score
steady as the weather changes. A second piece follows on longer visits.

The first recording exposed masking by rain and chatter. Reduced those
layers during music and balanced each track individually. Reviewed the
revised 98-second game capture. Master peaked at 6,898 of 32,767.
The music route passed all eight tracks, seven crossfades, stream
release, track rotation, speech and stair attenuation and independent
mute. The full suite, market input route, four-player loopback and
restart with saved Music settings, project scan and bus scan passed.
The multiplayer test uses silent drivers. Separate speakers remain untested.

## 2026-12-17 · Three public shops in the main town

Honey Loaf, Ink & Quill and Tide & Tea use 18 by 15 metre interiors
with independent furniture and eight shared seats each. The market
entrances use the sides of the doorstep so the original street dialogue
remains reachable. Nia and Orin are working names for the indoor staff.
The oven uses one apple for a biscuit. The press uses one lavender and
one shell for a journal. The host checks ingredients and stack space
again when a player confirms.

Juno finishes her terrace round when watched and serves indoors during
rain and meal shifts. The house pot is free. Each visitor keeps their
own last order. The bay window combines an animated sky and sea with
small boat and lighthouse models. It is scenery. Party protocol 9 adds
room identity. Solo version 7 and hosted version 6 migrate older records.

Checked on Windows with disposable profiles. The full checks passed
(room 84, lodge, town 292, clock 14, saves 35, character 62, bag 167).
The market controller route reported 13 m minimum lens and 1.16 m to
the nearest walker. The shops, tea, Starling, routines and town-life
audio routes passed. Inspected 1280 by 720 daylight, evening and rain
captures. The four-player loopback passed separate shops, crafting,
personal tea orders, saving, restart and rejoin. No separate-PC test.

## 2026-12-17 · Artisan Row

Four enterable workshops use the existing public-room transition and
shared station coordinates. The shop list is append-only because player
poses carry a numeric shop index. Party protocol 10 keeps older clients
from interpreting the new shops. Solo version 8 and hosted version 7
default the player's bakery sign to blank when upgrading older saves.

Iris, Dain, Sela and Oriel stay at the counters while outdoor routes run.
Their lines respond to the finished goods in the player's bag. The two
craft chains share tradable intermediate goods. The host checks stock,
materials, stack limits and the brass fee at confirmation. The tailor's
bag reuses the existing wearable so equipment and trades remain compatible.

Disposable Windows profiles passed the full suite (room 84, lodge,
town 292, clock 14, saves 37, character 62, bag 198), the artisan, shops,
tea and routines routes, plus the controller route to Central Square
(13 m minimum lens, nearest walker 1.16 m). Reviewed workshop, exterior,
dialogue and bag captures. Four-player loopback covered guest crafting,
a private sign, a studio save, restart and rejoin. No separate-PC test.

## 2026-12-17 · Project cleanup and Windows launcher

The local checkout and GitHub repository are both named Starfall.
The remote points to https://github.com/Rafiur9Rahman/Starfall.git.
The Godot profile keeps its original name for saved worlds and guest keys. Retired prototypes and documentation can
be read in the earlier Git history. Local source artwork stays untracked.

The Windows development launcher runs Godot against the project beside
the executable. Rebuild it from tools/starfall/build_launcher.ps1. The
standalone release builder now stages shader includes and 45 audio
resources and includes the sound credits with the engine notices. A
fresh staged project imported and started headlessly in Godot 4.7.2.
Releasing fresh desktop packages remains a separate step.
