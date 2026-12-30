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
[controls, locations and prices](../room_3d/README.md#item-box-and-trading)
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

## 2026-12-17 · Town 1 polish 0.10A/B and engine study

The playable source stays on Godot 4.7.2. A separate test scene lets us
evaluate a Unity move without changing the main project or player files.

- Dialogue uses one speaker area and a vertical reply list. Only the
  focused reply shows the controller prompt. The exploration HUD steps
  aside. Overlapping town labels give priority to the interaction target.
- The bag lists carried items. The Guide lists all goods. LB from My bag
  still reaches the guild card after joining. Storage uses two grids.
  The player can move one or a stack while keeping the chest open.
  The host checks open storage, proximity, the item ID, worn equipment
  and the 99-item limit. Use matching protocol 11 builds. The world and
  solo save formats stay the same. Existing desktop ZIPs are older.
- Each room door swings away from the writing chair. The latch holds
  until the swing ends. A doorway takes priority over the desk seat.
  The key reminder waits until the player actually descends the stairs.
  Camera distance and player-controlled orbit stay unchanged. A door or
  lantern can still block the view from certain angles.

### Verification

Used disposable profiles. All seven standard suites passed, as did the
separate dialogue layout tests at 80%, 100% and 150% scale, the mixer
test, and the four-player local test including chest privacy, reconnect
and host restart. The rendered lodge route passed with all four door
sweeps checked against the chair footprint. A simulated controller route
reported 2.65 and 7.35 m/s, with a steady 13 m camera. A physical gamepad
and a Mac build still need hands-on review.

### Renderer and transfer study

Two runs per renderer at 1280×720 on the RTX 4080 SUPER with VSync off,
85 settling frames and 125 intervals between frame draws per view.
The second run reversed renderer order. These short static measurements
exclude normal travel and streaming loads. They measure Godot only.

| View | Compatibility median, ms | Forward+ median, ms |
| --- | --- | --- |
| Lodge | 2.10 / 2.10 | 1.32 / 1.17 |
| Market | 2.90 / 2.91 | 2.15 / 1.84 |

The default renderer stayed in place. Forward+ changed the balance of
light and shadow and needs its own lighting pass. Two static glTF slices
round-tripped through Godot with 319 town meshes and 123 lodge meshes.
The first export lost building colours. Baking vertex tints into material
groups reproduced them. Procedural floors, lettering, animated vegetation,
and lights need separate work. Scripts, controls, saves and networking
would need a native implementation. The next engine decision should use
the same camera route and an interactive scene in Unity after activation.

### Unity installation checkpoint

Unity Hub 4.0.3 and Unity CLI 1.3.0 installed successfully. Windows
closed the editor elevation request without approval (0x800704c7).
The Unity editor list remained empty. The verified Unity 6000.7.0f1
installer is in Downloads. Its SHA-256 matched the WinGet manifest
and Windows validated the Unity Technologies SF signature.

The user must approve installation and sign in. Afterward, check
`unity editors -i` and register the editor with the Hub if needed.
Use the separate Starfall-Unity-Trial kit's PrepareLocalTrial.ps1
to create a local-only Universal 3D project with the two views. The
helper passed a syntax check and copied its assets into a temporary
test folder. Unity compilation and visuals remain unverified.

### Unity 6.7 trial opened on 17 December 2026

After Windows approval, Unity 6000.7.0f1 installed and registered in Hub.
The editor reported active licensing and accepted terms. The separate
D:\Programs\Starfall-Unity-Trial project uses Universal 3D with URP 17.7.0,
glTFast 6.16.1 and no cloud link. The main Godot project stays playable.

The initial Unity import compiled and the editor entered Play Mode. Both
static models loaded. The trial switched from Lantern Market to The
Sleeping Stag and back, rendering a 1280 × 720 PNG of each at the supplied
camera pose. StarfallCaptures holds both images. Open Compare.html at
the trial root for the matched Godot and Unity views. In the Editor press
Play on SampleScene, click the Game tab and use 1 / 2 to switch. R resets
the shot. Left drag orbits, right drag pans and the mouse wheel zooms.

The geometry and primary colours line up well. The road, shop lettering,
interior floor, windows and atmospheric lighting are incomplete in Unity.
The export has no gameplay or networking. Unity logged a SearchDatabase
indexing exception on first launch and the package manager reported
missing fingerprint files for built-in modules. Neither prevented the
scene renders. No physical controller or performance comparison yet.


### 17 December 2026 · Unity lodge walk

Built a separate offline Windows movement demo in
D:\Programs\Starfall-Unity-Playable using Unity 6.7.0f1 and URP.
Open Windows\Starfall Lodge.exe. The Unity trial with the original
camera comparison is still separate. The Godot project remains the
full game. Neither the original game nor its saves are required to play.

The demo includes the Oak Room, a landing, stairway, reception, two
automatic doors, Lantern Market and Fountain Square. It uses static
Starfall scenery, an animated Unity traveller, new paving and boards,
16 sound recordings, mouse and gamepad orbit, walking and running.
The view faces down the street on exit if the original angle would
place the camera inside the lodge. The zoom distance stays manual.
The demo does not include conversations, inventory or multiplayer.

The Windows build passed a simulated round trip with 123 collision
footprints. The traveller slid around the fountain at 2.51 m from its
centre. Render checks caught mirrored sign text and a blocked exit
view. The final build uses depth-tested lettering and an unobstructed
street view on exit. A physical gamepad still needs hands-on review.
See the Unity project's README.md and SourceNotes/Route.log.

## 18 December 2026 — A Living Capital, first evening · 0.11.0

### Project and scope

Godot 4.7.2 in D:\Programs\Starfall is the active game again. The player
approved the [four releases](STARFALL_RELEASE_PLAN.md) and asked to start
Phase 1. The older labels 6–20 identify features in the design notebooks.
The engine comparison projects remain separate.

Before writing the plan or editing gameplay, archived 419 files in
`D:\Programs\Starfall Backups\Starfall-before-living-capital-20261218-1108.zip`.
Checked every decompressed file against its original SHA-256. Included the
Git history at fbca9eb, local changes, untracked work, launcher and source art.
Only the generated Godot cache was excluded. Player profiles live separately.
Kept both project archives local. Share only the playtest ZIPs from `build/`.

### What to play

The guest register shows your current 3D character and room. Browse with
arrows, controller or mouse. You can defer the choice. F2 or Start opens
the menu with Journal, where you can sign up, pause or switch between jobs.
A confirmed background gives supplies once per solo life or hosted identity.
Keeping both starts in the existing rooms lets friends meet at the lodge
and preserves their keys, furniture, belongings and private chests.

- Adventurer receives a pocket journal and honey biscuit. Follow the teal
  banners and check the beacon at the broken bridge. Return to Nell at
  the guild. Membership is optional. The bridge stays closed until Phase 2.
- Citizen receives an apple and lavender. Bake at the Honey Loaf and put
  a biscuit on the table near the lodge fireplace. If your apple is gone,
  follow the marker to the produce basket. The key can stay with you.
- Both jobs are open to either background and each pays 4 Coin just once.
  The beacon and tray belong to the town. Credit, pay and conversation
  belong to the player. Nia, the innkeeper and Nell remember completed work.
  Existing errands and the guild order resume when tracking ends.

The solo story is now v9, the co-op file v8 and the network protocol 12.
The host checks each player's actions and keeps the shared changes. The
existing character file and save location are unchanged. Older builds
cannot join this one. Use the same 0.11.0 release for the full party.

### Playtest findings and fixes

- A direct minimap line walked into the market apple basket. Added turns
  on the paving, including the approach to the guild. The four-leg test now
  follows the displayed markers with simulated controller movement.
- The first oven close-up cropped the player. The diagonal angle keeps
  the oven, player and recipe visible. Indoor visits restore the outdoor
  zoom and pitch. Completing supper no longer implies mandatory checkout.
- Hover could change a background on the way to its confirmation button.
  A deliberate click or directional input now selects the card.
- A streaming test caught the new bridge light being rebuilt along with
  its housing. The light now stays with the permanent town lamps and fades
  before the Low view limit. The housing and wick can unload independently.
  Tested the lit crossing after a long visit indoors and a relaunch.
- The original party test assumed the host still owned a delivered apple.
  Corrected that fixture and reran the actual host and three guest processes.
- Added evening, controller routes and scenery to the regular check runner.
  The command-line and local tool lists also agree on the lodge scope.

### Verification on this PC

Before the changes, all seven original suites passed. After the changes,
`node tools/astra/check.mjs all` passed all ten suites. The runner reported
room 84, lodge passed, town 292, clock 14, saves 38, character 62, bag 201,
evening 87, routes 44 and scenery 41. The project structure check covered
248 files with no warnings or errors. The separate dialogue check and
real-time interaction sound test passed. All tests used disposable profiles.

`node room_3d/party_check.mjs` passed on a local host plus three clients,
including a late join, capacity rejection, disconnect during trade, rejoin,
host restart, reassigned slots, renamed guest, duplicate identity, separate
jobs and payouts, state on disk, weather and inventory retention. The
controller probe recorded 2.65 m/s walking, 7.35 m/s running and 13 m zoom
through the lodge exit and market. The closest walker on the square route
was 1.16 m away. These were simulated inputs on one PC.

### First exit timing

Windows, RTX 4080 SUPER, OpenGL Compatibility, 1280 × 720, fixed simulation
60 Hz, uncapped rendering. Each launch used a fresh temporary profile.
Three trips per launch crossed the real door, allowed scenery to load and
returned indoors. The frame timer measures elapsed time. The first indoor
measurement begins at room creation and excludes process launch. An early
trial without the required fixed simulation timed out and was discarded.
A log matcher also counted the word “failures” in a success line. Verified
the six crossing rows, process exit and exact zero-failure marker instead.

The old startup sample covered roads and water. The revised sample also
exercises the painted facades, vegetation, wildlife and both local light
conditions inside one 32 × 32 offscreen viewport. No extra town cells are
loaded. A diagnostic run put about 89 ms between the start and end of the
first street draw after the first set of sample materials was added.

The comparison used the same exported Windows runtime with a temporary
benchmark scene in two separate test packs. The distributed ZIPs exclude
that scene. Times are in milliseconds. The last column is the 95th
percentile of frames over the first exit and its following 120 frames.

| Variant | Run | First indoor | First street | Street p95 |
| --- | --- | ---: | ---: | ---: |
| Before | 1 | 3400.07 | 4732.77 | 11.18 |
| After | 1 | 2866.55 | 38.96 | 9.84 |
| Before | 2 | 1860.28 | 145.30 | 9.39 |
| After | 2 | 1978.88 | 38.52 | 9.94 |
| Before | 3 | 1878.15 | 138.46 | 9.28 |
| After | 3 | 2070.29 | 38.08 | 8.84 |
| Before | 4 | 1980.33 | 159.52 | 10.15 |
| After | 4 | 2031.53 | 38.97 | 10.92 |

The first pair ran in order on the same GPU with no driver cache reset.
Do not use that outlier to predict a first install. Across runs 2–4,
median first street time fell from 145.30 to 38.52 ms. The indoor frame
moved from 1878.15 to 2031.53 ms. Repeat street crossings after the change
took 11.10–16.90 ms. A first exit still exceeds a single 60 Hz frame.
The 95th-percentile results do not show an across-the-board FPS increase.

The earlier ten-view survey on this PC used 90 settling and 60 sampled
frames at each stop, with residents held in position. The median range
was 2.61–4.01 ms on Low, 2.54–4.15 on Medium and 2.43–4.83 on High. The
separate final streaming test at the market counted 193, 414 and 996
placements respectively, out of 996. Retained collision and NPC simulation
stay active across view settings.

### Builds and next review

The local `build/` folder contains matching Windows x64 and macOS Universal
ZIPs, quick-start notes inside each ZIP, checksums and rendered previews.
The guide reads the current protocol from source. Checked both packages
for private files, valid game content and matching launchers. Extracted
Windows menu, solo and resume tests passed. The packaged resume test models
Decide later in its own temporary file. The game input suite exercises the
button. A separate GPU run rendered the actual register in the Windows ZIP
and verified a fresh v9 save. Verified Mac executable permissions, both
CPU architectures, metadata and pack contents on Windows.

Next, try both jobs with a physical controller and friends on separate
computers. Check a native Mac launch and a lower-spec graphics card.
Windows is unsigned. macOS is ad-hoc signed without notarization. Continue
Phase 1 with Pella's bench, Kit's sign and Juno's third chair after review.
This milestone leaves the rest of Phase 1 and the later releases open.

## 18 December 2026 · A Living Capital 0.11.1 · Lodge camera and Coin

Scope agreed after the narrated Town 1 recording. The [playtest review](STARFALL_PHASE1_PLAYTEST.md)
records the timeline, sources, design comparisons and next choices. Backed up the
working project first in `D:\Programs\Starfall Backups\Starfall-before-camera-HUD-20261218-1214.zip`.
The backup includes 468 files and every entry matched its source by SHA-256.
Kept existing local changes, the 0.11.0 ZIPs, private saves and Git history intact.

### What changed

- Start a bedroom view 5.4 m behind the guest, looking toward the numbered
  door. Opening it turns the guest and view. A step crosses the sill. A held
  forward stick can carry the traveller to reception. Hall, landing and stair
  cues use local positions and keep manual zoom. Right stick or mouse cancels,
  R3 requests a rear view and reduced motion skips the pan. A new latch action
  requests a new view. No automatic following was added to the outdoor orbit.
- Keep both sides of a door readable as it opens. Improved the lodge sightlines,
  the top of the stairwell and the return hint. Only the opener turns, even
  when several guests share the market door. A movement input wins immediately.
- Interpolate the local traveller between 60 Hz physics ticks and follow that
  same rendered position. Clear interpolation on cuts and rest changes.
  Cap indoor and outdoor follow lag separately. The server still owns movement.
  A guest's eased height now settles exactly when the host has reached ground
  and the remaining height is within the lodge's 2.5 cm tolerance. Detect the
  stair strip independently of intermediate heights in other rooms.
- The opening states 5 Coin and the lodge for a new life, or the actual balance
  for an existing guest. The job cards describe the work. Journal entries show
  the 4 Coin completion reward. Wallet stays at the top right in conversations,
  even at zero. Drop the day if necessary at large UI scale. Solo v9, co-op
  v8 and protocol 12 are unchanged.
- Added a focused camera suite to the CLI and local MCP tool. Fixed an intermittent
  headless shutdown error. The route test releases the room before quitting.
  Like the rest of the mix, birdsong skips accelerated runs on the dummy audio
  driver. The two recording tests explicitly turn it on. All ordinary sound
  drivers keep the original bird timing, samples and volume.

### Verification in disposable profiles

- `node tools/astra/check.mjs all` passed room 84, lodge, camera 45, town 292,
  clock 14, saves 38, character 62, bag 201, evening 102, routes 44 and scenery 41.
  Static project checks found 0 warnings or errors in 260 files.
  The camera suite also passed at fixed 30, 60, 90 and 144 Hz in addition to
  its 120 Hz default. Checked all four rooms at both speeds, timing in both
  stair directions, reversals, manual look, reduced motion, no forced walk,
  wallet scale 0.8 to 1.5 and amounts from zero to 2,147,483,647 Coin.
- Before, a steady 120 Hz run with 60 physics ticks repeated the character
  position for 68 of 137 intervals. Camera-step SD was 49.955 mm. After,
  no repeated displayed positions and under 0.001 mm SD. The 7.35 m/s sprint
  is unchanged. This measures straight motion under controlled timing.
- Rendered the lodge, counter, market exit and square with simulated pad
  inputs in solo and as a local host. Also repeated the solo route in rain.
  Controller, door and market probes passed, including the chosen 13 m zoom
  across the market threshold. Standalone dialogue tests and real-time audio
  checks passed for boots, weather, mute, positional birds and stopping indoors.
- In a separate two-process test, a joined player took the key in Acorn, walked
  and ran down to reception and climbed back to the room corridor. This found
  two edge cases that the solo tests could not catch. A residual height delayed
  the last turn. Testing both sides of the landing with a single exact Z limit
  could reverse a sprint. Both guest round trips now pass. A third regression
  protects against a snap between floors triggering a stair cue away from the stairs.
- `node room_3d/party_check.mjs` covered local host plus three guests, full and
  invalid joins, private inventory, interrupted trades, room access, slot reuse,
  late join, guest identities, host restart and saved weather and job progress.
- Built Windows x64 and universal macOS archives. Extracted Windows game
  passed menu, solo and resume checks. Verified the rendered Windows register,
  fresh v9 save, both macOS CPU slices, executable permission, metadata, game
  pack, quick guides and checksums. Windows remains unsigned. The Mac package
  is ad-hoc signed without notarisation.
- The street audit matched 64 cottages and 368 generated trees. Six sites
  received visual checks in Godot. Three material studies were rendered over
  the same frontage by day, at dusk and from ground level. The local interface
  viewer passed all nine sample choices, 12 street views, reset, keyboard,
  simulated gamepad and five viewport widths. Road treatments, the alternate
  dialogue layouts and paid room offers remain previews. Co-op friends currently
  pass through each other. The survey's two-body width is a comfort goal.

### Open for review

Evaluate the turn timing on a physical controller. Test a native Mac launch,
a lower-spec GPU and a guest on a separate computer. The local network test
cannot measure remote latency. Pick dialogue styles and a street treatment
before extending the changes. No hunger, lodging fee or new shop crossing yet.
Local source and visual review backups have independent SHA-256 sidecars.

## 18 December 2026 · Part 1 • Town 1 • Clear views

The player chose Lantern cobbles for streets, Garden walk for homes and
Orchard lane only on farmland. Use a speech bubble for ordinary exchanges
and a panel where the story needs space. The full Town 1 pass is approved.
The main AGENTS.md now gives standing authority for development. The verified
pre-change archive includes uncommitted work and the repository history.

Reviewed local samples of the 10 min 14 s recording from 13:29 with the
commentary. At 2:05 a striped canopy masks the player, around 2:20 a roof
fills the frame, around 3:35 foliage fills it and at 5:31 a green roof
hides the traveller. The upload exceeded the video tool limit, so the
frames came from a local FFmpeg decode. No player profile was changed.

Applied [Godot's swept spring arm principle](https://docs.godotengine.org/en/stable/tutorials/3d/spring_arm.html)
to the existing orbit. The camera checks static obstacles with a small
sphere. Separate volumes protect canopies and high trim. They add no
barriers on the ground. A short prediction brakes before the lens hits
a wall. Pull in, try a nearer shoulder or lift at a dead end and let the
boom extend after clearing the view. Preserve the selected distance and
input direction. Very tight spaces can give a steep view. Avoid side
assistance during manual look or reduced motion.

- Passed the original 45 indoor camera checks, the updated 292 town checks,
  41 scenery checks and 16 outdoor checks. Synthetic 30/60/120/144 Hz runs
  returned to 14 m without oscillation. Across the bread stall, the nearest
  arm was 2.65 m. Removing pedestrians from the sweep cured a one-frame
  0.52 m result at high refresh.
- Rendered pixel comparisons passed for board, trunk, fountain and lodge
  entry. All four assisted and all four manual shots preserved 100% of the
  reference character mask in these test poses. The test also guards
  against a close-up that fills the screen with the character's head.
- Headless editor import succeeded with isolated local and roaming folders
  after the first sandboxed run reported a safe-save error.

## Part 1 • 18 December 2026 • Walk-through public doors

A or E now swings the door on each face of the nine public thresholds. Walk across to travel. You can turn away and stay on the street. The door closes behind you. The guild posting has its own X or F action. Mara, Toma and the florist bench leave the doorway clear. The lodge keeps its original walk-through route.

The hinge is shared on screen while permission to cross belongs to the person who opened it. That prevents another visitor's action from taking you across. Peers use protocol 13. Interior and exterior doors lead back to the same street. No new save fields are required for temporary doors.

Verified the portal suite headless and rendered in separate profiles, including retreat, both directions, a second traveller, nine entrances, 11 samples each and the note. Town 296, routes 50 and first evening 105 checks passed, plus shops, artisan, tea, Starling and Toma routes. Four local instances passed guest crossings, refusal of a fifth player, disconnects, rejoin and host restart. Review images caught a florist bench on the threshold, now moved clear.

## Part 1 • 18 December 2026 • From the street to each door

Built Lantern cobbles for the market, rounded garden walk paving for the residential streets, and a soft cart track with stepping stones at Windmill Farm. The dark paving now follows the shopping district and changes across a defined border. It no longer switches material across the whole world at the latitude of a shop. Rain and puddles still respond to weather. Shop aprons extend across their front walls. Residential gates, door colours, pots, lamps, beds and rooflines vary between neighbours. Removed duplicate doors from the back of each cottage.

Each of 64 surveyed cottages has a walk reaching the main network. Turned the problem frontages to the street and grouped the ridge, north market and eastern homes into rows of three. Ran the 4.7.2 road bake for the shared grass, ground and footstep mask. Collidable planting is reserved outside the approach before the grove pass. The new walk test sweeps the real body in both passing lanes and the centre. First pass found 15 flower-bed pinches. Moving the borders by the bend of the path resolved them. Replaced the trees on either side of the Artisan Row pair.

Passed the full headless suite, then walks (264) and scenery (41) again after refining the shop aprons and planting. Checked six rendered perspectives. The town footprint remains 300 × 210 m, with room for the stable and hospital. Private homes stay locked.

## Part 1 • 18 December 2026 • Hearthside

Moved speech into a cream and gold bubble tied to the speaker's projected position. Greetings fade on their own, decisions wait for the player and leave Coin visible. The selected reply has a distinct background and an A prompt. Keyboard shortcuts and focus survive a change of device. Long pages and enlarged UI can use a reading layout. Shop, guild, inn and tavern greetings use the local camera. Saved the research in [Town 1 field notes](STARFALL_TOWN1_RESEARCH.md).

Mara identifies her mother’s stall, the water damage and what handing over the seal accomplishes. The shutters across the lane open when you give Mara her stamped permit. Nia bakes. You can purchase a biscuit, or supply the apple for the lodge order. The bakery’s seating service is being built separately.

Checked 7 speakers at 3 scales including 150%, 70 headless checks plus rendered frames. Dialogue keyboard and controller focus passed, evening 105, routes 50, town 296. Inspected the bakery, Ink & Quill, Tide & Tea and artisan routes. Fixed the florist bench again after a diagonal approach test caught its outer corner. All 274 front walk checks now include both diagonals for remote shops.

## Part 1 • 18 December 2026 • The Sleeping Stag

All four guest rooms have clear floor space at the foot of the bed. Private storage is now the leather suitcase on the right of reception. The save key remains `chest` for backward compatibility. After checking out you retain free access, with the same one-item and stack controls, equipped-copy rules and separate guest inventories.

The initial stay is already covered. On a subsequent visit choose the previous room, take the next available room for the same 1 Coin or decline for free. Connected guests keep one assigned room each. The innkeeper rechecks availability and balance before changing a key. A visitor with no Coin may use reception and breakfast. The luggage prompt is distinct from the bell and clerk.

Verified the physical bedroom-to-desk walkthrough, rendered return offer and controller, mouse and keyboard storage controls. Rebooking someone else's reserved room is excluded. Ran the room, lodge, evening and Hearthside checks. Four local instances saved a bag at reception, paid only the returning guest's Coin, carried the new balance through deliveries and a trade and recovered the guest’s key, luggage and equipment in a different network slot after host restart. Duplicate and full sessions were rejected.

## Part 1 • 18 December 2026 • The town map

View or M unfolds the map. Move freely with the left stick or WASD, pick a named place with the D-pad, zoom with the shoulders or wheel and use A, Enter or a click to pin it. Y finds you, X clears, B or Escape closes. The list shows direct distance for browsing. The walking HUD uses distance along the route. Friends in other buildings appear at that door. This personal pin supersedes the story compass until arrival or cancellation and stays out of the shared save.

A lazy one-metre grid uses the baked pavement, riverbanks, bridge openings and static bodies. Avoiding a possible 3D navigation rebuild on every stream change keeps this out of normal movement and multiplayer traffic. Small inlaid gold markers show the next turns. A detour replans the route.

Tested in an isolated rendered and headless room. First pass routed straight through the hollow lodge facade to two destinations. Blocking complete building footprints fixed it. All 20 lodge trips passed 1,252 segment checks and the 190 distinct destination pairs passed real player shape sweeps in 83 ms total on the development PC. Also checked controller zoom isolation, movement blocking, arrival, reset and rerouting. Inspected full, zoomed, pinned and street views.

## Part 1 • 18 December 2026 • Signed and sealed

The public register and Guild Hall now have separate boards. Six pinned papers on each, illustrations, payment and customer up front. Open a paper before accepting, copy the actual names of Mara's witnesses, or mark a place on your personal map. B or Escape backs up one page. Controller, keyboard, number shortcuts and pointer supported. Coin stays visible.

Dain needs reflectors for a boat, Sela sews pillows for the night watch, Iris is sending her brother a garden and Oriel wants a first sketchbook for Kit. One personal request at a time, on your guild card, alongside the shared apple order. No penalty for returning a request. Each maker accepts the actual goods once and remembers. Solo schema 10, party schema 9, network protocol 14. Old saves get a blank personal order book. One player's receipts never transfer to another via town sharing.

Passed the full 17-scope suite on disposable data. The new 55 checks exercise all four hand-ins, duplicate claims, invalid clients, full read before accept, withdrawal, solo serialization, guest recovery and private work. Rendered register, grid, individual requests and full guild journey inspected. Corrected rotated type by keeping the paper at a slight angle and setting its lettering level.

## Part 1 • 18 December 2026 • A breakfast and a table for four

Bea serves the common room from the kitchen beside the hearth. Four guest places always have a free roll. Mina visits the eight seats in Honey Loaf, which open with only the vase and flowers. Use X or F at a dining chair for three choices per venue. Standing cancels undelivered food. Servers walk around the furniture, take orders in turn, prepare them and carry plates in both hands. The diner takes three bites with a reduced-motion option. Fullness is restored on service. The table clears when you get up.

Fullness starts at 75%. A full bar lasts 20 minutes of walking in an open world, with 25% extra use while sprinting. A low bar points to free breakfast. No death, lockout or change of movement. Eat spare apples and honey biscuits from My bag away from a shop. A host alone validates location, seats, food, payment and fullness. Live servers, trays and pending orders stay out of the save, so only completed meals cost Coin. Saved schemas 11 solo and 10 party, protocol 15.

71 dining checks including coverage of every chair aisle, controller, eating, six menu prices, zero Coin, an interrupted four-ticket queue and persistence. Rendered both kitchens, tray walks, menu, table handovers and the seated gesture. Cleared the kitchen window and separated the wall and counter collision tests. Room 85, lodge, character 62, bag 201, first evening 105 and save 38 checks passed. Four separate local instances tested P4 soup service while the host left, no inherited bill on chair reuse, rejection, reconnection and host restart.

## Part 1 · 9 · Taking shelter · 18 December 2026

- Mara walks to the door in rain. She serves at the left of Nia, keeps her existing prices, story, guild hand-in and speech anchor, and opens the outside counter again after the shower. A conversation holds the shift. Wren walks in from his market round for a break, leaves the chair alone if occupied and has his own sitting pose and cup. The clock over the oven really is five minutes fast.
- One shift frame per host update (network protocol 16). Interior sets and their street counterparts change together. Tidied wording for both locations. Movement tests compare all checkpoint fields and independently bound expected hunger changes over time.
- 24 shifts checks, 300 main town checks and the Toma, shops and tea routes passed. A physical walk exposed a 0.18 m miss at the sealed shop façade. Moved the stop onto the safe side and retested in view. Reframed Mara after her speech bubble covered Nia. Rendered the two conversations in Godot.
- Four local processes passed including a rainy counter visit, dry late joins, returning with rain after restart, full and duplicate rejection, private inventories, departures, guest slot change, separate openings and persistent shared orders. No router changes.

## Part 1 · 10 · Windmill Farm · 18 December 2026

- Registered the actual orchard trunks as the sources of apples, golden pears and sun oranges. Each tree has one matching type of fruit, one solid trunk and a reachable stand. Each player can gather, eat, store, trade or sell the fruit. A 20-second personal timer for each kind covers both baskets and trees. The same authority checks apply in a guest’s district even when the host is far away. Orchard Lane is a map destination.
- Sorrel and Fen work under a striped awning by the mill from 06:00 to 21:30. Offer a pear and an orange for 4 Coin or buy a slice of seed cake for 1 Coin. The interior of the private mill stays closed. Existing apple requests do not consume other fruit.
- 245 bag, 274 street, 36 atlas and 41 scenery checks passed. Farm controller route picked fruit from each variety with low view distance, tested duplicate requests, sold a pair, ate at the counter, reloaded the receipt and checked shift changes. Reframed the two conversations and moved a wheat sheaf after reviewing the game screenshots.

## Part 1 · 11 · A sign for the bees · 18 December 2026

- Pella can post a request, accept an introduction for either garden, or meet Kit through the exhibition. Their actual bodies follow the street grid from their own circuits, measure the bed together and return to work. After naming the sign and allowing a quarter of a game hour for drying, players can bring them together over a bun. The pair meet again for lunch. Kit puts the brushes away. The sign, flowers and their place in town stay visible.
- Both gardens are on the map and the last market paper changes during the story. The named sign and the pair’s friendship are public. Who volunteered, who named the garden and the flower pressed in a player’s journal are personal. Existing saves open with no invented history. Solo story 12, hosted file 11, protocol 17.
- Real-time controller and keyboard hints fit the lower bar again. Repositioned the flower beds and lamp after a failed clearance sweep and a visual inspection. The walking check followed the actual trips both ways, about 37–39 seconds to meet, while the separate screenshot route jumped to each scene to review composition.
- 51 garden, 300 town, 274 street, 38 atlas, 55 postings, 38 save and 105 opening checks passed. Four-process restart passed including a guest introducing Kit at the exhibition, host and guest seeing the same site, and the personal introduction present only for the guest on disk.

## Part 1 · Juno’s third chair and an encore

- Find Zella on Festival Green in the afternoon. Try the duck or the oar beat. Both are original short sounds on the effects bus. At nine Lyra and Zella save seats at Tide & Tea. Join from a free chair at their table with X or F. The conversation can continue past closing.
- A boot, the two routes home or a quiet word lead to different memories. Zella can invite you on a walk, remember a polite refusal and later hear a new verse. Only distance covered walking together counts. Hosts sync the actual trips and seats, leaving answers private. Earlier saves gain empty memories.
- All 22 check groups passed. Supper passed 29 checks after adding the audio cues, including an observed trip of over two minutes on foot. The initial remote test jumped the clock and gave the walkers twelve seconds to arrive. The network fixture now starts their final approach near the door. Four ENet peers passed a host restart, joining a table, a private reply, standing and leaving. The long route runs independently in the supper group.
- Rendered the rehearsal and café views. Rebuild the two original effects with tools/audio/foley.gd. Story 13, co-op 12 and protocol 18.

## Part 1 · Orchard Stables

- Ride Bramble, Honey, Lark or Ink from the west road at Windmill Farm. E / A borrows one horse or steps off onto a clear flank. Shift / B gallops at 14.7 m/s, three times the original run. In motion the centre hint clears and the lens follows the rider's height. Steer, orbit and zoom normally. On foot beside your horse use F / X to send it home.
- A free loan lasts for the session. Each horse stays where its rider left it, with a personal map entry. Keep entrances clear. Changing loans or leaving frees the previous bay. No economy or save schema change. Protocol 19 adds mount, ownership and tie coordinates to the player frame. The host owns the four loans. A returning player who quit on a tie rail spawns in the aisle.
- Four coat and tack sets share a custom articulated horse. Separate trot and gallop foot timings, leg IK, shoulders, ears, tail, reins and a seated rider pose. Original stone and turf impacts use the SFX bus. Reins meet both hands. Reduced motion cuts body roll and mounting lift.
- Stable passed 36 checks, atlas 39, scenery 41. Reviewed the yard, close saddle views, two gallop phases and the tether. Tested all four riding and returning their own horses on loopback after a host restart. The first version closed a guest dialogue before it appeared. The test now waits for the actual reply and host arrival before moving on. Full four-peer suite passed.

## Part 1 · Lantern Hospital

- Converted the closed building west of the lodge into a short-stay ward. Repositioned the tree opposite and the lamppost. Inside, visit Nico at the window, give Alma two sprigs of lavender for fresh linen and 5 Coin once per person, or take free soup at 25% fullness or less. The bowl restores 42 points and leaves the next serving for somebody else.
- The lavender by the pillows shows for the whole party. Meeting Nico and getting paid stay personal. Solo story 14, hosted format 13, protocol 20. Restored an older save with a fresh ward and checked the hosted record from inside. Also fixed an inventory type inconsistency for the café biscuit that could invalidate a live bag before JSON conversion.
- Passed 23 ward, 40 atlas, 38 save, 29 supper and 274 path checks. Reviewed six ward views, moved the pen out of Alma’s face and added a stool under Nico’s bandaged foot. Four real processes passed a host restart, all four rides, a guest entering the hospital, receiving personal pay, meeting Nico, saving and walking back out.

## Part 1 · The Bent Oar

- At the north end of the upper gardens the original Observatory now opens onto a museum. Visit Safi, inspect the harbour glass, ferry and north lens, or walk upstairs to the star wheel. Turn the three rings with arrows, D-pad, stick or pointer. Left and right turn a ring. Up and down change rings. E or A takes the aligned chart. Esc or B leaves it behind. Returning after solving shows the completed sky.
- Nico and Safi can be met in either order. Return to the west window of Lantern Hospital and choose what to do with the light. The first chart colours the whole ward, and the story remembers each visitor's choice. The quest stays out of the trade inventory. The host checks location and one-time credit. Like other tabletop activities the wheel runs on the local client. Solo story 15, co-op 14 and protocol 21.
- Measured a maximum 0.0178 m vertical change per 60 Hz tick for both player and camera walking the seven steps. Restored an upper-deck save. Captured the three exhibits, before and after shots of the dial and the lit ward. Fixed a test that sent desktop coordinates into a headless viewport, moved the conversation so the constellation stays visible and gave Safi a brass navigation cap.
- 36 museum, 24 ward, 40 atlas, 123 doors, 38 save and 41 scenery checks passed. The four-process loopback passed a restart, a guest solving the wheel and turning on the ward light, and a disk read proving that only the visitor received personal credit.

## Part 1 · 16 · The Last Ferry and the square · 18 December 2026

- Swept the river between the surveyed banks, kept the distant sea coarse and used the second channel of the light map to shade moored hulls. Local crests now travel downriver. Rain hits in small expanding rings, sunset and the lamps break up in the current. This is a single stylised surface with projected light, with no reflection camera.
- A pilot takes one of the twelve boats in a loop between the bridges. Its direction, wake and lamp follow the shared clock on every machine. At a quarter past each night hour, two quiet rings carry to the west bridge and the ward. When the first chart lit the ferry, Nico's lamp answers twice. Joining late skips missed bells. The ferry is scenery and story, with no boarding or travel fee.
- Kept the celestial fountain silhouette. The pool catches eight expanding ripples and a short spray under each jet. One inclined ring turns. The near animation budget still applies. Reduced Motion holds the pool, orrery, current, ferry and ward reply still.
- Added the water scope to the runner and MCP. Passed water 27, scenery 41 and museum 36. The lap test samples 3,600 positions. Reviewed eight rendered scenes including wet and dry quays, the pilot, twilight and the fountain. Godot 4.7.2 Compatibility on this RTX 4080 SUPER, 1280 × 720 with vsync off, median ms per rendered frame over 65 draws at fixed simulation speed, before → after. Square 2.672 → 2.828, westward bridge view 2.218 → 2.270 and rainy bridge 2.274 → 2.366. Final p95 values 3.288, 2.917 and 2.824 ms. These are short same-PC samples, not a lower-end performance claim.

## Part 1 · 17 · Invitations around town · 18 December 2026

- Added a second page of six papers to the market noticeboard. Tab, the shoulder buttons and the two tabs switch pages and remember the reader’s place. B backs out one level. The guild board still shows work only. Added original horseshoe, lantern, teacup, drum and star-wheel illustrations.
- Nia, Alma, Safi, Zella, Juno, the stables and the ferry pilot hint at their activities. Notes change after making a star chart, completing a visit, rehearsing a sound, lighting the ward or running low on food. The orchard notice gives Sorrel’s shift and price. All papers lead to real map pins, including West Bridge. No browsing cost or side effects.
- Tested mouse tabs, keyboard, controller, six directions, the guild returning to its own page, private progress and shared news, type size at the longest note and the physical route graph. Passed 78 posting, 41 atlas and 51 garden checks. Reviewed the paper grid and four open letters.

## Part 1 · 18 · A place at the table · 18 December 2026

- Adapted the lodge cloth from the everyday stories notebook. Visit the breakfast table at The Sleeping Stag. Read four leads, sew a patch for your own work and read notes from Nell, the late shift, Toma and Nico. Choices can change the letters. Anyone can complete one or both backgrounds’ jobs. Finishing the four stories adds a fringe to the cloth and a new line at the desk. A personal monogram follows the current character name.
- The runner on the table shows the shared patches. A friend’s square never grants you their completion or letter. Solo v16, hosted v15 and network protocol 22. Old jobs count on first visit. The breakfast roll now restores 25 points of fullness at the standing table for free. Previous behaviour reported feeding you but left the meter unchanged. Added an apron check to the CLI and MCP, and surfaced script error lines before cascading failures.
- Verified the four personal saves, legacy upgrade, late arrivals, invalid data, controller, mouse, keyboard and bag handoff. Passed apron 55, evening 105, solo lodge, hosted saves 38, dining 71. Reviewed all four motifs in the room and the illustrated letters. Four ENet peers ran both jobs, kept private rewards and shared one supper square. The first disk assertion included disconnected players whose town snapshot refreshes only on arrival. Added a second full restart with two previously absent players and the guest moving into slot four. All four saw the new cloth and ward. Only the original guest had the private patch and chart.

## Part 1 · 19 · The garden gate and lane edges · 18 December 2026

- The full sweep caught two old paths into the new museum. The public lane now ends at the actual exterior landing. Lyra stops on either side of the portico rather than crossing the closed leaf. A new check reaches the handle, then confirms the shut door stops a person. The public entry checks still require a complete walk through both ways.
- Added the central forecourt to the common surface mask. A summed-area pass rounds acute leftover turf between paths. It can only add stone at a junction. The baked result goes to the shader, vegetation, routes and footsteps. No additional work per frame for smoothing. Added a worn sandstone edge outside the orchard and two turf boundary checks. Regenerated the road resource and compared it byte for byte against the survey.
- Inspected eight rendered approaches. Passed walks 279, town 300, museum 36, doors 123, atlas 41 and scenery 41. All 170 segments were swept on the centre line and 75 cm either side. MCP controller, door and market routes at the preceding checkpoint showed the selected 13 m zoom, 2.65 m/s walk, 7.35 m/s run and a clean door crossing. A separate intermittent shutdown error in the supper test is under investigation.

## Part 1 · 20 · Neighbouring houses · 18 December 2026

- Reworked three instanced cottage models covering 64 houses. The warm roofs have pot chimneys, red shutters, a brass letterbox and three clerestory lights. The slate roofs have star glass and a flower balcony. The green roofs have awnings, climbing plants and a round wheel in the gable. All three have trellises at the back. Gables are spaced within each row without changing later random draws or blocking a door. Same footprints and streaming distances.
- New scenery bench route --houses --shot for six day, rain and night comparisons. Medium distance with the other tests running on the same PC. Day terrace 431,167 → 463,915 primitives and 741 → 754 calls, garden pair 532,215 → 564,379 and 931 → 950. The six final medians were 3.57 to 4.73 ms at 1280 × 720 on the RTX 4080 SUPER. No speed-up inferred. Inspected rendered fronts, rain, night, and the actual close camera between two rows.
- Verbose Godot diagnostics showed wind, footsteps and drum playbacks retaining references when accelerated simulations quit. The two checks that deliberately enable audio now free the scene and let the mixer finish over 12 real intervals. Three supper runs and two stable runs closed cleanly. No changes to sound behaviour in play. A regression running while the two cottage methods were being authored caught the partial staging file, so the whole run was restarted on the complete source. All 27 scopes then passed, including the 299 walk, 300 town, 50 on-foot and 245 bag checks.

## Part 1 · 21 · Running past a corner · 18 December 2026

- A side-on sprint past a cottage revealed a roughly 50° change within one 60 Hz frame. Another pass behind a sign reopened the camera by several metres in one step. A sphere now tests short intervals along the actual path before the lens reaches the obstruction. Forward prediction stops at a solid facade. The view draws in proportionally to the remaining distance, with a little more time for a full overview. The last collision sweep still protects the sightline. Manual yaw, chosen zoom and direction of travel stay independent.
- Checked passability with each real body size. Measured eight runs and seven rides at 30, 60, 120 and 144 Hz in two directions, including the accelerated return at maximum zoom. On those 120 passes at the four rates, the worst default 60 Hz turn was 3.73° and the largest single-frame scale ratio change was 11.4%. At the 22 m overview the 60 Hz peaks were 3.09° and 14.5%. Shortening can still happen immediately after a teleport or an unexpected collision. These are scripted traversals, not a physical controller assessment.
- Pulled the Orchard Stables lamps back toward their brackets and raised them 21 cm. Reviewed the rider silhouette, stalls and gallop in the running game. Passed sight 151, camera 45 and stable 36.

## Part 1 · 22 · A Living Capital 0.12.0 candidate · 18 December 2026

- Set the project and both export presets to 0.12.0, protocol 22. Updated the player guides, four-part plan, current context, check list and file map. Keep the original profile path. Skip the F6-only lodge reference in the exporter. Include the actual room, shaders, credits and matching control guide.
- Tested a first pair of standalone archives. The Windows executable and the Mac PCK under Godot on Windows opened the menu, started a new solo life with 5 Coin and resumed it. Checked ZIP paths, CRCs, licence files, x64 Windows binary, Apple Silicon and Intel Mac executable slices, required Town 1 resources and absence of test material. No native macOS run.
- Added an upgrade test using the checksum-verified 0.11.1 Windows pack. The old release wrote a temporary solo record and one host plus three guest records with different Coin, rooms, stored goods and personal progress. The new packs each upgraded the originals from 9/8 to 16/15. Compared all pre-existing fields other than schema versions, verified the old bytes in both backups and checked a second save and reload. Both passed. The harness never opens a real save.
- The gameplay capture showed an irrelevant distance to the counter while eating. Hide navigation while seated or resting and restore directions on standing up. Nia now introduces the actual server Mina. Dining 74 and rendered hearth and dining checks passed. Rebuild both packages from the final game after the complete regression.

## Part 1 · 23 · Willow Bridge · 18 December 2026

- Raised the west span by 1.32 m with a level crown, a gold and jade star, graduated stone steps, a sloping middle lane, six lamps and new railings. Market Bridge stays level. The smooth deck follows the same curve in the artwork, traveller, mounted pose, dismount, parked horse, guest interpolation and resume logic. This keeps the camera from hopping over each step. No change to save format, protocol, the main streets or the closed Northern Road.
- Kept the wide stone piers solid and split the camera shapes into pier, stem and lantern after a view beside the steps pulled in too far. The 12.5 m test view held at least 12.42 m in both directions. Water 40 and riding 42 passed. At a 14.7 m/s gallop the biggest 60 Hz height step was 0.061 m. The controller expedition reached the festival, crossed both bridges and returned through the lodge door. All six district residents completed all 22 activities with no stalls in the separate routines run.
- Caught a test that exited before the final six riding checks and audio cleanup. Moved its exit back to the end and ran three clean verbose repeats. Corrected another test that checked the host pose in the same call as direct test placement. Wait for a physics step and a rendered pose, with a test-only barrier so no player rides away during inspection. All four processes now verify each of the four riders and their tethers on both inclines, then return all horses. The complete restart, absent guest, hospital, story, trade and identity run passed.
- Rendered the steps, mounted and dismounted views, river, farm, garden, bakery and supper. Wait for the scene fade to finish before capturing rehearsal. The desktop checks require the new bridge resource.

## Part 1 · 24 · Street conversations · 18 December 2026

- The rehearsal capture had scenery crowding the conversation. The old shot cut straight from the protected walking camera to a fixed angle. Testing 980 nearby approaches found 128 with a blocked sightline and 80 where the lens was inside a solid camera shape. Keep a clear original view. On obstruction, check the other shoulder, profile, height and low orchard views using sweeps from the lens to both people. Keep the previous walking view in an exceptionally tight corner. This happens once at conversation start. Walking aim and zoom are unchanged.
- Added a solid street sightline to the shared test for talking to a walker. The expanded survey found a nominal contact across the closed Tide & Tea door and orchard branches beside Bram. The former now blocks speech and the latter uses a low view. The expanded pass with repeated path stops tested 5,917 positions. The permanent check deduplicates stops. The latest run had 5,155 camera placements, zero blocked faces, zero lenses inside scenery and zero missed shots. This is a geometry test of sampled approaches.
- Allow for the projected width of the speaker’s face including the tail of the bubble. Keep short replies and Close under the spoken line when space permits. Larger exchanges can use the reading layout. Checked six more conversations with the Coin, head and action regions at 80%, 100% and 150% UI scale. Rendered the same route with real Godot controls. Hearth 136, sight 151, garden 51 and water 40 passed.
- A full check detected a WAV still active at shutdown. Reproduced the exact bell.res playback under verbose logging. The accelerated water check calls the ferry bell directly, bypassing the usual mute. Stop it after checking both rings, release the scene, and drain the audio mixer using the shared helper. Five clean verbose repeats. In-game bell timing and volume are unchanged.

## Part 1 · 25 · Room for three · 18 December 2026

- The first full run against checkpoint 24 passed all 27 suites. While reviewing the final captures I saw that a short bubble could leave the speaker clear and still cover the second person at supper. Moved the existing table shot slightly to one side, reserved a column for the dialogue, and gave the active speaker a small speech mark. Hold the same view when Lyra answers Zella. The mark follows the speaker’s face horizontally and clears their hair vertically.
- Checked the original seats, the other table, different occupied seats and both voices. At each of three UI scales the test projects the guests’ faces and the remaining chair positions and checks the response column, balance and marker. Six rendered arrangements and text variants were also reviewed in Godot. Supper 155 and hearth 136 passed. The changes are local to presentation. They do not alter story, time or the network format.

## Part 1 · 26 · A town shared between builds · 18 December 2026

- Built 0.12.0 from checkpoint 25. Verified the Windows and universal Mac archives and the two release SHA-256 values. The extracted Windows executable and the Mac game data in Windows Godot each passed menu, solo and resume. The verified 0.11.1 pack wrote test saves for one solo player and four hosted characters. Each 0.12.0 pack upgraded them, kept the previous backup bytes and reopened the upgraded files successfully. The source ENet test also passed on the same game revision.
- Made the desktop check repeatable with the optional `--party` flag. A separate driver loads the existing party scenario from the development machine. All assets and game code come from the exported data. The runner uses fresh per-peer profiles and switches which pack runs each character when the host restarts. No test scripts or personal data are required in the release ZIPs.
- Passed a four-player run across the exported data sets, with two host restarts. Checked a full room, invalid and duplicate joins, a dropped trade, slot reuse, kept items, weather, two origins, the public hospital change, the chart, shared supper cloth, private mail and a morning return by friends who were away. All instances ran on Windows loopback. This leaves native Mac, Gatekeeper and separate-machine checks open.
- Ran controller, door and market against an isolated copy of the installed source. Input simulation measured 2.65 and 7.35 m/s, an open / walk through / close at the lodge, and the route to Central Square with 13 m selected and 5 Coin visible. Visually checked both captures. A physical pad still needs a human feel check.

## Part 1 · 27 · By the fire · 18 December 2026

- The full checkpoint 26 regression passed 27 suites. A rendered Windows ZIP check then showed an empty profile offering to continue an existing save and the player's back against a bare door. Checked 20 in-engine views and put the live title portrait beside the lodge fire. It follows the player's actual outfit. Solo restoration and host admission still place players from their own records. The title neither saves a life nor advances the town clock.
- Show a first visit when neither the solo file nor its previous copy exists. Add Quit only on the title and route Down from Join to Settings, away from Quit. Made fullscreen and Reduce motion available with the pad and persisted both in the existing device settings. F11 still works. Rain, window glass and river flow follow the motion preference even while the game clock is paused.
- Checked the real dimensions of the title in 1024 × 768, 1280 × 720, 1440 × 810 and 1920 × 1080 fullscreen. The 4:3 device has a centred 1024 × 576 game view. Godot's movie writer alone always requested a 720p game capture. Added checks for fresh and returning labels, focus order, 150% layout with a long recovery message, motion and the outfit preview. Character 82 passed. The separate rendered run switched into fullscreen on the pad and restored the window with F11 at both interface sizes. The prior ZIP pair is retained with checkpoint 26.

## Part 1 · 28 · A Living Capital 0.12.0 · 18 December 2026

- The final player ZIPs are built from checkpoint 27. This handoff adds documentation and removes a trailing blank from one line of the cobblestone shader. No runtime change. Town 1 is ready for a player review. The world remains 300 × 210 m with the Northern Road closed until Part 2. The desktop shortcut points at the Godot project launcher in D:\Programs\Starfall.
- The revised Windows title, guest register and return screen were rendered directly from the extracted executable using a disposable profile. Checked the fresh prompt, 5 Coin start and Continue after a first save. Confirmed actual display changes separately from the recording viewport.
- Installed source passed all 27 suites, including the updated 82 character checks, 151 sight checks, 123 door checks, 299 path checks and 155 supper checks. Controller, lodge exit and market routes passed on the same movement revision. The offline guide has 60 frames from real Godot sessions. Desktop and narrow-screen layout checks covered navigation, images, keyboard controls and the enlarged views.
- The project and the exported data both passed a four-player loopback session with two host restarts, a fifth arrival, disconnects, duplicate rejection, trade recovery and private versus public progress. Matched the saved character after a slot change and a rename. The two data packs swapped sides of the connection after restart. Verified the older solo plus four-player saves again with the 0.11.1 writer. Current solo schema 16, host schema 15, protocol 22. No real player saves used.
- Physical controller feel, a second computer over a private network, Gatekeeper and native macOS play still need review. The Windows archive is unsigned. The Intel and Apple Silicon app carries an ad-hoc signature without notarization. An offline check matched the bundled resources and both sets of page digests for all 21,117 Intel and 20,084 Apple Silicon pages. Windows Godot ran the Mac game data.
- The verified source ZIPs and release directory are in D:\Programs\Starfall Backups. Keep Players separate from the source and the private Checks folder. These are local copies on the same drive. No new cloud move or remote upload.

| Release file | SHA-256 |
| --- | --- |
| `Starfall-0.12.0-Windows-x64.zip` | `361f3cab00e9cbf46ea41dfa97a00a08d4649ec69e55bf04c5c1aae75c5521fc` |
| `Starfall-0.12.0-macOS-Universal.zip` | `b2eb3331bb11221d552730941639a0d7bf115bd0899d96c98739b83929d0d1f0` |
| `Starfall-0.12.0-Town-guide.zip` | `d7de215d96982382dcaf7a23d127184144e8601caf5bc2701bb886428d953aa1` |

## 20 December 2026 · Phase 1.1 · Continue the existing game

Started on master d888210. Archived and verified the source and kept a
separate local backup of private saves. Used disposable profiles throughout.

- Continue Saved Game lists solo games by most recent use. The original
  file remains Save 1, with its own recovery copy. New Game creates a
  separate numbered file. Unreadable and newer files keep their numbers.
  A saved character is local to that adventure. The title character is
  the starting look for a new game or co-op. Edit a particular solo
  character from Pause. That never spends money or resets the town.
- Camera style defaults to Assisted. Manual keeps the selected outdoor
  zoom behind trees and buildings. Door and stair turns have a separate
  switch. Both preferences stay on this computer. Map pins can be changed
  or cleared while the map is open. B, Escape or Map returns to play.
- All 27 original suites passed before changes. New tests cover 35 save
  checks across a restart, 157 obstruction checks, 43 atlas checks, 82
  character checks, 45 camera checks, 123 door checks and 38 hosted save
  checks. Examined actual Godot title, chooser and settings captures.
  Four players on loopback passed join, trade, full/duplicate rejection,
  slot reuse and two world restarts. Repeat after the economy update.
- The Codex project at D:\Programs\Starfall registers oracle_godot.
  The earlier Oracle inc project does not. Direct MCP startup, reference,
  checks and a controller walk/run/turn worked in the Starfall folder.

### 20 Dec 2026 • Player phase, prices and journey time

- Kept the capital and its saved lives. Old Coin converts to one Gold per Coin, once. Fresh lives get 5 Gold. 10 Copper buys an apple, 10 Silver makes 1 Gold. The single integer Copper balance preserves exact change through shops, jobs, prices, trading and all four host wallets. Solo schema 17, host 16, protocol 23. Use matching clients.
- First room included. Acorn and Moon are 7 Silver, Oak and Sun are 1 Gold. Reception quotes an exact room and price before booking, rechecks inventory of rooms at payment and protects luggage on checkout. No midnight debits or handouts. The HUD, menu and trade labels now show denominations.
- Journey clock stores an absolute game time, route progress and a possible recorded delay. A ten-minute simulated test on a three-point road includes two observers, unloading, resume and a midnight crossing. This is a tested helper for Phase 2. No new region or NPC departure has been enabled.
- Passed all 30 suites in disposable profiles, including 55 economy checks and 21 journey checks. Local four-player party passed through full capacity, fifth rejection, multiple host restarts, trading and rejoining under a new slot. Reviewed rendered wallet, counter and trade captures. Adjusted wallet alignment after seeing overlap at large text.

### 20 Dec 2026 • Personal Item Box

- Existing bag controls open the Item Box. Capacity goes from 12 to 20 to 32 ordinary stacks, priced at 2 and 5 Gold. Each stack holds 99. Money, keys and delivery parcels stay separate. Space shows the current limit, permanent expansion and remaining balance. Cancel starts focused. The 32-space option is for later goods, since 14 exist today. Fruit loaf and trail nuts join the counters.
- Pick fruit to eat on the spot if full. Validate net trades and crafts, starting supplies, luggage and purchases before changing the inventory. The host validates the old capacity and looks up prices. A replay of a payment fails without charging twice. Solo 18, host 17, protocol 24.
- Inventory suite passed 289 checks including a second-process reopen, controller cancel/confirm, invalid capacity, last-stack exchanges and exact payments. Town passed 300, including preserving the original LB shortcut to a guild card. Reviewed rendered guide, expansion and counter. Tested ENet with four peers through three launches. Duplicate expansion requests by Nico’s visitor charged once. Only that guest kept the extra capacity after a host restart.

### 20 Dec 2026 • A day in the capital

- Room key holders may have one included breakfast roll per game day from 07:00 until 11:00. Both the table and Bea check the same entitlement. Late delivery honours a morning ticket, checkout and standing end it. Unused lodge seats start clean. The late shift note and the cloth remain available. Paid meals are charged on delivery.
- Fullness at 25% or less prevents sprinting on foot. At zero the player sees a three-minute warning. Expiry recovers the player at Lantern Hospital with 30% fullness, the same money and belongings. Poverty alone never triggers recovery. Rest has a separate 24-game-hour reserve and an advisory reminder after 16 hours. A 10-second sleep fully restores it without skipping anyone else's day. Time advances while that player is in the game, except during solo pause. No time is charged while disconnected.
- Schema 19, host 18, protocol 25. Needs passed all 38 cases headless and rendered, including 06:59/07:00/10:59/11:00/17:44, old records, the hunger warning and a hospital reload. Dining 74, apron 55, lodge, evening 105, economy 55, bag 289 and party-save 38 passed. Four real loopback players passed including a forced starvation test for a guest on the second restart. Test snapshots are private profiles. These timings are initial balance choices.

### 20 December • Phase 1.5 • Tide & Tea

- Juno serves the tables during harbour service. Each ticket belongs to a
  kitchen, chair and player. The host takes 6–18 Copper at handover. A
  sample remains available at the counter. Remembering the last tea does
  not fill either table. Only served people and seated regulars get dishes.
- Ask to join Lyra and Zella, or leave them to it. At a shared table, X/F
  speaks and Y/I asks for a menu. Stand to cancel a pending order for free.
  Protocol 26 carries the extra server with the other table state.
- Passed 100 dining checks including all eight aisle routes, 302 town,
  161 supper and 78 notices. Rendered a controller order at sunset and
  checked the table and till. The four-person loopback passed through host
  restarts and retained the guest's tea choice. The complete paid tea
  sequence was exercised solo. Tests used isolated profiles.

### 20 December • Phase 1.6 • Aisles, names and signs

- Reproduced the missing body on Bea at the lodge stove. Bea, Mina and
  Juno now have a solid personal space. The host checks both sides of a
  blocked route against furniture and people. Staff wait when the gap
  is too small. A rising player reserves the landing before stepping out.
  Moving the handoff inward keeps the last exit at breakfast usable.
- Pella and Toma stopped the player at the expected 0.92 m in a controlled
  run at the west side of the fountain. Rechecked Toma's departure at
  23:41. Could not reproduce the unnamed late-night overlap reliably.
  Reserve label space for the person on the talk prompt even when the
  view turns. Direction and café lettering now use the camera distance.
- All 31 scopes passed in a disposable profile, including 85 room,
  105 dining and 335 town checks. Rendered the west rim by day and night.

### 20 December • Phase 1.7 • Whistle, riding and outdoor saves

- Put the farm horses in separate bays. One permanent horse costs 8 Gold.
  Confirm the coat before buying. The whistle uses no Item Box capacity
  and stays on that character. A second player choosing the same coat
  gets an independent mount. The host validates the price and ownership.
- Call or recall with H, D-pad Left or the Item Box. On foot the horse
  follows the owner's route, checks turns, stays clear of its rider and
  waits when a path is blocked. Going indoors recalls it. Whistle tones
  differ by direction. The dismount sound is a short CC0 field recording
  credited in room_3d/audio/SOURCES.md. Reduced motion disables glints.
- Solo now resumes on safe ground on the street, checking height and
  clearance. A blocked or invalid point falls back to a safe landing.
  Market schema 20, hosted save 19, network protocol 27. Keep both ends
  on the same build. Old saves start without a paid mount.
- All 31 scopes passed, including 68 stable checks. Rendered the stable
  route and checked the sound files. Four processes rode over the bridge,
  saw the guest's following horse and recalled it. The returning guest
  kept their own whistle on a different slot after the host restarted.
- Project MCP can take longer than 125 seconds with every suite. Allow
  up to eight minutes per call locally. Leave enabled tools unchanged.

### 20 December • Phase 1.8 • Artisan Row and local window views

- Opened the lanes around Skyglass, moved the lamp and community garden clear of the walkway and replaced the scissors and music symbols with tailor and painter signs. The smith, florist, tailor and studio now have their own displays and staffed purchases instead of generic dining furniture. Dain trades practice swords, shields and skillets. The weapons are wearables awaiting combat.
- Added a view of the actual nearby street to seven interiors. The small day and night captures use the Godot town, time blending and camera parallax. Only the occupied room loads its pair. People outside are not simulated in the glass. Rebuild with tools/starfall/window_views.tscn after moving a shop. The export includes the view resources. A blocking indoor rack now fades and restores when clear. Manual outdoor zoom still stays where the player put it.
- Updated multiplayer protocol to 28. Passed artisan (149 checks including controller purchase and equip), bag (400), walks (299), town (335), garden (51), room (85), camera (45), sight (157) and the four-process party suite through reconnects and host restarts. Checked real rendered images of the shops, aisle, shield, windows and rack from multiple angles.

### 20 December • Phase 1.9 • Residents after dark

- The twelve regular walkers have staggered hours and assigned doors. Rain sends Kit to Skyglass. Lio finishes the lamps and Hal can keep fishing during a shower. A player blocking the doorstep delays a departure. People finish their conversation, appointments and table service. Mara walks in from the street and behind a new bakery curtain, keeping her street collision and leaving the middle of the landing clear. The fruit stall no longer blocks Lio’s house. Twelve neighbours can answer personal questions and suggest local places when their quest choices are clear.
- The shared host clock carries long walks home, to an invitation or to Tide & Tea when nobody is close. At 55 m the physical walker takes over at the current point, with a 72 m release distance. Kept the current segment to stop Zella and Lyra turning back into each other. A returning companion earns credit for distance actually walked together. Sleep and shelter use the existing movement packet, protocol 29. The hour, shared weather and story restore shifts on reopen. Individual errands across towns and danger remain later stages.
- At 15:01 the flower and yellow dress identify Pella. A held controller run toward her at the west rim of the fountain measured 0.931 m minimum centre spacing, above the 0.92 m collision limit. Her name was visible. The exact original overlap did not reproduce. Fixed an unrelated detour blocking the lodge exit by reserving through space at the public thresholds.
- Passed homes (63, including Otis timed while unobserved, guest wake, all 11 bedtime arrivals while Lyra stays on watch, questions and shelter), shifts (26), hearth (136), town (335), atlas (43), garden (51), supper (161), journey (21) and the four-player restart and trading suite. A guest talks to Kit indoors before the rain clears, then sees the same painter outside. Reviewed Godot captures of Lyra, Kit, Mara and the midnight square.

### 20 December • Phase 1.10 • The river crossings

- Raised Willow and Market bridges to 2.60 m, using a single grade with a softened foot and crest for the stone courses, map directions, runners, horses, walkers and arriving friends. Market has a red sun and Willow keeps its green star. Added curved canvas and velvet backs on three moored launches.
- The shared ferry goes under both bridges both ways, rings on schedule at the west bridge, and keeps one pilot and one wake as river cells load and unload. The player cannot yet book passage. Travel between destinations belongs with the Phase 2 routes.
- Sampled 9,600 positions on a full lap including the pitched lamp and canopy. Minimum headroom was 0.273 m, closest bank 2.636 m and nearest moored hull 1.602 m. Both directions on both bridges kept the lens at least 12.42 m out for a 12.5 m setting. Reviewed Godot images of each approach, stairs, crest, pilot, water and evening lamps.
- Passed water (58), stable (71), scenery (41), atlas (43), town (335), routes (50), homes (63), supper (161), garden (51), slots (38) and sight (157). Checks include the marker normals and heights along the ramps, the late-join resident pose, the real capsule above the paving and the mounted climb.

### 20 December • Phase 1.11 • Seven days in Starfall and desktop verification

- Advanced the existing project to 0.13.0, protocol 29. Updated the quick guide, project notes and the Codex tool list. Added `node tools/astra/verify.mjs` to check the trusted local registration, three named MCP tools, an offline engine lookup, a save/restart and a virtual pad. Passing a server check cannot attach tools to an existing thread opened under another folder.
- Registered the week test as suite 34. Two Godot processes use one disposable profile. The test measures a traversable gathering circuit, compresses time between stops and calls the normal meal, key, Item Box, shop and horse rules. It does not render 168 real minutes. One example starts at 5 Gold. Four daily circuits earn 1,344 Copper in seven days. Lunch and supper cost 210, six optional new 7 Silver bookings cost 420, the first Item Box upgrade costs 200 and Honey costs 800. The final 214 Copper and horse survive a reload. No coin donations, job rewards or altered starting balance were needed.
- All 34 source suites passed, including 60 checks for the week. The extracted Windows executable reached the menu and started and reloaded solo play. Checked both Mac binary slices, bundle metadata, permissions, required runtime resources and archive contents. Loaded Mac game data on Windows. Used unmodified 0.11.1 and 0.12.0 game packs to create real throwaway saves. Both new packs preserved the solo and four-player records, including an empty wallet, converted Coin once, retained a byte-identical backup and loaded a second time.

### 20 December • Phase 1.12 • Town guide and footstep audit

- Added a self-contained 14-page illustrated guide in the local build folder. Used in-game captures from disposable profiles. Checked image loading and navigation offline at desktop width and at 390 and 320 pixels.
- The extra mixer run caught a real floor detection bug. The two angled display rugs at Silk & Thimble were being measured from their own shop entrance in the lodge. Now each boot contact is tested in carpet coordinates with the full shop and display transform. A narrow height band separates the lodge floors. The six new artisan assertions cover the two mats, the angled edges and the lodge. Artisan passed 155 checks.
- Updated the sound test to open the actual luggage store at reception and exercise both public guild hinges through the entrance triggers. The day starts with a quiet upstairs room. The test now validates a clear floor under each walking sample and the selected sound at every foot contact. Moved the stone sample off a resident's walking line. All four footstep surfaces and the weather recording passed at real speed.

### 20 December • Phase 1.13 • Verified local 0.13.0 packages

- Four separate real-time mixer runs passed for contacts and weather, interactions, town life and music. The music run includes eight locations or times of day and needs longer than 5,000 frames at 60 fps. Checked the two orchard bird mixes and the transition indoors.
- Rebuilt from the same source as checkpoint 12 after the carpet correction. The Windows x64 executable and Mac game data running in Windows Godot passed menu, fresh play and reload. Repeated the earlier 0.12.0 and 0.11.1 migrations with both final data packs. The launchers and every test used disposable profiles. Kept the original player files separate.
- Four actual ENet processes on the same Windows host used the two exported game packs. Verified rejection of invalid and fifth connections, recovery after a trade disconnect, guest replacement, a host restart with the other pack, four saved horses, private letters, public town changes, rain, duplicate identity rejection and a new morning. The Mac app contains both Intel and Apple Silicon binaries. Native macOS launch, Gatekeeper, internet play between physical PCs and subjective feel on a physical controller remain unverified. Windows is unsigned. The Mac package uses ad-hoc signing without notarization.
- Use the files in `build/`. The checked second copy is `D:\Programs\Starfall Backups\Starfall-0.13.0-Verified-20261220`. The earlier Release folder preserves the pre-audio test build. This is a local backup on the same drive. No public upload.

| File | SHA-256 |
| --- | --- |
| Starfall-0.13.0-Windows-x64.zip | `88debc92bb8254571b2f15d21976e60c9662d2d811734fb81e74fabde5647077` |
| Starfall-0.13.0-macOS-Universal.zip | `6bdae9379983a59c487beb10e6e80eb582f56ec36cae3f76a8e5256b8d651e49` |
| Starfall-0.13.0-Town-guide.html | `275649024a834f18c725387828729458f7aae3c3b75fad07876ba0b5cfe88a8a` |

Final connection check from the Starfall folder passed. `node tools/astra/verify.mjs --all` verified the registered MCP server, queried the local Godot 4.7.2 reference, completed all 34 suites (including 155 Artisan Row checks, 60 week checks and 38 slot checks), then ran the virtual controller route. For the next chat use the Starfall project in Codex. The older Oracle inc chat can reach the same server through this command.

### 20 December • Phase 2.1 • Over North Bridge to Suncrest

#### The first road

- Started the Linux Cloud branch `phase2/suncrest-road` from GitHub master at `1c3568fbfd196e545546ffad121ef448c3aa6651`. The setup checkout at `eeb7c31` had the same game. Fetching the newer revision brought in the four reference files. Used the [planning index](reference/README.md), especially atlas pages 3, 4, 11 and 15, the maps, the illustrated capital guide and the Town 1 playtest preferences. The reference files stay intact.
- The **0.14.0 source playtest** keeps the Godot 4.7.2 project, title screen, two origins, lodge and the 300 × 210 m capital. Cross the former gap at (36, −90) beyond the guild. Market and Willow still serve the ferry and Windmill Farm stays in town. Updated the old closure notices and conversations. The watch lamp remains a separate job. Travel costs nothing.
- The 18 m stone span leads to a 66 m wide valley. The cart tracks pass Sheep Gate at 70 m, fork at 155 m and meet at the trough at 250 m. Go east for the parked cart or west for the pond and bench. The last climb through wheat ends in a timber village with striped stalls, a communal bread oven and turning white sails. Bess is the miller. Kip is reserved for the shepherd. This first visit stays outdoors.
- Bess remembers the bread choice separately from the flour. The addressed sack follows the honey roll precedent so a full Item Box cannot strand the courier. It cannot be sold or traded. A suggested return pin can be cleared. Rooms, luggage and the existing guild directions remain available at reception. The innkeeper checks the parcel and wallet together before paying **1 Gold once per traveller**. A wallet at its limit keeps the sack. The previous objective comes back after payment.

#### Navigation, scenery and saves

- `room_3d/suncrest_route.gd` holds the survey and 18 m rise. The route clock measures distance along the grade. The same path drives the surface mask, terrain, map, signs and tests. A separate narrow route grid builds on demand and joins the capital at the bridge. The compass now measures short sections along the grade so a staircase of one-metre grid steps no longer inflates the 360 m trip to about 378 m. The collision-checked path still guides the feet.
- The wide map shows both settlements and both lanes. Try **View / M** then **LB / −**. The eight new places can also be selected from the list. The margin labels measure road distance from North Bridge. The list gives direct distance from the player.
- Keep solid obstacles and ground available to the host independently of scenery. Reuse the existing 32 m scenery cells and view limits. A small skyline model follows the bearings of the actual roofs and mill. It gives way to the full village nearby. The first captures caught a sign in the way of the camera, overlapping map labels and sails cropped at default pitch. Corrected all three. On Low, a second check at walking zoom found the simple tower still showing between the stalls. Kept the door and window openings in the distant mesh and switched to the full mill at the same fog threshold as the cottages. The new entry test failed before this change and passed after it. Assisted eases the view up on approach without changing the requested zoom or angles. Manual and Reduce motion skip the adjustment. Reduce motion also stops the sails.
- The first Linux run exposed compact window issues with wider fallback fonts. Fixed HUD sizing, the title warning and controller focus. The Node checks now use isolated Linux or Windows profiles and accept `GODOT_BIN`. They allow five minutes per normal process, ten per long walk and eight per network run.
- Solo story **20 → 21**, hosted save **19 → 20**, party protocol **29 → 30**. Existing saves gain an unclaimed order. The host checks the speaker and distance before changing the individual record. The shared lamp and weather never carry another player’s flour, pin or payment. Keep matching clients and back up the entire player directory before upgrading a real save. Older builds cannot reopen upgraded saves. See [HANDOFF.md](../HANDOFF.md) for side-by-side testing.

#### Cloud checks

Game source at `0aef2dcb2c166205cd2b5050ca65717e007f5271`. The capture-only follow-up `9de5586` expires messages between staged locations. Linux Godot `4.7.2.stable.official.ed1daf0bf` with disposable profiles. [Reproduction commands](../tools/astra/README.md#portable-checks).

- A fresh Git archive imported without errors. `node tools/astra/check.mjs all` passed **35 suites** in 8 min 29 s while other Cloud checks ran. The original `journey_check` passed 21 checks before and after. The new `suncrest` suite passed 112 across two processes. The map passed 56, stable 77, scenery 65, camera 45, sight 157, saves 40, slots 38, evening 105, town 337 and bag 400.
- The main survey measures **360.08 m** to the oven square. The route clock estimates 135.88 s walking and 48.99 s running. Actual scripted walk input from the notice to speaking range measured **361.87 m in 136.22 simulated seconds**. The traveller came from the lodge past the guild, took the cart lane up and returned via Quiet Bank. A second Godot process resumed in slot 2 on the bank and walked 354.95 m to reception in 8,052 physics ticks. Slot 1 stayed untouched. Checked empty wallet, twelve full stacks, equipment, luggage, key, horse, unfinished job, lamp, rejecting malformed progress, full wallet and replay after reload.
- Before loading the road art, 174 capsule sweeps checked the centre and shoulders both ways, plus separate tests for the railings, water and oven. The atlas checked 4,056 capsule sweeps for 34 destinations and all 561 distinct pairs. With a virtual pad, Honey rode up the cart lane in 1,485 ticks and back by the pond in 1,509. After a whistle on the hillside, Bramble followed the walking player to the trough.
- `python3 -B tools/starfall/test_source_upgrade.py` used the original 0.13.0 writer from `1c3568f` and the staged 0.14.0 runtime. Passed menu, new game, resume, solo and four hosted records, original backups and a second load. This also checks the runtime can start without development scenes.
- `node room_3d/party_check.mjs --suncrest` passed with four independent ENet processes on Cloud loopback. The host set starting positions in the capital, at the oven, beside the pond and at the bridge. The clients exercised movement, the lamp, rain, remote collision and conversations. The courier reconnected on the hillside, then returned as player 4 instead of player 2 after a host restart. The host verified the full box, horse, slice, sack and single payment, including stale answers away from the desk and duplicate answers at reception.
- The regular `node room_3d/party_check.mjs` regression also passed. It covers invalid and fifth connections, trade interruption, duplicate visitor rejection, renamed visitors, four individually purchased horses, saved weather, the shared tablecloth, private records and morning recovery. The split group took 1 min 21 s and the standard scenario took 3 min 35 s.
- Real-time `audio_check.tscn` runs used `--headless --max-fps 60 --quit-after 16000` with a 300 s timeout. The default passed 53 contact and weather checks, including water by the bench and fire by the oven. `--interactions` passed 21, `--town-life` 20 and `--music` 35. The mixer produced non-silent recordings. Listening on the intended speakers remains a playtest task.
- Three Godot rendering runs produced 36 PNGs at 1152 × 648 with Mesa llvmpipe, OpenGL Compatibility. `suncrest_check.tscn -- --capture` makes 15 views, adding `--hud` makes 11 navigation and dialogue views and adding `--evening` instead makes 10 Low views of the first forecast. Each option runs separately and stages the camera at known points. Reviewed the bridge framing, fork, return signs, wheat, village entrance, oven, light and rain. The virtual display warned that changing V-Sync was unsupported. The private offline tour contains those original PNGs and a local index. Verified each image against its captured bytes and tested the navigation logic.

Settled scenery from `scenery_bench.tscn`. The catalogue has 2,181 instances and 64 detail groups. These counts measure active content. Performance on the target GPU still needs a PC test.

| Location | Instances, Low / Medium / High | Detail groups, Low / Medium / High |
| --- | --- | --- |
| Market | 236 / 536 / 1,448 | 29 / 43 / 53 |
| North Bridge | 391 / 598 / 1,614 | 13 / 20 / 55 |
| Fork | 470 / 600 / 1,383 | 7 / 9 / 29 |
| Suncrest Oven | 539 / 555 / 849 | 9 / 10 / 14 |

The full village stayed unloaded at the bridge even on High. The harbour boats stayed unloaded at the oven. A rapid return released village detail.

#### PC handoff

The branch is the development checkpoint. The separate private Cloud source ZIP uses `tools/starfall/build_desktop.py`’s `stage_game`, plus the audio credits and a short start guide. It contains 231 files. Verified the archive and extracted bytes, imported the extracted project in a new profile and passed menu, solo and resume. In a second extraction, added only the four route harness files and repeated all 112 checks through the bank save and the final handoff at the inn. The ZIP contains no player data, executable or development tests. Its SHA-256 is `211e785b14f9eff1009c3c212d9a7fbcf35511d0c9078f4437b3ae7e46f80701`.

Use Godot 4.7.2 and the [first walk instructions](../HANDOFF.md#first-walk-to-suncrest). Check a physical controller, close camera, readability at the fork, sound balance, target PC frame pacing and two computers on a trusted network. No Windows or macOS export or public release was made. The other six settlements, passenger routes, combat and dungeons remain future work.

<a id="north-bridge-playtest"></a>

### 20 December • Phase 3.1 • North Bridge training

#### A free place to try the four loaners

The private **0.15.0** playtest on `phase3/combat-survival` starts with the owner's approved [Studio v3](../tools/attack_studio_v3/README.md) at `8fd8bb10e936313c2e85ae899ceb35424273b9fb`, a direct child of Suncrest `310f91fc9fe5eff620f227b4d97288d01b8d2507`. The first kit landed in `ffcf86f`. The split-party and save checks followed in `71026a3`. Then `888e274` corrected shield contact, replacement controllers, desk keys and input ordering. The controller route and timed restart tests landed in `c7ab775`. The game in both ZIPs is **`213ea33ac24734f3c151a184d5a196416b86ccd1`**. The [five-minute guide](STARFALL_COMBAT_PLAYTEST.md) includes controls, the walk and save precautions.

- Follow the sign on the left past the repaired North Bridge. The alternative **Start / F2 → Visit North Bridge training yard** travels to the same meadow and saves the position. It respects doors, horses, conversations, trades, checkout and the return walk with flour. Initial controller testing found that jumping out of a new bedroom could leave the key behind its own locked door. Take the owned desk key along before leaving. The original door now reopens and stays locked after checkout.
- The yard uses the road's ground, surface mask, minimap and streamed scenery. Solid obstacles stay present on a distant host. Old saves inside a new prop can recover beside it. Two straw targets show damage. The Tidekeeper braces, warns, commits to one to three cuts and offers an opening. The red and blue shields use the same directional rule. Poise recovers, and X resets shared practice. Friends, horses and residents cannot be hit. The town and both lanes to Suncrest stay peaceful.
- D-pad Up selects Cinderbell and toggles the shield. Right selects Willowbank and switches carry. Down selects Nightfall. The yard uses the existing walking dead zones without the D-pad steps. D-pad Left still whistles. A replacement pad could select a weapon but moved 0 m in the first test. Movement, sprint, map and camera now work on a nonzero device ID. The repeat measured 1.67 m in the sprint sample. Menu, focus, device and kit changes interrupt actions. Held triggers must return to neutral.
- A straight approach from the register hid the ready blade behind the hood. Rendered comparisons at the white line led to a 1.17 m shoulder offset and up to 7° of lift for Assisted with a sword. The camera does not rotate left or right on its own. The tip now projects 8.7% of the screen width to the right of the hood's centre at the standard close view. Manual and reduced motion keep the centred view. Stop and turn the right stick for a full side view.
- Solo story **21** and hosted save **20** stay compatible. Gear on loan, live inputs, hits, projectiles and poise stay out of both saves. The bow preference lives in the device's `starfall_view.cfg`. Accessories and rain gear return after practice. The private bundles use their own player folder. A Git checkout still uses `Oracle Inc`.

#### From the reference to the living traveller

- The main scene remains `room_3d/room.tscn`. The approved curves drive the existing model's sockets and blend with footsteps. The performer, trails, shield and hit sweeps follow the moving actor. The queue joins at frames 51 and 87 with separate ready frames 92, 123 and 164. Active blade sweeps run on frames 35–46, 72–82 and 114–124. Each target can be hit once per cut. At authored poses 40, 76 and 117 the leading edge alignment measured 0.999, 0.998 and 0.978. The tip descended 1.656 m in the chop sample.
- A held front shield intercepts a sweep at its moving face. The contact plane arrests the attacker's wrist and redirects the blade. Sparks, kick, overhead lift and metal sound use resolved contact. A lowered shield or an exposed side admits damage. Arrow flight starts at the string, includes gravity and checks scenery. The free palm forms the circle ahead of the steady staff. The bolt leaves its centre. Aim assist has a limited cone. Off-target shots can miss.
- From `tools/attack_studio_v3`, `python3 -B make_sound.py` generated ten PCM banks using NumPy. `godot --headless --path Studio -- --verify` passed **15,177 assertions**. The offline [audio bake](../tools/attack_studio_v3/README.md#game-audio) separates scheduled impacts so misses stay quiet. A clean rebuild reproduced all 15 stereo 48 kHz game resources byte for byte. No Studio project or sound generator ships in the game.

#### Authority and timing

- Party protocol **31** requires matching builds. The host resolves requests from the assigned player, computes contact and sends impacts. Ordered training snapshots are separate from movement. All four kits plus the partner take 672 bytes of snapshot payload before transport headers. Old steering samples cannot replace more recent trigger requests. Movement expires after 0.30 s. Held actions expire after 1 s of silence so a short hitch need not cancel a guard or charge.
- A busy Cloud rerun exposed a timing assumption in the existing town restart check. After the host reopened, two cold client launches could consume the guest's 20 s lavender wait. The timed rerun read 20,000 ms on disk and took 14.16 s from host ready to guest return. The test now opens the two clients' menus while the host is closed and admits them in the same swapped order. It checks the timer on disk and requires positive time on the named item after reconnecting. The game timer is unchanged. At the final checkpoint the process read 20,000 ms saved, 19,434 ms on return and 0.61 s from host ready to the guest.

#### Verification in Linux Cloud

All profiles were disposable. Engine `4.7.2.stable.official.ed1daf0bf`. See [portable commands](../tools/astra/README.md#portable-checks) and [build instructions](../HANDOFF.md#commands).

- Clean Git archive import and `node tools/astra/check.mjs all` passed **36 suites** in 9 min 40 s while the other package and peer checks ran. These include combat 197, Suncrest 112, journey 21, camera 45, map 56, stable 77, scenery 65, party saves 40, slots 38, bag 400 and town 337. Combat includes the three recoveries, moving grip, both shields, side and rear exposure, ranged collision, recharging, defeat, recovery, switches, menu isolation, reconnect, all six appearances, rain, an empty wallet, a full box and a second process.
- `python3 -B tools/starfall/test_source_upgrade.py` read solo and four hosted records written by the original 0.13.0 and 0.14.0 sources. Backups and the second load passed. The road test also ran against the extracted Windows pack. The 360.08 m survey stayed intact. From the notice to Bess the walk measured 361.87 m in 136.22 simulated seconds. After the restart at Quiet Bank, the return covered 354.95 m in 8,052 ticks. Payment survived reload and a duplicate was refused.
- `node room_3d/party_check.mjs --combat` and the extracted `--combat-pack` run exercised four separate Godot processes over ENet loopback. The host started indoors. Checked a late join during casting, the split party, both guards, shots through friends, disconnect during guard, clean rejoin, stale commands, a simulated input gap, prolonged loss and all four kits together. Opening one bag cancelled only that player's charge. `--suncrest` repeated the road split, rain, lamp, reconnect and one saved payment. The regular party run covered private bags and trade, invalid, duplicate and fifth arrivals, switched slots, horses, hospital, supper and the next morning.
- A real-time `combat_check.tscn -- --mix` recorded nonzero SFX peaks of 3,934 for sword and wood, 3,895 for guard and rebound, 7,018 for bow and 3,677 for staff. A separate run against the Windows pack measured 5,515, 5,118, 7,018 and 3,677. The sample window varies with the audio buffer. Held hum, release and mute passed in both. Check balance on speakers.
- The gallery contains **24 original 1600 × 900 views** rendered with OpenGL Compatibility on Mesa llvmpipe. Twenty show the live fixture including staged side angles. Four come from the extracted Windows game data, using the normal controller camera from the title to the white mark. The virtual display warned that V-Sync could not be changed. The 25.5 s movie uses the same weapons during integration, staged viewpoints and nine live contacts. The fixed 60 Hz timeline is independent of rendering speed. The MP4 trims the harness startup and shutdown and raises only the clip's audio level. Later fixes to key pickup, controller IDs, network ordering and the Assisted sword view are covered by the final game tests.

#### Private playtest files

The [private builder](../tools/starfall/build_playtest.py) used the verified official 4.7.2 standard templates. The Windows ZIP contains the unsigned x64 player, game pack, instructions and notices. The source ZIP has 260 runtime files plus the launcher, guide and notices. The licence and asset inventory checks found no development tests, nested project, private configuration or player records. All 11 non-resource PE sections matched the official Windows release template. The icon and version are in the resource section. After extraction, all 260 runtime files matched the staging tree, including the dedicated test profile setting.

Both downloads passed menu, new solo and resume. Each also passed **197 combat assertions** and a separate **13 checks** using [only simulated controller inputs](../tools/starfall/controller_start.gd) from the actual title. This used controller ID 1, travelled from the register, hit the red target with bow and staff, walked to the white mark, connected three taps and restored the preferred bow carry through Continue. A separate [windowed keyboard and mouse test](../tools/starfall/pointer_start.gd) ran 14 checks per download. Esc unlocked the mouse. One click recaptured it without firing. Aim, charge, one release, guard, map and Item Box clicks passed.

The Windows pack ran on Linux with the matching engine and also passed startup and saves with the native Linux release template. The playtest created no legacy profile in its disposable home. Both linked ZIPs were reopened, checked against the staged game and tested again.

| Private Cloud download | SHA-256 |
| --- | --- |
| `Starfall-Combat-Windows-x64.zip` | `26605a66c2460bd5b652e227efc052ea71769b0b2e04723acb617fff9b80562c` |
| `Starfall-Combat-source.zip` | `ea89d56df7afa093e27aff5ec86715380d29957fbfe0caf87776d2649bd75c47` |

Launching the EXE and CMD on Windows, using a physical controller, judging speakers and target GPU performance and playing across two machines on a trusted network remain PC checks. Keep the two earlier branches intact. No releases or merges. Further survival systems, monsters and story work await a separate decision.

## 21 December 2026 · 0.15.1 · Controller review and first visits

Local game checkpoint `f749d69` follows `d044fb6`. All party members
need protocol 32. Phase 4 remains on hold for a physical controller review.

### Starting, exploring and practising

- **New Game** opens the character creator before the register. Backing
  out of either screen leaves the slots alone. Only a confirmed origin
  or **Decide later** creates a journey. Co-op appearance and existing
  solo travellers can still be edited separately. The seven requested
  solo slots and recovery copies were archived outside the repository.
  The other profile data stayed in place.
- A fresh morning starts at 07:00. A gold key stand marks the guest key.
  Pick it up and ask for breakfast before 11:00. Check out downstairs
  or return the key at the exit. The direct training shortcut warns when
  it will end the first stay. An unused paid reservation stays yours.
- Shells lie along the water. The lookout has a clear view. Sitting
  points the camera forward once and manual look takes priority. Zella
  walks home in the rain. Trees leave the practice area clear.
- Controller attacks track a visible practice target while strafing.
  The camera keeps its zoom and pitch. Turn away for a free shot.
  Gold brackets identify the target and mint indicates a raised guard.
  Range and obstruction checks still apply. Friends and bystanders are
  safe. See the [controller guide](STARFALL_COMBAT_PLAYTEST.md).

### Performance and verification

On the development PC the first visit to the yard was much slower than
the next. Preparing the partner, effects, walk grid and outdoor materials
earlier and splitting scenery jobs cut the median first-visit peak from
127.8 ms to 12.9 ms across three fresh launches per build. That costs
about 0.9 seconds at load. On the paced morning trip the number of frames
over 25 ms fell from 13 to 2. A short hitch can still occur at the first
door or equipment change. The [first-visit measurements](performance/2026-12-21-first-visit.md)
include timings, outliers and the exact test conditions. The optional
local CSV recorder writes on quit. Normal launches leave it off.
Godot treated the two timing tables as translations on import. The
performance directory now has its own `.gdignore` to keep measurement
files out of the game.

- Godot 4.7.2 passed all 36 suites, including 223 combat and 50 slot
  checks. Simulated controller navigation, mouse capture, keyboard,
  doors and the market route passed. Seven cancelled starts left zero
  saves. The next explicit start created slot one.
- Four local peers passed combat, Suncrest and town tests, including
  a late join during casting, lost input, disconnect while guarding,
  rejoin, host restart and inventory recovery. A full training update
  measured 692 bytes with all four kits in use.
- The two private downloads passed combat and controller checks after
  extraction. The Windows executable passed menu, solo and resume.
  Windows and Mac game data also played together in Windows Godot.
  Archived 0.11.1, 0.12.0 and 0.13.0 desktop saves and 0.13.0, 0.14.0
  and 0.15.0 source saves passed solo and four-resident recovery,
  backup and second load checks in disposable profiles.
- Still to try on hardware are actual controller feel, native macOS
  launch and a session across separate PCs. No public release.

| Local package | SHA-256 |
| --- | --- |
| `Starfall-0.15.1-Windows-x64.zip` | `9e3a5ce5171e72a0657fe6a71f4b4727d546b3ddd3a5886778efc4f1fb59c6fd` |
| `Starfall-0.15.1-macOS-Universal.zip` | `a690946afe8382ae4b00c0468e6b2e51e43387e04910a6b1a3e31d7b11a22de6` |
| `Starfall-Combat-Windows-x64.zip` | `1682dc02e381d948c4f6d465e7c914e75af53f8529fbe26fee83a0cd82d08d43` |
| `Starfall-Combat-source.zip` | `d4d47c663a305d1c8cb67de55a1f70b93a8371fde0181b07806c38a11a50724c` |

## 21 December 2026 · 0.16.0 · The Northern Road

### From the training yard to the first two habitats

The owner asked for a test run before moving to Phase 4 and will play
later. On 0.15.1 (`8d054a4`) controller events took a new traveller from
the title to the training yard. I checked the bow, spell, three sword hits,
the two carries and a restart with Continue. The existing local backup is
the rollback point. All development checks used separate profiles.

- **`1e44e85`** adds Bellhorn Glade beyond Sheep Gate and Ember Camp
  off Cart Lane. Each group has three original creatures. Both routes
  to Suncrest and both marked approaches are safe. The map, minimap and
  trail signs show how to find the clearings. No mission starts a spawn.
- Bellhorns graze near berries and defend their nest. Each can shed a
  Moonbell once per day while active. Goblins patrol the camp and warn
  intruders. A red arc commits the attack direction so a sidestep works.
  A frontal shield block protects Poise. Empty Poise returns a traveller
  to a separate landing for their party slot, keeping their possessions.
- The first controller test exposed a staff shot aimed at a moving
  creature's previous position. Assisted shots now lead only the current
  movement leg before release. The projectile still has to land.
- A hit increases local alert for 105 game minutes. Defeated members
  become eligible to return after four hours in the glade or five at
  camp, staggered by at least 75 game minutes. Returns wait until the
  site has been left alone. Group losses persist for future use.
- The host owns perception, damage and each pickup. X / F picks up one
  find for the first eligible player. A full Item Box leaves it on the
  ground. Existing markets pay 19 Copper per Moonbell or 34 per badge.
  Field kits use the yard controls and cost nothing. On-foot visitors
  can borrow them at each entrance.
- Older profiles start with undisturbed groups. Story 23, hosted 22 and
  party protocol 33 store habitat state once per world. In early checks
  a save far away could reset a sleeping route's departure time. Both
  groups now agree with uninterrupted travel after a reload.
- **`221a2a5`** retains vector chart detail, batches foliage, prepares both
  walking grids at startup and primes the trail marker. The full pad walk
  recorded four frames above 25 ms, all at startup or menu transitions.
  [Timings and limitations](performance/2026-12-21-habitats.md)

### Verification and handoff

- Godot 4.7.2, full import, main-scene boot and all 38 checks. The
  controller route in both extracted data packs walked from the yard
  to the glade, on to the camp and back. The gameplay clip was recorded
  in Godot with staged starting positions and normal play between cuts.
- Four independent ENet peers on this PC. Separate yard, road and
  habitat runs, including a host indoors, late join, simultaneous claims,
  disconnected visitors, rescue, host restart and reordered slots.
  The mixed-pack runs switched from Windows to Mac game data on restart.
- Verified 0.13.0, 0.14.0, 0.15.0 and 0.15.1 writers with generated
  solo and four-player saves. The previous Windows ZIP also wrote
  saves for each desktop pack to upgrade, back up and load again.
- Local builds for review. The Windows executable was launched here.
  The Mac structure and both architectures were checked and its game
  data ran in Windows Godot. Native Mac launch, human controller feel
  and co-op across two PCs remain untested. The macOS app is ad-hoc
  signed without notarization. No publishing or invitations.
- Leave the resident travel phase for the owner's review. Later guild
  processing, witnesses, long-term injuries and dungeons remain in the
  [plan](STARFALL_RELEASE_PLAN.md).

| Local package | SHA-256 |
| --- | --- |
| `Starfall-0.16.0-Windows-x64.zip` | `e3f7760f8c42a14887622785c940f2da3e742b50b9cb4260f121728155b602c0` |
| `Starfall-0.16.0-macOS-Universal.zip` | `16762419bca9277af71dab970a328d660b1d25c1d0e4616ce91416857ff44ca3` |

## 21 December 2026 · 0.16.1 · Highroads

The owner asked for a longer journey, wider countryside and clear routes
past the goblins. The original Phase 4 build is preserved at
[604e2af](https://github.com/Rafiur9Rahman/Starfall/commit/604e2afc60c0af9cd49a63687765a91f21be58b5).
This pass connects all eight settlements in the first region. The
[road guide](STARFALL_HIGHROADS.md) lists distances and landmarks.

### What changed

- **Starfall and Suncrest.** The capital extends 72 m south through
  Larkspur Gardens to South Quay. The Suncrest valley is 210 m wide.
  North Bridge to the village oven grew from about 360 m to 1,080 m.
  The village has 24 homes, an orchard, Millers’ Market and new streets.
  Bess and the returning flour delivery still work.
- **Safe travel.** The main northern road is 8.4 m across. The pond and
  cart routes are both paved. Ember Camp moved east of Cart Lane and
  Bellhorn Glade moved west. Each of eight marked dirt paths gives a
  warning and space to equip before the defended ground. Four herds and
  four camps hold up to 24 creatures in all. Each group remembers its
  own patrols, damage, losses, recovery and finds.
- **Outer roads.** Ten more paved routes cover 9.23 km, including two
  island causeways. The regional survey spans 2,256 × 2,472 m including
  water. Six new destinations have distinct gates, streets, squares,
  landmarks, markets and seats. Their buildings are exteriors. No new
  guild services, shopkeepers, resident travel or coach routes in this pass.
- **Finding the way.** The world map groups towns, wild areas and rest
  stops in pages of eight. Horizontal D-pad inputs turn whole pages.
  Zooming keeps the selected destination. The labels leave room for
  all eight danger symbols. Six of the roadside benches have pickable
  fruit and two sit high on the mountain passes.
- **Performance.** A baked elevation survey, road image and chart keep
  the roads, collision and navigation in agreement. Local terrain uses
  48 m tiles. Graphics stream in 32 m cells while the host retains the
  geometry needed by distant players. Shared flower and clearing meshes
  reduced the measured cost of entering the forest. See the
  [frame timings and limits](performance/2026-12-21-highroads.md).
- **Compatibility.** Solo schema 24, hosted schema 23, network protocol 34.
  Old village positions and the original habitats move with the layout.
  Existing visitors keep their inventories, private progress and finds.
  Keep all players on 0.16.1 together and preserve prior profile backups.

### Verification

- Godot 4.7.2 passed 39 suites, including 99 atlas checks, 132 highroad
  checks and a sweep of all destination pairs. The project and 3D scene
  checks found no issues. All 23 shaders compiled.
- 12,435 road stretches and 900 seeded wilderness pins passed. Controller
  inputs covered 10.62 km on foot and 10.64 km by horse across two trips
  per mode. Supplies were replenished between legs. The continuous sprint
  from North Bridge to Bess took 146.32 seconds in-game with no encounter.
- Four local ENet processes covered combat, the road, habitats and the
  regular co-op world. A shutdown interrupted the added distant-town
  restart check. A complete rerun passed with players in Mossbell,
  Suncrest, Cairnwatch and Driftlight. On restart the courier took a
  different network slot. The other three returned to their positions
  and the delivery paid once.
- Verified upgrades from source versions 0.13.0, 0.14.0, 0.15.0,
  0.15.1 and 0.16.0. Both desktop data packs also loaded actual saves
  generated by Windows releases 0.11.1, 0.12.0, 0.13.0, 0.15.1 and
  0.16.0. Tests used isolated profiles and checked backups and second loads.
- Ran the Windows executable. Checked the universal macOS package structure,
  architectures and game data. Both packs joined the same sessions under
  Windows Godot. Native macOS, two physical machines and the owner's
  controller feel remain for a human playtest. The Windows ZIP is unsigned
  and the macOS app uses ad-hoc signing without notarization.

| Local package | SHA-256 |
| --- | --- |
| `Starfall-0.16.1-Windows-x64.zip` | `506dbc63070ba9f6fac738c80f31c6e623cb78126ed4f4c85a8e83a50a2fecdb` |
| `Starfall-0.16.1-macOS-Universal.zip` | `2d057310d707dc9728f1b9a1671ff08a7a5d4b1badadbbf1bf9cb06ea2033b1e` |

## 21 December 2026 · 0.17.0 · Living World

Private Phase 5 review on `phase5/living-world`, based on tested Highroads
`e5b1da907306b801770ab171b4714d9c6bc033d6`. Linux Cloud, Godot 4.7.2.
The owner authorised development after the automated run. Personal pad
review remains open. See [the route and design notes](STARFALL_LIVING_WORLD.md)
and [four-observer results](performance/2026-12-21-living-world.md).

### Regional schedules

- Kept one continuous 2,256 × 2,472 m survey and the original capital
  shifts. Reused Rue's existing character for the round trip. Seventeen
  named schedules share measurements at doors, road junctions, town
  gates and guest beds. Workers have their own departure times, pay,
  purses, tools, friends and places to sleep. Bess remains the miller
  and Kip the shepherd.
- Paz walks to the lay-by, drives north and can carry Rue home after the
  letters arrive. Board in time, reserve supper and rent and pay once on
  departure. The team stays in Suncrest after a wet cancellation. An
  ordinary seven-letter run included three rides and two walks to save
  money. Rain, rest or a conversation can change the next departure.
- The first Forest Pass repair holds Bryn until 11:30. The closed counter
  means lodging before three skillets reach Mossbell. Ena's wheat feeds
  Una's shift kitchen. Tess crosses two roads and midnight to supply
  Corin. Lark and Elsie arrange the Star Pier awning. If one arrives
  too late, the lanterns stay down. Nima carries charts from the island
  to the observatory. The Road book has eight pages and sixteen pins.
- Compared all 56 ordered town pairs with an independent all-pairs
  shortest-distance calculation on the ground samples. All 672 open
  and single-link-closure cases connected correctly, including the
  gate walks. 100 became longer. The largest detour added 2,498.4 m.
  The planner needed 96 origin trees for all cases.
- Life on the road uses a shared survey per direction and a scheduled
  queue of stage changes and spatial updates. A single actor wakes at
  55 m from any observer, returns to timed travel beyond 72 m from
  everyone, and draws only within each viewer's configured range.
  A rider and the driver share a road position even after yielding.

### One world, several friendships

- Applied *Save Me a Seat* 04B to real co-op identities. The wax seal,
  wages, stock and pier fitting are public. Appointments, a remembered
  crust or middle, walks, a rescue and a private confidence belong to
  the person involved. A repeated line earns nothing. An accepted
  36 m walk crossing midnight counts once. A guest who disconnected
  before lunch can still keep a place on a later day.
- Sight, facing, walls, rain and previous introductions affect the
  honesty tray. Kip can tell Senn at lunch even if the visitor left.
  A face does not disclose a name. Repayment works once. There are
  no fines. The bell keeper's health depends on a real hostile herd
  off the stones. Aid, a search party or a second observed strike can
  change the outcome. Orla returns and rests before covering a loss.
- Story 25 stores personal records and the solo traveller ledger.
  Hosted 24 keeps one ledger outside the player records. Protocol 36
  sends nearby poses, public results and separate private responses.
  Invalid or mismatched trips cannot overwrite a valid checkpoint.

### Problems found while playing

- Moved the parked carriage into the lay-by after a bridge shoulder
  sweep failed. Kept the driver and passenger on the same turn pivot.
  Corrected a float dock code and bounded visible client catch-up.
  The Compatibility renderer needed material opacity for the walkers'
  fade. Readbacks at three opacities confirmed the change in pixels.
- The marked oven approach exposed overlapping interaction ranges.
  Rue stepped around the waiting player to 1.83 m away, nearer than Bess
  but outside the old 1.7 m chat radius. The oven now shares a counter
  radius. A flour conversation already in progress stays with Bess.
- An autosave could fall between advancing the world clock and advancing
  the street. A checkpoint on the exact lunch frame could omit Kip's
  report while restoring the public wage. Settling that interval once
  before writing fixes the report and preserves collision delays.
  The focused regression covers the following normal tick and reload.
- Following day four’s grain past the first junction uncovered an
  unnecessary reversal. At Crownmere the remaining repairs were short
  enough to wait, so Ena walked all the way back to Suncrest. A saved
  diversion now carries through the break while the repair still matters.
  At 20 Hz the physical walk from work to Una measured 1,034.8 m on day
  one and 3,313.4 m on the diversion. The longest step on the latter was
  0.152 m. Both the uninterrupted and restored timetables took Kingsway,
  High Pass and Copper Ascent, paid once and supplied four loaves.
- Replayed from the first morning after a fresh day-four test. Ena used
  to miss the whole shift whenever she slept past her usual waking hour,
  even with time to reach the kitchen road. The next shift now accounts
  for seven hours of sleep, the return walk in reverse and preparation.
  With seed 713 she reached work on day two, rested on day three and
  followed the diversion on day four. The physical test now starts with
  the whole earlier timetable and checks the change in wages.
- A shot from the bread table showed the recipe but missed the departing
  coach. The controller route now walks to the stile, turns with the
  right stick and zooms with RB to keep a tree clear. It checks the
  driver is in the camera view both before and after charging the fare.
- The first combat party run assumed it would still be raining when
  the fourth player entered the yard. A clock probe showed the 20:45
  shower already turns cloudy at about 107 seconds. On this CPU the
  regroup took about 125 seconds. Kept the rain assertions, used two
  consecutive shower periods in the fixture, and then advanced the host
  to a known clear spell. All four processes now have to report the same
  seed, dry sky and dry street before closing. The game forecast is unchanged.

### Checking the larger region

- The [offline atlas builder](../tools/starfall/living_atlas/build.mjs)
  starts a fresh game in a disposable profile. It records five days
  with seed 713 from the real host timetable at five-minute intervals.
  The output keeps the game's map, all 672 trip comparisons and 1,356
  samples of 17 people in one HTML file. No interpolated positions,
  player intervention or physical collisions in this recording.
  Checked the eight shortcuts, time and resident controls, route reversal,
  all 672 combinations and narrow layout in offline Chromium. Rebuild
  with the [portable checks](../tools/astra/README.md#living-world-checks).
- The expanded `ledger` check compares a continuous timetable with
  irregular gaps, changing observer cells and many reloads at the same
  seed. Six forecasts over 32 days each produced 31,382 transitions
  in each run. Across 1,125 full-precision JSON reloads, all 29,376
  sampled positions matched with zero measured drift. The jobs, choices,
  money, pay counts, tickets, stock, help and appointments also agreed.
  This deliberately leaves movement sweeps to the separate traffic,
  regional and four-process tests. It runs alongside the scan of 16
  days of individual schedule boundaries and both damaged-save checks.

### 21 December · A fifth day on the coast

- The first survey passed the routing checks but the recorded residents
  used ten of the eleven links. Pier Walk had no traveller to follow.
  In `b6b0302` the causeway lamp crew joins the rotation on day five.
  It closes the freight lane from 08:00 to 18:00. The gate notices at
  South Quay and Driftlight appear and clear at the same time as the
  Road book notice. Nima explains the change and can still carry the
  charts to Starfall without a player.
- With seed 713 the detour takes the Island Steps to Tideglass, stops
  for a meal around 14:40 and continues along Pier Walk after 15:00.
  The two surveyed roads measure 1,563.1 m. In the physical test Nima
  walked 1,697.7 m from work to the inn including both ends. The largest
  step at 20 Hz measured 0.1674 m. Compared a continuous timetable with
  one reloaded on Pier Walk and again at the inn. Both spent 3 Copper
  on the meal, 6 on supper and 8 on lodging. Both kept the same pay
  count overnight and credited one visit next morning.
- The new five-day atlas records 835 events. The builder now checks
  that a resident walks every link and visits the two extra highlights.
  The offline browser check exercised all ten highlights, 17 people,
  1,356 samples, 672 route settings and both layouts. The guide shows
  how many trips each closure affects. Blocking North Bridge lengthens
  20 of 56 trips. Blocking Pier Walk lengthens eight. Five freight holds
  are authored. The other single closures are planner tests.
- Repeated the six-seed ledger comparison with the five-day rotation.
  The two histories each settled 31,014 transitions with zero measured
  drift across 29,376 position samples and 1,125 full-precision reloads.
  A separate 100-day run checked that all 17 residents settled each
  shift at most once. These checks use running world time only.

### 21 December · Guest controls and the private checkpoint

- The original co-op campaign starts 18 Godot processes over three
  sessions. Loading additional players in the large region could take
  the host past supper or let a gathering timer expire during setup.
  Start the market fixture after lunch, prepare the two returning
  menus before reopening, and allow longer for the full group to assemble.
  Keep the short individual interaction timeouts.
- The old fixture could move a guest to the next shop while the last
  forward input was still arriving. The guest now acknowledges each
  crossing and the host checks for neutral movement. At the pasture
  Lark's approach could move the owner 19 cm before the last guest saw
  the original position. All four peers now confirm the original 5 cm
  tolerance before the owner whistles. No change to horse controls,
  game deadlines or the weather forecast.
- The three-session campaign passed in 11 min 54 s during development.
  It covered rejection of a full party and a duplicate identity, a
  mid-trade disconnect, stable bags, keys and personal horses, the shared
  kitchen and hospital, and a guest changing seats again on day two.
  The two-launch controller check also waits for the visible oven
  prompt before choosing Rue. The optional clip recorder uses the
  normal in-game camera and samples every second simulation frame.

### Private game data · `0bc8b3a`

- Exported 0.17.0 with Godot 4.7.2 on Linux. The Windows x64 playtest
  and source copy use the **Starfall Living World playtest** folder.
  After reversing that one profile substitution, all 303 staged game
  files matched the commit. The source copy omits development fixtures.
  The Windows game data passed a separate structural check for the
  x64 executable, pack, guide and notices.
- Loaded both extracted copies on Linux. Each passed the title, solo
  and resume smoke tests plus 129 Living World, 46 Road book, 30 traffic,
  38 companionship and 29 coach assertions. In each copy two launches
  with injected joypad events passed 44 post checks. A separate pair
  passed 20 training checks. No player placement, forced camera pose
  or clock changes in the post run. A keyboard or pad in a real
  Windows session remains a manual check.
- Ran `python3 -B tools/starfall/test_source_upgrade.py` with writers
  archived from 0.13.0, 0.14.0, 0.15.0, 0.15.1, 0.16.0 and 0.16.1.
  All six passed solo and hosted upgrades for four saved characters,
  including byte-preserving backups and a second load. This exercise
  uses only synthetic player data. Keep matching 0.17.0 builds for
  everyone who joins a world.
- The extracted PCK also ran `node room_3d/party_check.mjs --living-pack`
  with its pack argument in the playtest builder. Four Linux Godot
  processes watched one departure. A guest went from P2 to P4 after
  a host restart and returned to P2 at the next restart. Their
  confidence, bag and receipt stayed with them. The public delivery
  times and three days of wages stayed fixed. All package checks
  including the export took 25 minutes.

### Seeing the region on Linux

- Captured all 24 scenes in `life_reel_check.gd`. The first 15 post
  and shop shots came from `ab993cd`. The remaining nine include
  Nima at 16:00 on Pier Walk after the day-five change. Checked
  the post, counters and detour together again headless at the
  playtest revision. The film uses directed camera and time cuts.
  Godot drew every second frame of a fixed 60 Hz simulation via
  OpenGL Compatibility on Mesa llvmpipe. This is software rendering.
- The private tour has 1,391 frames at 1152 × 648 and 30 fps, or
  46.37 seconds. The six chapters start with the mail, a bare shelf,
  the High Pass, Island Steps, a chart case and the hollow bell.
  Added the game's *Harvest Season* by RandomMind (CC0) in the edit.
  Verified video and audio with a full decode, then read the 24 English
  subtitles back from the MP4 and checked them against the sidecar.
  Playback speed gives no measurement of real-time GPU performance.

### 21 December · A low camera at the bridge

- The first controller recording exposed a gap in the view at 09:02.
  On the way over the bridge the camera could put the wagon, canopy
  and driver between the player and Rue. A first check with the wagon
  translucent still hid the player behind Paz at a low angle.
- In `24134e8`, the camera line to the player controls a soft cutaway
  on the cabin, horse and seated occupants. A nearby person's head
  can also obstruct the lens. Preserve the companion at the player's
  shoulder and the person being addressed. Account for the height
  of a rider. Use the same per-instance material copies as the
  distance fade. Nothing goes in a packet or save.
- The traffic suite now has 45 assertions. It checks both sides of
  a parked coach and both occupants while the cart is turning on a
  guest. Reversing the view restored the original materials. The lens
  transform, collision layers and ledger were unchanged. At 09:02 Paz
  is still standing by the step. The test needs two walkers at that
  hour and two seated occupants on the evening ride.
- Rendered `--capture --only=layby` on the new commit. The low side
  angle reduced opacity by 78% on the coach, about 81% on Paz and
  zero on Rue. The reverse angle had all three at full opacity. The
  player still walks around the solid coach. Regenerated the five-day
  atlas. It matched the earlier HTML byte for byte.
- The first recording captured the bridge and oven sequences and
  stills at boarding and departure. The game correctly charged one
  fare, but the recorder failed its own continuous coach check.
  It compared a 0.6 second lead to the accelerated clock. At 60 Hz
  the clock already advances one game second per tick. In `36fa5af`
  the recorder converts the lead using the world speed and requires
  a sequence longer than the whole boarding step. This change is in
  the capture tool alone. It leaves the game and ZIPs at `24134e8`.

### Playtest with the new camera · `24134e8`

- Ran `tools/starfall/build_playtest.py --living` with the official
  4.7.2 templates. Export and package checks took 21 min 24 s. Both
  extracted copies passed menu, solo, resume and the 129 living,
  46 book, 45 traffic, 38 companion and 29 coach assertions. Both
  also passed all 44 post checks and 20 training checks with simulated
  pad input across separate launches. The Linux release template
  loaded the Windows PCK and passed the three smoke tests.
- Compared the 303 game files in the source ZIP with their Git blobs
  after undoing the private profile rename in memory. Checked the
  x64 executable, guide and licences. The PCK is 80,630,536 bytes.
  Its SHA-256 is `33774cd02b9824dd14189c5c7f9dfe40cfd348b82ce74c0d43dd666f23c242bf`.
- Repeated all six historical save writers against this runtime.
  Solo and hosted upgrades, backups and second loads passed again
  in 6 min 28 s using disposable Linux profiles on the Cloud computer.
- Checked the four purse examples in the controller guide directly
  against the five-day recording. At 17:40 on day one Rue and Paz
  have 59 and 26 Copper. At 17:45 they have 39 and 46. By day five
  Rue has 28 of the 34 Copper needed for a ticket and
  reserve. He walks even on a clear evening.

### Four views of one traveller

- The first complete pass on `0bc8b3a` ran all 51 suites in 50 min
  6 s and all seven co-op modes. The subsequent pass uses the final
  runtime with the recorder change. Captures, direct host steps and
  network samples measure different things.
- In `node room_3d/party_check.mjs --relay` four processes stood on
  two roads. A station's first distance is measured when that viewer
  received a body. The model was still outside their chosen draw
  range. Each station saw one continuous approach. The table gives
  metres, with the largest change between sampled process frames.

| Station | Watch ended | First distance | Draw | Nearest | Tracked | Largest change |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| High Pass 17% | Day 1, 11:31 | 54.69 | 37 | 3.32 | 66.27 | 0.304 |
| High Pass 76% | Day 1, 16:24 | 54.79 | 49 | 3.33 | 65.90 | 0.566 |
| Old Road 24% | Day 1, 20:51 | 54.86 | 43 | 3.32 | 64.21 | 0.505 |
| Old Road 86% | Day 2, 02:36 | 54.72 | 49 | 3.32 | 64.17 | 0.571 |

- The test stepped ahead between posts only after the last observer
  left. All four peers shut down on the High Pass. The next host
  loaded the same 16:24 clock, road position, money and unpaid trip.
  The guest who had been P2 returned in P4 and saw Tess enter the
  Tideglass gate at 03:46. Corin received two bags at 11:45. Two
  players submitted the same quote. Only one spent 180 Copper and
  gained a bag. One stayed on the counter.
- The four-process check requires a change below 0.68 m per sampled
  process frame. A busy Cloud VM can present several ticks together.
  There is no claim about smoothness on a graphics card or under
  network latency. A separate 20 Hz test checks every movement step
  through both links, the gate walks and midnight.
- The continuous test took 22,438 steps. Tess spent 17,946 of them
  outside physics. The largest change in any of the four outgoing
  streams was 0.1141 m. Both the observed and unobserved clocks
  settled at 35.7584 elapsed world hours with 84 Copper, one wage
  and two bags. Replaying 32 days under six weather seeds again
  produced 31,014 transitions. All 29,376 sampled positions matched
  across 1,125 JSON reloads.
- On the next Suncrest network run, the lamp reached the arriving
  guest before the local stream had built the mill. The test read
  `visible` on a missing node. In `d9bdfac` it waits separately for
  the local queue to settle and the mill to exist. It then checks
  that the actual building is in view, the distant model is hidden
  and Bess has her umbrella up. The host still checks that it has
  no village geometry loaded. Only the fixture changed.
- The rerun passed in 4 min 12 s, including the model swap, the
  shared lamp in rain and a mid-road reconnect. Mossbell, Suncrest,
  Cairnwatch and Driftlight were occupied at the same time. The host
  reopened the save. P2 rejoined in P4 with the full Item Box and
  one flour payment. Answering again produced no second reward.
- The same archive passed `--wild` in 4 min 10 s and `--combat` in
  2 min 44 s. These covered guest-only terrain, competing claims,
  rescue, four kits, changing weather, a missing packet, a held
  trigger and leaving while guarding. All peers saw a clear forecast
  after rain. The full bag, empty wallet and owned horse survived.
- The four separate processes in `--living` took 6 min 8 s. The second
  player made the promise, returned in the fourth seat, kept the
  promise, paid their own receipt and returned again as P2. Rue
  remembered the soft middle and a confidence after three days.
  Another friend with an introduction and a different visit did
  not receive that confidence. Kip still had a place for the
  returning guest at a later lunch. `--keeper` took 4 min 2 s.
  After actual contact with the herd, two helpers responded and
  only the first successful rescue was remembered after reconnect.
  The High Pass relay took 7 min 54 s.
- The default four-player run took 8 min 10 s. All four purchases
  of horses, the shared supper cloth, separate guest letters and
  chart, trade interrupted by disconnect, new visitor, rename and
  duplicate key refusal survived the three sessions. This completes
  all seven runs of `node room_3d/party_check.mjs`. Each used a host
  and three guests in separate Godot processes on ENet loopback.
  Positions and time between scenes are controlled by the tests.

### Full run and controller capture

- `STARFALL_CHECK_TRACE=1 node tools/astra/check.mjs all` passed all
  51 suites in 42 min 5 s on a clean archive of `36fa5af`. There were
  4,752 individual PASS lines. Lodge reported zero failures without a
  separate count. No engine errors or script warnings appeared in that
  run. It used Godot 4.7.2 on Linux and disposable profiles. The
  controller recorder is the only file changed from the private build.
  The later Suncrest co-op fixture is outside the 51 suites.
- This includes post 44, coach 29, companions 38, book 46, ledger 23,
  relay 11, traffic 45, scale 9, keeper 32, watch 30, residents 83 and
  living 129. The original timing fixture passed 23, Highroads 132,
  Suncrest 119, combat 223, wild 119, habitat 193, camera 45 and sight
  157. See [the commands](../tools/astra/README.md#living-world-checks).
- Repeated the rendered start from the **Windows ZIP's PCK** with
  `tools/starfall/capture_post.gd`, first `--clips`, then
  `--resume --clips`. Linux OpenGL Compatibility on Mesa llvmpipe
  drew selected frames from a fixed 60 Hz simulation. The two launches
  took 33 min 14 s with 88 individual passes. There was a warning that
  software rendering could not change VSync. This was an injected
  joypad run with the normal camera, menus and clock.
- The player met Rue at 07:27, followed his 08:15 departure, passed
  the coach, paused and used the main menu. Continue returned to
  (26.76, −535.08) at 12:13. The player reached the oven at 15:51.
  Rue arrived at 16:40. The player kept the promise, walked back to
  the stile, zoomed with RB and turned with the right stick. Rue
  boarded at 17:42 and paid at 17:45. At this angle a name briefly
  overlaps the Suncrest sign behind the wagon. Check readability on
  the owner's monitor as well as the near view through the wagon.
- The silent controller clip preserves 105 bridge frames, 208 at the
  oven and 134 at the coach, sampled every second tick. It decoded
  in full as 447 H.264 frames at 1,152 × 648 and 30 fps (14.9 s).
  The cuts between those excerpts omit the intervening walk.
  The separate regional tour uses directed scenes. Neither recording
  measures live frame rate, real pad latency or native Windows behaviour.
- Repeated `node room_3d/party_check.mjs --living-pack Starfall.pck`
  using the extracted private data in Linux Godot. The three sessions
  passed in 2 min 40 s. A guest rejoined first in P4 and later in P2.
  Both the private confidence and the contents of the bag survived.
  Payment and delivery times remained unchanged. The PCK was the only
  game data loaded by the four processes. The fixture was external.

### Four-observer scale and open questions

- After ending the rendering and multiplayer runs, ran
  `node tools/starfall/measure_living.mjs` against `e5b1da9` and
  `d9bdfac` on the same Cloud CPU. See the [tables and raw trials](performance/2026-12-21-living-world.md).
  Each condition ran three times in rotating order with fresh profiles.
  The observers stood in separate districts, over 600 m apart.
  Highroads had 19 collision-enabled characters. Each Living World
  sample had 22, with four active regional travellers and one marked
  visible on the host. The 512 and 1,024 extras are distant test clocks.
- Over 1,800 ticks the 17, 529 and 1,041 records required 23, 1,234
  and 2,439 queue pops. The busiest ticks used 2, 7 and 11. There
  were 5, 27 and 37 timetable transitions. No new route search ran.
  In the subsequent 1,800 timetable-only steps, none of the extra
  traffic received a movement callback. Median timer costs were
  6, 7 and 9 microseconds. Body and event counts matched the first
  benchmark across all twelve trials.
- Headless frame medians were 2.645 ms in Highroads and 2.892,
  3.220 and 2.830 ms across the three populations. The largest
  population's trial range overlaps both others. The 17 schedules
  reached 79.804 ms for one frame. Check real hardware for hitches,
  especially while streaming into a busy gate, turning past the coach
  or autosaving during a live session. No GPU, remote latency or
  twenty-player capacity claims follow from these trials.
- The review covers eight settlements and eleven links, five freight
  holds, three supplied counters, one resident coach, one trail
  succession and one honesty tray. There are no justice penalties.
  Full interiors for the other towns, new ferries and player tickets
  are still open. Guild work and escorts belong to Phase 6 and
  dungeons to Phase 7. No merge or release is part of this handoff.

## 22 December 2026 · Phase 5 · First arrivals on Windows

- Reproduced the stutter in the private Living World review at
  `30c94a3`. Before the fix the game could prepare character geometry,
  compile fade materials and build the horse and coach during the
  approach. The pause on the first sight of a traveller followed the
  viewer's selected draw distance.
- Checkpoint `324b79b` warmed three fade materials and spread a hidden
  traveller's model across up to four updates. `5ec27c9` moved the one
  reusable coach to dock setup. No gameplay, save version, protocol,
  camera, visibility radius or display setting changed.
- Simulated left stick and B through both approaches three times per
  build. Median first visible frames in milliseconds fell from
  68.41 to 6.49 for Tess, 33.77 to 7.56 for Keir and
  76.81 to 10.71 for the coach. Worst across all six fixed sprints
  was 16.69 ms. See [measurements and limits](performance/2026-12-22-cairnwatch.md)
  for the six-road sweeps, method and residual slow frames.
- Passed 51 game suites, seven local four-peer scenarios, visual
  comparisons and fresh private Windows export checks. The two local
  sprint launchers use new temporary profiles. Original save and
  settings hashes matched. Keep the local fix branch separate for a
  physical controller check before merging.

## 22 December 2026 · Living World 0.17.0 for Windows and Mac

- The owner requested the move to master after the traveller fix.
  This supersedes the earlier hold for a controller playthrough.
  The game includes the Phase 5 checkpoint at `30c94a3` and the Windows
  first-appearance fixes through `5ec27c9`. Story 25, hosted 24, protocol 36.
- Added separate [Windows](players/Starfall-Windows.md) and
  [Mac](players/Starfall-Mac.md) guides, also available in Word. Each
  regular desktop ZIP includes the matching guide beside START HERE.txt.
  The build and tests check the platform guide against its source.
  Corrected both desktop version labels to 0.17.0.
- Built with Godot 4.7.2. The extracted Windows EXE opened a solo game
  on the RTX 4080 SUPER using a disposable profile. Both exported data
  packs passed new game, resume, simulated controller, training yard
  and wild route checks. Both upgraded 0.16.1 solo and hosted saves
  with four character records, backup and reload. Source upgrade tests
  covered six versions from 0.13.0 through 0.16.1.
- Four local peers using both packs on Windows Godot passed the regular
  and wild multiplayer tests with each pack hosting. This included late
  joins, rejected duplicates, a trade disconnect, separated groups,
  a rescue and restoring ownership after restarting.
- Windows is unsigned. The universal Mac bundle is ad hoc signed and
  lacks Apple notarisation. Native macOS launch, Gatekeeper, a physical
  controller pass and internet play across different homes remain open.
  Regular builds use the usual save directory. Back it up before upgrading.
- The host shares desktop ZIPs separately. The local SHA-256 values are
  `18593094a9efe6c035e894b8be284a4918ca72df0ec155e9d15e0ce440e8a2a9`
  for Windows x64 and
  `f53f9abf858718a1c449babfed6cdcead42d819dcd4510e0f72cd3ab1385c62a`
  for macOS Universal.

## 26 December 2026 · Phase 6A · Bess’s Blue Tin

The Guild review starts from Living World `e14e5b6`. Runtime `e45bc21`
is 0.18.0, solo 26, hosted 25 and protocol 37. See the
[first delivery and controller route](STARFALL_GUILD.md).

- The capital and Suncrest show one letter. A single Guild card lets
  either office recognise you. The original local notices and the
  independent flour delivery still work. Taking the job, collecting
  the tin and getting paid are separate steps.
- One shared record prevents two offices from handing out the same
  parcel. Each character keeps their own role and payment history.
  The host checks who is actually at a counter or the Bluebell post.
  Both players must agree to a handoff. The first courier can be
  offline when Bess pays. A full purse leaves a claim at either office.
- Leaving the job open gives it to Rue on his next morning run after
  the posting day. Use the actual departure and arrival so the weather
  and existing journey still matter. The next bake stocks four loaves.
  Customers pay for individual loaves from the shared shelf.
- A controller run caught a route past Ink & Quill that led straight
  into Rue and a lamp. The walking trail now favours a clear approach.
  Reran the journey from the lodge with button and stick events,
  including a restart on the road, a new pin from the card and a
  hand-in at Bess’s oven. The test leaves ordinary saves alone.
- Passed 53 check scopes including 92 Guild checks, 79 notice board
  checks and 103 controller delivery checks. Four local ENet players
  passed the contested notice, stale offers, handoff, two host restarts,
  offline payment and one sale. Also checked the original party flow,
  resident travel, keeper rescue, the long relay and Suncrest.
- Save upgrades, backups and second loads passed for solo and four
  hosted records across nine distinct releases. Source fixtures covered
  0.13.0 through 0.17.0. Previous desktop packages covered 0.11.1,
  0.12.0, 0.13.0 and 0.17.0.
- Exported a separate Guild playtest profile. Ran the delivery on the
  extracted source and both desktop data packs. Both packs hosted
  mixed four-player sessions on Windows. Windows is unsigned. The
  universal Mac app is ad hoc signed and lacks Apple notarisation.
  A physical controller, native Mac and separate networks still need
  a player test. The normal project still uses ordinary saves.
- One delivery per world. A reservation can be released until collection.
  If the carrier leaves after collection, that character must return.
  Review this with players before choosing any expiry rule or adding
  further branches. The public builds remain on 0.17.0.
- Private Windows x64 ZIP SHA-256
  `d75da8243748ef64bddb5b75fe73d28df2e3ce5ff7dd0621e60cc5209ac895c6`
- Private macOS Universal ZIP SHA-256
  `86ee97db7e4986586fa7717cb184eb374e58dc9f75d4b7ac64599bbf0d2022e0`

## 26 December 2026 · Phase 6B to 6E · Eight Guild offices

Private 0.19.0 for Godot 4.7.2 on `phase6/guild-network`. The playable
code is `8f563c8`. The [office guide](STARFALL_GUILD.md) lists all eight
counters, controls, prices, ranks and the earlier Blue Tin route. Master
and its Build ZIPs stay on Living World pending review.

### What changed

- **6B.** The capital, Suncrest and six new outdoor offices use the
  same membership and public order record. Eight supply jobs provide
  supper, three shortages refill real shelves and eight enquiries need
  a conversation with a traveller. An ordinary delivery can resolve a
  shortage before you arrive. Only an accepted hand-in consumes goods.
- **6C.** Eight foot journeys, Paz’s mounted watch and Fenn’s return
  trip use existing travellers. Sample each active player alongside the
  traveller. Check actual movement, the required legs and the arrival.
  A new route or resumed session resets the movement sample so a jump
  cannot earn distance. The game briefly matches pace when you steer
  with the traveller. It never takes the stick away. The desk pays once
  per person per trip. A retreat from Fern Hollow earns the same fee as
  visiting the bell, so provoking the herd has no financial advantage.
- **6D.** A Bellhorn parcel has a whole-animal option separate from
  the flower. Other creatures retain their individual goods. The desk
  can buy the Bellhorn or offer seven cuts. A quote accounts for the
  space freed by the animal, existing stacks, currency and rank. An
  outdated quote changes nothing. Collect held parts in one or several
  visits at any branch. The receipt follows the owner between seats.
- **6E.** Eight ranks from F to SS. Each promotion reduces the fee by
  2 Copper, down to zero. Completed town work and Bess’s tin count too.
  Ranks derive from verified service so collecting money later cannot
  increase standing twice. Store lifetime totals and the last eight
  regional receipts. Trading and cutting alone cannot buy a rank.
- Story 27, hosted save 26, protocol 38. Keep the party on matching
  builds. Validate shared fills against each member and validate the
  private job, legs, parcels and archive before replacing a good save.
  Older completed tasks keep credit. Earlier loose drops stay loose.

### Checks on Windows

- [Commands](../tools/astra/README.md#guild-checks). The complete
  automated run passed 5,597 checks across 57 suites. This includes
  88 branch, 200 escort, 37 keeper, 132 counter, 68 standing, 92 tin
  and 79 noticeboard checks. The stable test now measures from the
  saddle after mounting and checks the actual ground beside the horse.
  Previously it sometimes measured from the fixture’s old position.
- Two controller routes from New Game through a real save and relaunch
  passed on the extracted project and both platform packs. The tin
  delivery passed 103 assertions. The Rue trip passed 84, including a
  restart on the hill, fee and promotion. The full project run measured
  about 1,172 m on foot. Both use injected controller events.
- An extra graphical run placed a new character at the Mossbell office
  before registration. After that the controller followed a real map
  pin, waited for Fenn and walked 1,062 m on the real clock. Maximum
  separation under 2.53 m. The desk paid 1 Gold 9 Silver and promoted the
  player. The player keeps control, including the return across the
  square. Separate scheduled fixtures cover the other routes, missed
  days, the two overnight journeys, the herd, aid, retreat and loss.
- Four local ENet peers with both data packs taking turns as host on
  Windows passed the contested order, courier handoff, offline pay,
  one promotion, held goods, identity after a seat change and replay
  rejection. These tests stage positions and stock. The ordinary party,
  wildlife, living world, overnight relay and keeper checks passed separately.
- Solo and four saved residents upgraded and reopened with backups.
  Source writers covered 0.13.0, 0.14.0, 0.15.0, 0.15.1, 0.16.0,
  0.16.1, 0.17.0 and 0.18.0 with a live courier job. Desktop archives
  covered 0.11.1, 0.12.0, 0.13.0 and 0.17.0. This makes ten distinct
  earlier versions. All test profiles were disposable.
- The packaged preview uses **Starfall Eight Guilds playtest**.
  Windows menu, solo and resume passed both before and after copying
  into the local playtest directory. Both game packs are identical.
  The Mac executable has Intel and Apple Silicon slices. It is ad hoc
  signed and has no Apple notarisation. The Windows EXE is unsigned.
  Native Mac launch, physical pad feel and separate machines still
  need a human test. No public relay, additional interiors or Phase 7
  content in this build.
- A 60 fps test on the RTX 4080 SUPER used the actual 1920 × 1061
  client area. On North Bridge, all 480 sprint frames took under 20 ms.
  The six longer road approaches had 6,120 moving frames, 18.06 ms
  p95, two over 25 ms and a 33.58 ms peak. No streaming job ran in
  those two slow frames. Excludes setup, title and location jumps.
- Windows x64 ZIP SHA-256
  `ff9e7fbdd4a660e570afd7ad7d29faa2766c6442a00bbd2d6c80fb8c7234165d`
- macOS Universal ZIP SHA-256
  `dd398ad054aa165aa1b63a8db27d77572bd257e0ab7b90cb05ea4422eb589c53`

## 26 December 2026 · Phase 6 · Gathering trails in 0.19.1

A first playthrough showed why the lavender job could stall. A district
pin left a new member short of a usable plant. Six gathering targets
now point at a real pickup. The board and the Guild card follow the
same rule. After the last item enters the box they offer the delivery
desk. The player still chooses whether to replace their waypoint.

- Starting at New Game, simulated controller input took the room key,
  checked out, bought membership, signed **A gentler morning** and
  reached the plant. The second sprig used the real 20-second cooldown.
  The card led back to the capital. The player received 5 Silver
  2 Copper, two seals and a bowl of stew. A separate launch confirmed
  the paid order, spent goods and claimed meal. The same 298 checks
  passed in the extracted source and each platform’s game data.
- 304 scripts compiled. All 59 suites passed. The runner counted
  5,899 assertions across 58 of them and reported the lodge separately.
  Branch checks cover both ends of the gathering directions. Solo
  and four-resident worlds from ten older releases passed the upgrade
  and second load.
  A separate test saved 600 m into Rue’s walk with the 0.19.0 Windows
  game data. The 0.19.1 pack restored the trip and paid once in
  Suncrest with a promotion to E.
- Four local ENet peers passed the tin and regional tests using both
  game packs in turn as host on Windows. This included conflicting
  hand-ins, a restart and a player returning in a different seat to
  collect goods. Repeating the paid claim was refused.
- All 234 runtime files checked matched the exported source after
  accounting for the separate preview profile. The two ZIPs passed integrity
  checks and have identical PCKs. The installed Windows player passed
  title, solo and resume in a disposable profile. The eight original
  save and settings files retained their hashes. Test native macOS,
  two machines and physical controllers with players. Windows remains
  unsigned and the universal Mac build is ad hoc signed only.
- Open `build/Guild-0.19.1/Guild guide.html` on the development PC.
  It links a 3 min 7 s Godot walkthrough, jobs, co-op examples and
  controls. All five video chapters, local links and pictures passed
  at six widths from 320 to 1440 px. The mail trip uses 0.19.0.
  The Mossbell starting point and desk examples are staged. In the
  recorded walk, the player covered 1,062 m with at most
  2.63 m of separation from Fenn. The film trims travel and waits.
  The capture driver initially quit with music and wind still playing.
  The same run without capture exited cleanly. Letting the scene
  unload before ending Movie Maker also cleared the warning.
- On this PC at 1920 × 1061, RTX 4080 SUPER, 60 fps cap, the bridge
  sprint had 480 frames with a 19.00 ms p95. The six longer approaches
  had 6,120 moving frames with an 18.43 ms p95. The slowest moving
  frame across both tests took 24.56 ms. Excludes title, load, stop
  and forced jumps. During setup, moving the test to the bridge
  produced a 51.41 ms frame.
- Player build from `c32c9ce` on `phase6/guild-network`. The regular
  0.17.0 release and the Build branch are unchanged.
- Windows x64 ZIP SHA-256
  `26cd4c8bb889322f5cb9de541c1e5c8acf75bc2a839844972959146971c82e95`
- macOS Universal ZIP SHA-256
  `ada289b8f8ca1212ded9e81d3cb27242677dd9cf2da1c33eb05a3ddc9ddae6e3`

## 26 December 2026 · Phase 7 · The Underways 0.20.0

[Play the first descent](STARFALL_UNDERWAYS.md) · [Test commands](../tools/astra/README.md#underways-checks)

### Decisions

- Continued from the verified Eight Guilds 0.19.1 source at `23b2aad`.
  The local branch is `phase7/growing-dungeons`. The reviewed runtime
  and the two desktop exports come from `aa211c2`. Preserve regular
  0.17.0 on master, the Build ZIPs, the earlier previews and Momin_copy.
- Count three local monster defeats, including earlier habitat progress,
  to open each of eight trail arches. Players can walk past safely,
  choose when to enter and return without paying or taking a quest.
- The two galleries teach a shared goal one player can also solve alone.
  A physical bell follows each sentry. The keeper fight tests movement
  or guarding. Three hazards rotate. Lighting, crystals and landmarks
  identify each site. A win unlocks the next floor. The ceiling is 4,096
  generated floors per site with a shared structure.
- Each shaft needs only its deepest floor, three health values and a
  two-bit bell state. Regenerate earlier cleared rooms by seed. This
  avoids storing and simulating thousands of inactive rooms. Only the
  local player builds the scenery. The host ticks combat on occupied
  floors and sends a 12 Hz pose stream to those peers. The public log
  and seed travel reliably. Personal claims stay with a character,
  including when an old guest returns in a different seat.
- Three four-person crews rotate through visits. A timed expedition
  can light a bell, win a fight and sell the find or retreat. A watched
  floor keeps the fight in players' hands. The Guild shows clues, live
  objectives, staff reports, held finds and the branch supper. The
  chest and counter use the same collection record so a full Item Box
  never forces a player to give up their share.
- Story 28, hosted 27, protocol 39. The two player ZIPs use a separate
  Starfall Underways playtest profile. Keep normal source profiles
  backed up before upgrade. All tests here used disposable profiles.

### Checks on Windows

- Final `node tools/astra/check.mjs all` passed all 65 suites, with
  6,283 counted checks and the separate Lodge pass marker. Six new
  scopes cover maps, ledger, gameplay, companies, Guild and a two-launch
  controller trip. Compiled the project's 24 shaders during review.
- Generated 2,048 samples across 256 seeds. The map checks counted 2,027
  distinct layouts, 1,022 and 1,026 first turns, and find counts of
  703, 682 and 663. A separate reachability sweep passed all 32,768
  addresses in world 7143, including sealed and unsealed routes. Route
  signature 1028285570. Crew path checks sampled 179,712 positions.
  Closest pair 0.930 m. Tested an interrupted lift both with and without
  reduced motion. Only the final requested landing was visible.
- Four ENet processes kept a host in town and guests in two shafts on
  three floors. Shared bell relay, keeper, individual shares, full box,
  host restart, changed seats, no double claim and empty-floor retirement
  passed. The normal four-player run passed including reconnect, trade,
  first jobs, horses, weather and persistence. The Guild, branches,
  wild and combat network runs passed during development.
- Exercised the previous ten writers from 0.13.0 to 0.19.1. Each upgrade
  covered a solo save, four hosted residents, backups and a second load.
  The eight recorded ordinary profile files matched before and after.
- Exported in a fresh local clone with the official 4.7.2 templates.
  The source ZIP and each extracted PCK passed six Phase 7 test scopes
  including the 36-check mine route over two processes. Both game packs
  have identical bytes. Four local peers switched host packs over two
  launches. Windows EXE passed new game and resume. Checked the Mac ZIP,
  executable permissions, both CPU slices and the pack on Windows.
- The native release did not execute an external controller script.
  Used the matching Windows PCK in the Godot binary with simulated
  sticks and buttons. The native EXE then reloaded floor two with bell
  brass, advanced the clock from 41026 to 41436 and saved it again.
  The PCK driver took the same character and reward back to the glade.
  The separate filmed controller run used 13 staff casts. The original
  gameplay, guide, full trip and five-chapter cut are in the local
  playtest folder. The offline guide worked from 320 to 1440 pixels.
- Further review needs a human with a controller, a Mac launch and a
  session on separate machines. All network tests here were loopback.
  The Windows package is unsigned. macOS is ad hoc signed and unnotarized.

### First lift timing

Godot 4.7.2, Compatibility renderer on an RTX 4080 SUPER, 1920 × 1061
window, simulated gamepad, VSync off, dummy audio. Measured wall intervals
on a fixed 60 Hz simulation with uncapped rendering. These describe
individual runs on the development PC. Different seeds, caching and
hardware change the values.

- A 69.899 ms first-lift frame prompted a change to stage the 12 visual
  construction steps, reuse survey edges and prepare mineral and warning
  materials during startup. The existing doorway cover hides assembly.
- After the change, first lift peak 19.933 ms, next descent 13.08 ms,
  return hoist 16.76 ms. Across 6,361 underground frames outside the
  switch windows, median 2.378 ms, p95 3.112 ms, p99 3.533 ms, peak
  10.033 ms. Brief spikes remain during New Game (60.489 ms) and
  Continue (31.748 ms). Retest on a lower-end machine.

### Desktop ZIP checksums

- Windows x64 SHA-256
  `0e16cfec51cf0a42b44ffaf7004f120c7a86ce09eeaf3fb2f9ca2e883ff5203c`
- macOS Universal SHA-256
  `0e7cb1e288884b7c92c93b478590479098f1dce71aa0bb258f674f4c959c43ac`

## 26 December 2026 — A home of your own · 0.21.0

[Route and limits](STARFALL_HOMES_AND_TRADES.md) ·
[Repeatable checks](../tools/astra/README.md#clover-row-checks)

This review splits the last broad phase into two playable steps. The
first starts on `phase8-9/homes-and-trades` at the complete `c375a7f`
Underways handoff. The original eight-phase roadmap still applies.

- Converted four unassigned South Quay exteriors into Clover, Primrose,
  Mallow and Poppy. The atlas knows each doorstep and adds the current
  holder’s key to the first page. Signs, beds, seats, fires, windows,
  rugs, quilts and three pictures tie the rooms to the town. A shared
  set of room art follows the local player. Solid walls, chair numbers,
  door exceptions and floor layouts work on a distant host.
- A lease costs 60 Copper for two nights. It credits all 60 against
  420 Copper for a permanent home. A new traveller can buy with savings.
  No renewal, debt, forced adventuring, or transfer of the inn booking.
  On checkout the record keeps all purchased furnishings, the last
  layout and one deposited keepsake. A valid move cannot cover another
  player, disturb their seat or disconnect them from the door.
- Story 29, hosted 28, protocol 40. The home record joins the existing
  atomic save. Stable identities govern spare keys and payments. A
  single-use choice references a host-side offer. Editing the preview
  needs no network packets. A stale price, key, address or layout
  invalidates the choice. Read older hosted dungeon data as-is from
  schema 27. Only versions before 27 derive shafts from the habitat log.
- A first render caught the lettering behind the striped shades. Raising
  the cloth and measuring the sign and type from the same wall fixed
  the name at both street and doorstep distance. A hold-to-peek option
  shows the actual room behind the plan without forcing a new camera.
  Clients know another visitor’s seated pose. The host also knows the
  exit point and checks it before accepting another furniture move.
- Linux, Godot 4.7.2, isolated data. The starting tree passed saves,
  lodge, descent, branch, doors, economy, atlas, room, counter and mine,
  then four-process depths and branches. New focused runs passed
  `cottages` (88), `homewalk` (241 across two launches), `saves` (54)
  and `atlas` (111). A four-process ENet run passed competing leases,
  a seated owner, helper placement, a separate mine visitor, host restart
  with new seats, revocation during preview, replay and purchase.
- The source upgrade check passed eleven original writers from 0.13.0
  to 0.20.0, solo and four saved players, backups and a second load.
  Checked an in-flight Blue Tin and held butcher order, a live floor
  two with one bell and a held find, plus the older defeat-only opening.
  A damaged hosted key list recovered the whole lease, deposit and
  matching balance. Human pad feel, native Windows and Mac and separate
  machines remain review items.

### Clover Row · Second playthrough

- The first complete check found the eastern end of the terrace too far
  from free food. A basket at the west end of the first flowerbed now
  has a tested pickup and pin. The existing grace period is unchanged.
  `needs` passed 38 checks, `farm` 36, `bag` 558 and `economy` 55.
- A controller recording showed the first chair beyond the doorway
  camera. Hold LB, Tab or the right mouse button for a temporary
  overhead view. Move or turn the piece, then release to place it.
  The exact walking lens returns even if a friend recalls a key during
  the preview. A four-process restart checked that case, changed seats,
  a rejected stale placement and a player in the mine. The independent
  `--depths` run also passed the split shafts and keeper shares.
- `cottages` now passes 103 checks. That includes all four corners in
  view and a separate zero-purse price test using 35 gathered shells
  sold in seven batches of five. Each of six leases expires and the
  book reloads each time. The final six Silver buy the deed. This tests
  the existing gather and sale rules directly. Pickup waits and vendor
  proximity are covered in separate bag and farm runs.
- The atlas list clipped the end of the new pin at 1280 × 720. Fit the
  type to the name column without changing the saved destination.
  `atlas` passed 112 checks including the text measure, 58,232 capsule
  sweeps from the start and all 2,850 pairs of 76 places. The camera
  suite passed 45 checks. Linux software renders and simulated input
  leave physical controller and hardware graphics checks open.

## 27 December 2026 · All four thresholds

A separate pass at the two zoom limits found the old indoor counter
framing reduced 22 m to 11.5 m on entry. An ordinary walk out restored
22 m, so the original return test could not see this. Carry the chosen
zoom in both directions for cottages and respect manual heading and
pitch. Existing counter framing is unchanged for the other venues.

The 161 cottage checks now include real latch and movement input on
both sides of all four sills. Each visit starts at a staged mat. Checks
cover 2.4 and 22 m, close and far scenery, guided and manual entries,
right-stick turns, which address owns the rendered chair, B while
holding LB, and changing zoom indoors. The 241 checks on the separate
controller trip from the title and the 175 public-door checks passed.

### Returning after a room changes

A helper can build a barrier while a visitor is away. A clear space
behind the barrier passed the old collision check. A new test reproduced
that trap. Check the route out with the furniture planner on rejoin.
Keep the exact saved position if it still works and use the entrance
otherwise. The cottage book now calls a rental "Your lease" until the
last payment. All 166 `cottages` checks passed including the blocked
corner, an unchanged safe spot and the rental heading.

### Housing review · Save and interface checks

- The Windows x64, macOS Universal and source archives are built from
  `5ba2186` with the private **Starfall Clover Row playtest** directory.
  Source and both extracted game packs passed 166 cottage checks, the
  241 checks of the two-launch controller trip and 16 title and resume
  checks each in Linux Godot 4.7.2. The corresponding Linux release
  template booted the Windows game data, entered solo and continued.
- A separate four-household fixture used the hosted file reader and
  writer through seven payment days. Rotate all four addresses, give
  a neighbour permission to move a lamp, pack a print, expire all four
  leases at 11 am and buy on the last round. Check each wallet, item
  and permission after each reload. The final pass advanced a year,
  withdrew the four prints once and wrote the last of 22 checkpoints.
  All 466 assertions passed. The driver loads after the project's
  autoloads. A previous attempt printed passes alongside a Godot
  compile error, so the runner also rejects error output.
- At 1280 × 720 a private UI fixture opened 34 combinations of pages,
  wallet amounts and roles, including 16-character names. Focus always
  landed on an enabled button. The longest block of terms measured
  251 px in a 266 px space, and the widest button needed 412 of 486 px.
- The earlier town travel checks on this branch verified 672 shortest
  journeys. All 56 directed pairs remained possible under each single
  closure, with 100 longer paths. Tess spent 17,946 of 22,438 ticks
  without a physics body. Four observation points each saw a single
  approach with a maximum sampled step under 0.115 m. Nima delivered
  one set of charts after the detour and two reloads. The ledger replay
  matched 31,014 transitions across 1,125 JSON reloads.

The mixed-pack ENet run passed with one host and three guests. Linux
Godot first hosted the Windows pack, then hosted the Mac pack on restart.
The two quotes for one door, helper, miner, changed seats, revocation
and final purchase all passed. A normal fast-forward push of
`5ba21865d63ff519cdd0bfb4b10b52d2d1a0f47d` was verified before the
next milestone. These checks do not cover native Windows or Mac startup,
different machines, network delay or a physical controller.

| Clover Row archive | SHA-256 |
| --- | --- |
| Windows x64 | `2a6800881bdc5a6b35064c2ac4cada7c23d9162de3db6323a979ffd7a94f7dd4` |
| macOS Universal | `03b261c3950a25588bcf3152af7579d6355b4ac459cf60aa5b2521d985e775e3` |
| Source | `a6160097de690e182912513a52ee1cbbaaf2f6b8504c2e722817539ba88bf7de` |

## 27 December 2026 · Make a living · 0.22.0

The second South Quay step follows the verified housing checkpoint
`5ba2186`. Keep the wider roadmap intact. See the [first shift](STARFALL_HOMES_AND_TRADES.md#9--make-a-living--0220)
and [file map](../room_3d/README.md#quay-stores-file-map).

- One public store keeps a shift from 07:00 to 19:00. Each stable
  identity has a private crate, drying tray, tags, keys, till and recent
  receipts. The host checks every one-use choice against the player,
  counter, day, wallet and terms. A private batch finishing in the
  middle of someone else's purchase leaves that buyer's quote intact.
- Willa's lunch break uses one path in metres and one host deadline.
  The open sign, rain, finite purse, available stock and last departure
  matter. Both sides of the doorway show the same walk continuing into
  the entrance recess. Outside the quay there are no pose packets.
  Willa's spending must agree with the combined tills even after older
  receipts drop out. One real sale unlocks a private note at home.
- JSON reads integral versions as floats. Godot 4.7.2 treated `29.0`
  as equal to `29` but failed array membership against integer literals.
  A furnished 0.21.0 world caught the problem. Use numeric equality
  when upgrading personal stories. Direct tests with both the Underways
  and Clover Row writers passed solo, hosted, backup and repeat load.
  Story 30 and hosted 29 add the shop once per world. Protocol 41 sends
  the small public view and the receiver's private tray and permissions.
- In an early ENet test the host looked for the remote packet stream
  on its own floor. The fixture now checks the local floor directly.
  Four Linux processes then passed stale price, two live last-item
  quotes during private work, offline keeper, helper sale while the
  host stayed in Orchard Mine, reconnect, seat changes, revocation,
  one withdrawal and recovery of a shell.
- The shop run passed 264 checks with eight trading days, two-way
  threshold steps, early tray cancellation, physical shelf changes,
  delivery timeouts, full bags and file recovery. The separate save
  suite passed 64 checks including a damaged hosted receipt during
  a shift. Both sides of a player sale, the purse and the visitor's
  progress returned to the same pre-sale instant.
- The two-launch controller route passed 284 checks, including taking
  earnings, renting a cottage afterwards and reading the note twice.
  The layout check passed 77 assertions on 75 pages, with two extra
  privacy checks. Inspection of Linux software-rendered frames led to
  a higher till sign, lower shelf headers, different packing shed bays,
  a visible allotment of four apples and speech beside Willa.
  A physical pad, audio, native desktop play and remote networks need
  separate review.

### The quay on the map and the ground

- `b71073d` added the first trade. At normal map scale the quay names
  crowded the door markers. In `02b92ed` the labels move around the
  current pin, home, player and visiting friends. The atlas check
  covered the new destinations, 58,399 capsule sweeps on 77 routes and
  2,926 pairs. All 75 home and shop screens at 1280 × 720 had an enabled
  focus target. The tallest terms measured 251 of 266 px and the widest
  choice 412 of 486 px.
- In a rendered controller run a window bar cut through the walk into
  the store. A collision test missed it. Test the actual unbatched
  meshes against the two recesses. Five meshes intruded at each door.
  `f61227b` fits the lower bar and wall course to the ends of the windows.
  The counts are now 0 of 166 at Quay Stores and 0 of 157 at the shed.
  The shop suite now passes 266 checks.
- The full run on `b71073d` caught an outdated capital road mask on its
  last launch. The path was showing correctly because the game was
  repainting it at startup. Rebuild with the scenery scene's
  `--bake-roads` option. `1a72afa` changes 1,310 of 2,115,000 R8
  values, all between x 1–14 and z 141.4–147.6. The new survey matches
  a fresh raster byte for byte. All 65 scenery checks passed. Ten
  daytime and six rainy screenshots at fixed ticks matched the earlier
  runtime fallback exactly. Keep this bake with any edited town survey.

### Additional checks on the review build

These are separate disposable Cloud checks. The small drivers and
results accompany the private review. The source test suite stays in
the repository.

- **An old save at the quay.** Start the original 0.20.0 writer at
  08:40 on the promenade. It writes a slot with a horse, a pin, an inn
  key and chest, unfinished flour and tin deliveries, a Guild horn
  receipt, a reserved find and one lit bell in gallery two. The starting
  balance is 42 Copper and the box has one apple. Use controller events
  from here. Continue, dry and sell for 18 Copper and leave the money
  at the till. Continue again, collect and rent Clover for exactly
  60 Copper. Read Willa’s note twice. The third Continue starts in
  the furnished room with zero Coin. The deed is unaffordable. All
  three disk comparisons matched the original obligations, bell,
  gear and claim. The hosted fixture remained byte-for-byte unchanged.
- **Two namesakes.** Make two New Games with the same name. Use
  controller input to select the saves and revisit each over three
  processes. One has a lease, one settled sale and a note. The other
  has a deed, moved chair and fern at the same address with no shop
  history. Check the other file and its backup after each intervention.
- **A shower and a save.** Stage day two, seed 28, a camera in the
  street and one bag at 16 Copper on the honesty bell at 18:09.
  The real clock sent Willa out at 18:28 and she paid at 18:56.
  Close the game at 19:00:10 and load the file in another process.
  The world tick, rain seed and 21.740 m along the route matched.
  Before the paired doors the longest of 2,041 comparable steps
  was under 2.34 cm. After that change the earlier probe flagged
  3.151 cm and expected a restart in the centre. Tracing the walk
  showed a diagonal step towards the open leaf. The revised test
  computes the sideways curve independently and keeps the original
  rain speed limit along the route. At 60 Hz the maxima were
  2.333 cm forward and 2.117 cm sideways. All 2,044 visible poses
  matched, including the return on the correct side. One bag, one
  payment and one withdrawal across both launches.
- **One year of accounts.** Step the store model to its deadlines
  with four rotating keepers, actual goods, buyers and a helper. Over
  365 days, 5,410 successful actions and 11,420 in-memory JSON reloads,
  reconcile every Copper, apple, bag and shell. All 130,809 checks
  passed. Willa paid for 331 lunches (127 keeper, 94 helper, 110 bell).
  Other players bought 365 shells and 34 of the bags before she arrived.
  On 150 days she needed a further apple purchase to afford her lunch.
  The model kept the last five receipts per keeper and the complete
  totals. This exercises the accounting and weather rules without
  live players or a year of rendered frames.
- **Four households.** Repeat the 22 hosted file checks on the newer
  reader and writer. All 466 assertions passed with four permanent
  titles and four separately returned prints.

### Checking the two private builds

Use Godot 4.7.2 standard `ed1daf0bf` and the matching official templates.
The [build instructions](../HANDOFF.md#private-builds) give the exact
checkouts. The private archives use **Starfall Clover Row playtest**
or **Starfall Quay Stores playtest** for desktop saves.

- `test_source_upgrade.py` passed with the original writers from
  0.13.0 onwards. Eleven earlier versions wrote for 0.21.0. Twelve
  wrote for 0.22.0. Each case reads solo and hosted games with a host
  and three guests, saves the upgrade, verifies the old backups and
  loads again. Keep the 0.19.1 receipts, the 0.20.0 bell, clear and
  reserved find, and the 0.21.0 paid lease, moved chair, print and
  helper key.
- Also used each extracted 0.21.0 desktop pack as a writer. Copy just
  the test fixtures between separate temporary profiles. The 0.22.0
  Windows and Mac data could each read both writers. All four
  combinations passed in Linux Godot. Installed playtests never
  search the other profile.
- Compared the source ZIPs with Git after verifying the private profile
  and bundle labels. All 340 files matched `5ba2186` and 348 matched
  `d2e2733`. Both desktop packs for each version passed a comparison
  of their saved road mask with their own town survey.
- Tested the extracted source and each desktop pack on Linux. The
  menu, solo game, restart, 16 title checks, 166 cottage checks and
  241 controller checks passed on each. Quay Stores also passed 266
  store checks and the 284-check two-launch trade route on all three.
  The Linux release template ran the menu, solo game and resume with
  each Windows pack.
- The 1280 × 720 controller pictures and silent movies used Windows
  game data under Linux with real Godot controller events. Mesa
  llvmpipe drew selected frames at fixed 60 Hz simulation. The
  excerpts sample alternate frames and omit parts of the walk and
  waiting. The separate still tours use directed views and setups.
  Windows x64 executable structure and both Mac slices were checked.
  Native launch, Gatekeeper, pad feel, audio and separate computers
  still need review.

| Quay Stores archive after review | SHA-256 |
| --- | --- |
| Windows x64 | `e61be6ac6a330a5ee44ea5428d86a489ca7de02967a1cba48fb4681f347b0519` |
| macOS Universal | `a580135bce2fd195dc394512525c9e86c803dd4dbf7a0722bf0dc150d6ddeba1` |
| Source | `4cb85687d6738aa0f9e5cda098285e2ab036067c00f9d34a203ebccdb597b8a9` |

### Checking the room behind each door

The same six-piece physical test passed on `5ba2186`, `d2e2733`
and `69e3b83`.
All four owners bought a deed, lamp, fern and cabinet, leaving three
Copper each. Leave five pieces in their suggested locations and change
one. Try each of 357 grid points, four turns and six pieces.

- Of 8,568 choices, 2,266 moved a piece. Six left it in place. The
  other 6,296 were refused and left the layout unchanged.
- Use the real player's capsule to check every physical block and the
  path from the aisle to the foot of the bed and back. For each of
  4,532 chair tests the player had a route in, a selectable chair
  and a way back out from the standing point chosen by the game.
  Of the layouts tested, 1,699 were outside the visible room.
  All 2,266 undo operations restored the furniture and retained title.
- This separate test took 489,144 capsule sweeps on each early build
  and 485,206 after the chair changes. Fallback searches went from
  4,624 to 4,590. It checks static clearance for one move at a time,
  with all four rooms loaded for physics. It does not cover every
  arrangement, animated movement or people crossing paths during a turn.

### Earning a key on foot

These extra controller routes use New Game and Continue in temporary
profiles. They leave the character, world clock and inventory to the
game, including the walk across the river.

- **The Citizen’s second apple, 0.22.0.** Dry the starting apple, sell
  it to Willa for 18 Copper and leave the money in the till. Continue,
  collect and rent Clover. Read the note twice. Pick up an apple in
  the flowerbed and take it to the oven at the Honey Loaf. Serve the
  biscuit at the Stag. A third launch found the original lavender,
  one lunch, one supper, a paid lease and 558 Copper. The sale and the
  old supper job paid separately. No Guild card.
- **Five shells, both versions.** Spend the starting 5 Gold on a
  20-space Item Box, three pocket journals and a courier bag. Walk to
  the bank just north of the harbour pin. The Adventurer had no Coin
  for all five pickups. The eight waits between shells took 20.004 to
  20.016 real seconds across the two checkpoint runs. Enter Ink & Quill,
  use the ordinary counter and sell five shells at
  12 Copper each. Cancel rent once and confirm the second time.
  The next launch started in Clover with the lease, 0 Copper, four
  journals, the bag and the original biscuit. Walk back outside.
- The first harbour route stopped 0.53 m short of (26, −4). On
  `1a72afa`, the player's slide collisions confirmed contact with
  Toma at his street desk at 10:39. A short turn via (24, −2) got
  through. This detour is still useful in the standalone 0.21.0 game.

### A clear approach and a readable receipt

- The static atlas sweeps omit pedestrians. Before `d2e2733`, the
  route passed 0.12 m from the centre of Toma’s usual spot on the
  way from the shore and 0.51 m on the way out. Apply the existing
  preference for a clear lane at his desk when preparing the walking
  grid. All eight new checks pass at 1.60 m, both ways from the shell
  bank, harbour, Clover Row and Quay Stores. The controller trip then
  passed by following the map, including sale, rent and Continue.
  A second, rendered controller trip recorded 1.65 m of clearance
  from the standing spot. The wallet went from empty to 6 Silver at
  Ink & Quill and back to empty on getting the key at Clover.
- A guest screenshot exposed the party badge covering Fullness, even
  when the warning was urgent. This also affects 0.21.0. Anchor it
  to the left of the needs display so both move together. Check all
  four seats and the warning. A receipt also distinguishes a sale to
  another player from a lunch the keeper, a helper or the honesty bell
  served. Show the till just after the payment and its balance now.
  The new layout suite passed 96 checks across 82 sheets at 1280 × 720,
  with maximum terms height 251 of 266 px and choice width 412 of 486 px.

### Full regressions from the playable commits

Imported a clean Git archive for each checkpoint in Godot 4.7.2 on
Linux. Ran `node tools/astra/check.mjs all` in disposable profiles.
Keep the early combined run, the clean run before independent review
and the final combined run separate. Each uses the returning visitor
checks from Clover Row. The combined game also has the baked quay.

| Version | Code | Suites passed | Godot launches | Printed passes | Failures |
| --- | --- | ---: | ---: | ---: | ---: |
| 0.21.0 | `5ba2186` | 67 | 81 | 6,760 | 0 |
| 0.22.0 | `1a72afa` | 71 | 86 | 7,441 | 0 |
| 0.22.0 | `ac14443` | 71 | 86 | 7,469 | 0 |
| 0.22.0 | `0e1d5f1` | 71 | 86 | 7,602 | 0 |
| 0.22.0 | `69e3b83` | 71 | 86 | 7,605 | 0 |
| 0.22.0 | `bdf4348` | 71 | 86 | 7,662 | 0 |

Lodge reports only its failure count. These totals exclude separate
network, upgrade, package and review checks. All runs include the
journey, residents, keeper, traffic and living checks, all 56 ordered
town pairs with each of 11 links closed in turn, the Guild branches
and the Underways. They also cover the Stag, stable, maps, camera,
shops, doors, combat, habitats, weather, slots and scenery.

### A clear run at the inn

The first full run of `d2e2733` stopped at launch 44 on the old
`stable` assertion about the inn wall. An unchanged repeat passed.
The first temporary profile had already closed, so we could not
recover the exact collision. Two separate checks found a problem
with what the fixture was testing.

- After the cart lane and bank rides, the check placed Honey at
  (−2.70, 1.21) in the square. With weather seed 713 on both
  `c375a7f` and `d2e2733`, a passing resident was only 0.59 m
  away. The horse capsule alone has a 1.22 m radius. The collision
  slid Honey sideways and she finished at (−1.72, −3.89). The old
  check passed without contact with the inn.
- On 120 earlier approaches without the long ride, no final capsule
  overlapped a street body. With a clear path, holding the gallop
  for the original 33 ticks and then slowing reached the expected
  position. Recording only while holding the button missed contact.

The fixture now waits for the lane to clear, holds the run for 48 ticks
and checks the building hit, mounted clearance and stop position. Seed
713 waited 138 ticks, then hit the sill and stopped at z = −4.319 m,
within 1 mm of the predicted −4.320 m. The fresh profile needed no
wait and passed all 80 checks too. The game keeps the same movement,
pedestrian traffic, walls and horse physics.

### A sale, a chair and an unfinished gallery

Four local Godot 4.7.2 processes on Linux ran the unmodified
`--trades-packs` and `--homes-packs` tests with the two extracted
0.22.0 game packs. Both passed, including a till race, the absent
keeper, two players trying to rent one house, a helper, revocation,
reconnects and a change of seats. The host first used Windows data
and then Mac data while the guests used both.

In a separate two-session check, the host staged an open Orchard Mine
and a defeated sentry. Ring one bell. The first attempt pressed Use
again during the lift’s input guard. Keep the same interval as the
Underways test before ringing. Stage the other three at the quay
and the long transfers between buildings. Use controller events for
the deals and the cottage visits.

- One guest buys a 10 Copper apple, dries it and lends a shop key.
  Set the bag to 18 Copper. Rent Clover and give the fourth player
  a visitor key. Move a chair while the helper works in the shop.
  Keep the chair preview and the customer’s order open together.
- The helper served Willa. Repeating the answer had no effect. The
  original chair choice still worked. The visitor saw it move and
  had no access to the private note. The helper had no home key.
  The host saw no remote shop, cottage furnishings or customer
  animation underground. The first file showed 430 Copper, 60 in
  credit, 18 in the till and one lit bell.
- Close the world, switch packs, rejoin in three different guest
  seats and check the clock before it resumes. Cancel one deed and
  buy on the second offer. Return to the shop, collect once, try the
  answer again and hand back the shift. The second file showed
  88 Copper, 420 paid, zero in the till and the same bell. Both
  files had a single lunch with the original sale timestamp.

### Losing a buyer at the counter

The first guest picture run tried to give two windows the mouse on
one software display. Use separate virtual displays. The next run
forced the fourth player's first rendered frame with the offer
already open. On llvmpipe, 53.847 seconds elapsed between the log
lines surrounding the capture. The host lost that player. The test
later timed out and tried to read the missing seat. Rendering the title
before joining and reusing only the graphics caches in new profiles
put the initial cost before the connection. The earlier successful
run spent 10.799–13.751 seconds on two forced title draws per visible
client. These are software capture costs. A first visit on actual
hardware and a slow join across machines still need checking.

Add a guard after a failed wait and a separate network test in
`ac14443`. Shut down the fourth peer on the purchase screen. The
host forgets the slip. Readmit the same customer with a fresh process
on the same price, open a fresh offer and send the old reply. Go back
to the shelf and read the price again on the same reliable channel.
The host checked the original wallet and empty bag, identical seller
ledger, unchanged stock revision and a fresh slip. The original test
then changed the price, refused the stale answer and sold one last
unit between two buyers. The absent keeper, helper sale, restart and
withdrawal still passed. The two new tests and the small launcher
change do not change the game or the exported files.

### Earlier four-player routes on the combined game

On the clean `1a72afa` source, 12 runs of
`node room_3d/party_check.mjs` passed in sequence. The same computer
ran the Linux host and guests over ENet. Each player had a disposable
profile. Use these as separate commands, one switch at a time.

| Switch | What survived |
| --- | --- |
| `--trades` | Two quotes for the same last unit, a helper sale with the keeper away, reconnect, restart, private balances and stock. |
| `--homes` | Contested lease, a shared room, helper, revocation, new seats, a player in the mine and one purchase. |
| `--depths` | Two shafts, three occupied floors, bell relay and one vault share per delver. |
| `--branches` | Four Guild records, contention, escort and personal collection after a seat swap. |
| `--guild` | One tin at two desks, an offline payout and one sale across two restarts. |
| `--living` | Four views, the last observer leaving, a stopped world, a guest changing seats twice, one repayment and a private confidence. |
| `--relay` | High Pass and Old Road, midnight on the road, reconnect at Tideglass and two claims on a single sale. |
| `--keeper` | Actual herd contact, no witness, two rescue attempts, one rescue remembered on return. |
| `--wild` | Guest-only terrain, a late join, separated groups, rescue and correct reward on re-entry. |
| `--suncrest` | Guest collision, lamp, rain, a mid-road reconnect, four separate towns, a full box and one saved payment. |
| `--combat` | Four kits, no PvP, missing packets, repeated commands, guarding through a disconnect and a clean return. |
| No switch | Party capacity, reused seats, a renamed guest, duplicate key rejection, trade interrupted, private bags, pickup time left, four horses, the hospital, chart, supper, origins and a new morning. |

Separate computers, network latency outside the local machine and
assembly of a group with real player profiles still need playtesting.

## 27 December 2026 · South Quay review

The first clean review run at `ac14443` passed 71 suites over 86 launches
with 7,469 printed passes. Its twelve separate ENet scenarios passed too.
Those tests missed some interactions between the new systems and existing
menus, saves and collisions. The combined checkpoint `69e3b83` includes the
changes below. The older Clover Row runtime stays at `5ba2186`.

### One decision and one checkpoint

- `1c5eaac` rejects a checkpoint whose version predates fields it already
  contains. Lowering the number on a funded character used to clear stock
  and then the lease while retaining both charges. Solo and host now
  recover the intact backup. The real 0.20.0 and 0.21.0 writers have no
  later fields. Continue also restores remaining gathering waits. A second
  free apple after a six-second reload used to beat the 20-second wait.
- `8a79106` declines a late reply if another page already owns input.
  Previously a 60 Copper lease could be accepted behind the map. Try
  opening the map or Item Box immediately after a guest requests a quote.
  The host must release the ticket. A visitor losing a key during a trade
  now closes the offer for both parties. Replaying a signature costs
  nothing. `3d63f84` keeps save notifications with connected peers.
- Test all four leases expiring at 11:00. Settle all four in one
  publication and one checkpoint. Repeated rotations had replaced the
  pre-checkout backup. Simulate a refused write during a payment. The
  persistent warning must remain above the receipt on solo, host and
  guests. A successful retry clears it. An unsaved change can still be
  lost if the game is closed before retry.
- `0e1d5f1` also guards a synthetic capacity boundary. Seed a keeper one
  sale below the integer receipt limit. A player buys one of two bags
  while Willa waits for the other. The host sends her back without a
  charge when the books fill. The last sale and remaining bag now pass
  save validation. Older earnings must fit the number of earlier sales.

### Chairs, doors and neighbours

- `04baed0` checks a connected landing and sweeps the actual approach.
  Try the rush chair at `[10,6,0]` with the cabinet at `[7,8,0]`.
  A clear standing point had been a dead end. A rear approach between
  objects could also go through the chair. Edits now update physics
  transforms before another interaction in the same tick.
- A separate seed 74246 generated 6,000 rooms with six moved pieces.
  It caught 13 cases beside the mat at `[±3,8,0]`. `d27b482` keeps the
  latch in the central strip and lets either arm of the chair work.
  The repeat passed all 12,000 sit and stand actions, 23,668 landing
  checks and 1,896,479 capsule sweeps. 4,500 layouts were outside the
  visible room. Sampling does not cover all possible arrangements.
- `b4366b8` shows where apple payments go, resets Willa's model between
  visits and makes room for a reader at the shelf. `1479456` covered
  the aisle. A player waiting at the old single doorway could still be
  only 0.41 m away. `3692dff` gives the store a pair of doors with an
  unbroken gate. Each player must use the latch, even with Willa walking
  through. Only the local drawing steps to one side. Her route clock,
  price and record stay the same.
- At 60 fixed ticks per second a forward walk in both directions met
  Willa on the threshold with 1.11 m between centres. Across 540 staged
  passes in both directions and both weather speeds the smallest gap
  was 0.953 m with one stationary reader. Two player radii total 0.94 m.
  Several people turning together in the doorway still need playtesting.
  The full opening remains clear of all 166 streamed shopfront meshes.

### Keeping the street close

- In an instrumented run, an old market stall build took 12.275 ms on
  the eastern approach at Low and 26.023 ms going west at Medium.
  `97a24f3` uses the existing prepared fruit and bread models. The
  five placements and their collision shapes stay put.
- After an indoor stay, the street behind the door had zero active
  cells. Opening your own latch now prepares just the nearest cells.
  The repeated probe saw 9 for Clover, 9 for Quay Stores and 8 for
  Ink & Quill at each of Low, Medium and High. Cancelling the exit
  retires them. A diagnostic Medium exit still had a 41.698 ms interval
  near the carousel. These traces include instrumentation. See the
  [separate clean measurements](performance/2026-12-27-south-quay.md).

### Desktop identifiers

The original ZIPs used the correct runtime, protocol and save folders.
Windows still listed Guild and 0.19.0 in file properties. The Mac
bundle still reported 0.19.0 build 19. `6e75827` stamps the staging copy
from the game version. The checks read the numeric and text fields in
the actual Windows executable and the identifier and both version
fields in the actual Mac app. Three Python tests, both old ZIP pairs
and a wrong-mode invocation exercised the guard.

Rebuilt the historical Clover Row game with those packaging changes.
All 341 entries other than the cover note and export preset in the
source ZIP stayed byte-identical. The only preset changes were the
five OS label values. Both desktop packs passed the original home
checks and a mixed four-process session in Linux Godot.

| Refreshed Clover Row archive | SHA-256 |
| --- | --- |
| Windows x64 | `bd058df97fcd87cd432633806127f2c65785f1841c9b92e47451a3e1d21b1159` |
| macOS Universal | `5d537bd84c9a5289da94d7630a793a9890e90ec90b302b606ec21ea47ebc9626` |
| Source | `24c326000d80aa9b01dcd492ce79f1c40ac89e44a5cca3f94a0afafa3c2eea11` |

### First steps back into town

The first 71-suite pass after the fixes on `0e1d5f1` produced 7,602
printed passes in 86 launches in 28 minutes 58 seconds. It still made
sense to test a longer indoor stay. We compared `ac14443` and
`0e1d5f1` over 36 clean launches, alternating the two games, the three
view distances and the first of three addresses.

- In 108 staged exits, opening the latch prepared the expected street
  cells and walking out saved over the correct backup. With a window
  of 100 steps after crossing, steps over 16.67 ms fell from 53 to 27.
  Slow crossings rose from eight to fourteen. One visit to Ink & Quill
  had a 108 ms step 39 ticks after crossing. The cause remains open.
- Sorting by the first room after a fresh launch exposed a pattern
  hidden by the averages. At Clover the fourth step outside and at
  Quay Stores the fifth exceeded 16.67 ms in 11 of the 12 first exits.
  The same steps went over once in the 24 later exits.
- Traced the cost of individual builders in a separate 18-launch
  experiment. The first Clover exit was rebuilding Tide & Tea on that
  fourth step. The first store exit was assembling six carousel horses
  on the fifth. Both were on the far side of the green. This cost
  arrived just as the player walked back into town.

`69e3b83` prepares three meshes during loading. It still registers the
café signs, lights and rotating platform only while their cells are
present. Both new and old scenes had 9,534 café triangles and 8,896
carousel triangles. A geometry check compared triangle positions to
the nearest millimetre, normals to hundredths, vertex colours and
emissive flags. The four labels and three glow positions also matched
at the first visit and after unloading and returning. Checked staged
1280 × 720 views in daylight and evening rain, the moving platform and
reduced motion. The low manual camera can still sit behind the awning
of a nearby stall. Turn towards the carousel from the path or raise
the angle.

In the diagnostic runs, assembling the café front on the fourth
step at Low, Medium and High took 14.83, 13.46 and 19.93 ms before
the change and 0.30, 0.34 and 0.31 ms afterwards. The carousel on
the fifth took 14.34, 13.58 and 14.61 ms before and 0.17, 0.17 and
0.24 ms afterwards. These are individual job times in fresh processes,
one per setting at each first door. The trade-off was 1.17 MiB more
Godot static memory at startup. Median elapsed time adding the room
to the scene tree went from 4.15 to 4.32 seconds across nine trials
per build. The test settings also showed occasional slow jobs at High,
including the stable and flour wagon.

The [final measurements](performance/2026-12-27-south-quay.md) use a
separate set of quiet launches. Both room placements get the same
outdoor settling time. Either can go first. A second test opens the
latch and walks outside for real. The first 100 steps were sometimes
too short to see all of High load. This test follows the next 240
steps and checks that all requested scenery arrived.

Across 54 matched pairs of exits, 37 had a lower p95. Post-crossing
steps over 16.67 ms fell from 82 to 28. Median crossing time with
a save went from 12.53 to 14.47 ms. The worst combined crossing
was 60.87 ms at Clover. The slowest outdoor step in the combined
waterfront comparison came on a Medium return, at 108.67 ms.
One first exit from Clover at High accounted for 14 of the 28 late
steps after crossing. Check these on a PC. There were no simultaneous renders, imports
or other game checks during these measurements.

### Counting faces on the signs

The full run at `69e3b83` took 29 minutes 16 seconds, with no
warnings or errors. The scenery check printed nine additional passes.
Its town counterpart printed six fewer. After the change to the café,
the three enamel signs share a parent. Godot gives duplicate siblings
automatic names. A name prefix picked up only one of them. The same
test had always counted just the first of five direction posts. All
three café signs were still present and the independent geometry
check saw them.

Check the post position, board, text, side, facing and draw distance.
For the café count the actual shop name. Require three when loaded.
The separate scenery check visits in High and verifies the lettering
after reloading. The new town check passed 560 assertions against
the development game and again with both extracted desktop packs.
At each setting the test checks the 20 post faces and three loaded
café signs against the Low, Medium and High draw ranges. It checks
properties immediately after changing settings. The separate
scenery check waits for the stream. Only the test changed in
`bdf4348`. A fresh run took 30 minutes 17 seconds across 86 launches
with no warnings or errors. All 57 additional passes came from the
town check. Every other suite returned the same count. The three
archives use `69e3b83` and exclude the checks.

### Four players after the review

The clean source at `69e3b83` passed all twelve network runs in
the table above. Each ran separately on one Linux machine with a
host and three guests. The controller sequences, disconnects and
restarts use real Godot processes. Some situations start with a
deliberately staged time, inventory, mine or position.

- `--trades` lost a buyer while the price was on screen. The old
  reply failed after the same guest rejoined at the same price.
  The new price and last-unit race left one sale. Three seats
  changed. The keeper still had their earnings and spare goods.
- `--homes` refused a write during the simultaneous leases. The
  warning persisted until the host restored the checkpoint path.
  Only one lease was charged. Revoking a key during a confirmed trade
  closed it on both screens with no transfer.
- `--living` brought P2 back as P4 and later as P2. The same
  character kept the confidence. The shared delivery time and wages
  stayed put. In `--relay`, four observers followed Tess between
  11:31 on day one and 02:36 on day two. Their view settings gave
  draw distances of 37, 49, 43 and 49 m. The largest step in those
  four observed stretches was 0.171 m. After reconnecting, the
  returning guest watched her walk into Tideglass at 03:46.
- The `--keeper` injury and aid times survived the last observer
  leaving. `--suncrest` covered the shared lamp and a split across
  four towns. `--depths` ran three occupied floors across two
  shafts. Guild and branch rewards stayed personal after the swap.

Built the private archives on Linux with the official 4.7.2
templates and `build_playtest.py --trades --party`. Checked the
Windows version, both Mac architectures, bundle fields and the
executable bit. Each extracted game, including source, ran its own
menu, solo and resume checks, 219 cottage and 324 store assertions.
The store, home and starting controller routes ran across two launches
each with 284, 241 and 16 passes respectively on each game. A Linux
release player ran with the Windows data. The four initial mixed-pack
runs covered trades, homes, depths and branches, starting on the
Windows pack and resuming on the Mac pack. These are Linux runs.
The Windows executable is unsigned, the Mac app has an ad-hoc
signature and native operating system prompts remain untested.

The follow-up ran `--guild-packs`, `--wild-packs` and `--packs`
in that order from the verified archives. All seven mixed-pack
scenarios passed. The extra two-session mine, cottage and counter
test also passed on these packs. Before the restart the keeper had
430 Copper, 60 in rent credit and 18 in the till. After changing
seats, buying the deed and withdrawing once, the balances were
88, 420 and zero. The same bell in Orchard Mine stayed lit.

### Checking the final packages against previous worlds

- Ran `tools/starfall/test_source_upgrade.py` with all 12 historical
  writers from 0.13.0 through 0.21.0. Checked the solo slot and
  four saved characters, backups and a second load. Also ran both
  0.21.0 desktop writers against both 0.22.0 readers on Linux. The
  four combinations retained the previous files. The separate
  three-launch 0.20.0 walk above passed again with 42 Copper in
  the wallet, 18 in the till and zero in both after renting.
- The 340 staged game files for Clover and 348 for Quay Stores matched
  their commits after accounting for the playtest profiles and desktop
  labels. Each of the four extracted PCKs agreed byte for byte with a
  fresh draw of its 2,115,000-byte capital road mask.
- Repeated the 365-day account check, the 22 household files and the
  staged shop visit with 1,041 scheduled journeys. With four distant
  observers the latter took 2,606 simulation steps. The visit changed
  state four times. The largest private update was 492 bytes. No shop
  interior or customer animation was active here. The till settled
  exactly once, including after restoring at the same tick.

### Seeing a change from the other side

Repeated the mixed-pack shop and cottage sessions with live guest
views at 1280 × 720. The renter stayed seated as the helper turned
the other chair. Both saw the new layout. After the restart in
changed seats the owner recalled the key while the helper was
looking down at the floor plan. The helper returned to the street
with the walking camera restored. At the shop a customer saw the
bag leave the shelf while the keeper was disconnected. The keeper
came back to 28 Copper in the till from two sales, a gain of 10
after buying the goods. The spare shell stayed theirs.

The door check replayed one pending order past a stationary reader
at 135 positions in each direction, in rain and dry weather. All
540 walks crossed in view. The closest centres were 0.953 m apart
against a required 0.94 m. The host order, stock and money stayed
unchanged during the replays. The two moving passes in the wares
suite exercise a real player and the latch. A crowd changing
direction on the sill under network delay still needs a live test.

Reviewed the two walks, the harbour sale, the rain and the guest
views in Godot with Mesa software rendering. The recorded shop
walk used the Windows pack on Linux with controller events.
The avatar can obscure two shelf labels at close range. The low
manual camera can look into a stall canopy near the carousel.
Check those views on a real display along with the first outdoor
turn, audio and stick response. These renders were separate from
all performance trials.

## 27 December 2026 · Welcome · 0.23.0 technical preview

**10A, 10B and 10C** are ready for a private look on
`phase10/welcome-and-interface`. Work began at the reviewed Quay Stores
handoff `5c9abd3`. No story starts, no new requirement was placed on an
existing activity and the save schemas and network protocol are unchanged.
See the [opening and controls](STARFALL_OPENING.md) for reproduction steps.

### A morning in Starfall · `1a1adc0`

The start prompt, crest and title are native controls over a
45-second film. A lightweight scene uses the directory index to decide
whether to offer Continue. Only the game can validate a save, open a
host, register a guest or commit a new character. The title accepts the
first fresh confirm and holds the gesture until release. Return from play
goes directly to the menu. The same prompt works on the in-game still.

Recorded the real town, bridge, Suncrest ride, Orchard Mine, cast,
Sleeping Stag supper and evening rain, including one continuous sky
take across the seam. The camera, mine entrance and starting places
are staged. The four rigs around the table are posed for this shot.
The separate co-op results below use live peers. The edit uses the
game's credited Harvest Season music and nine environmental sounds.

* The full shoot wrote 1,510 1280 × 720 frames with handles. A second
  capture reproduced 114 sampled marks and all ten audio inputs.
  Water, rain, sky and background movement vary between shoots.
* Both review MP4 and Theora decode to 1,350 frames at 30 fps.
  At 160 × 90, the RMS pixel difference from the last Theora frame
  to the first measured 6.42 against a median of 8.31 for consecutive
  frames. Both stereo Vorbis loops contain 2,160,000 samples per
  channel at 48 kHz. The measured combined peak was −8.86 dBFS.
* Godot wrapped from 44.983 s to 0 s twice on each of the three
  extracted games. The title kept 15 nodes with no world running or
  save created. Enter worked at 0.65 s and 23.5 s. Tests also confirmed
  a click before loading, A on the wrap, held inputs, focus changes,
  simulated pad replacement, reduced motion, Low quality, a missing
  film and a simulated decoder stall.
* At 1280 × 720 the median first readable screen took 1.945 s for
  Welcome and 69.559 s for Quay Stores over three runs each. Enter to the
  new menu took 59 ms including pixel readback. The game loads the
  town when you start playing. These are software rendering times.
* Under real-time playback the film wrapped twice in 89.99 s. On
  the Dummy driver both tracks were 1.49 s behind the video at the
  second wrap. A separate 44.1 kHz recording of Godot's output buses
  found no silent gaps at either join. Music and ambience wrapped on
  the same samples. The default master peaked at −13.87 dBFS. Please
  listen across several loops on actual speakers.

### Before play · `ea8a594`

The first menu says **The main story is entirely optional.** It explains
that the story is still in development. The note, creator details,
About and Playing together remain available before entering a slot.
The opt-out is local to the device. F2 or Start shows a host's private
address. Players with several adapters can page through the available
addresses. The test uses loopback and synthetic extra addresses.
There is no new matchmaking or remote hosting service.

### A room, a road and a conversation · `76d5321`

Paired corner panels reserve space for directions, the purse and
needs. The walking map sits above the compass. A conversation clears
the map while leaving the corners visible. A short greeting and talk
prompt give way to a speech bubble, a role mark and a separate sheet
of answers. The page controls read long text without committing an
answer. The check at reception compares live controls against the
agreed [C3 measurements](STARFALL_OPENING.md#how-the-composition-works).

* In Mossbell a scrollbar left the second reply a few pixels too
  narrow, so it wrapped into a clipped line. Sizing the list against
  the full available width fixed it. Checked before and after Bryn's
  handover, with the price and the promise in the same list.
* The compass once quoted the walk to the next turn against the name
  of the final objective. At the bakery the arrow still points to the
  turn in 6.4 m and the readout now rounds the full 127.5 m walk to
  128 m. The evening test also caught a shortened line that lost the
  optional checkout reminder. The table note and key status now agree.
* At the closest bakery angle, Toma can cross in front of Mara.
  This camera temporarily hides the passing model and restores it
  when the conversation closes. The timetable and collisions continue.
* Each of four window sizes passed 156 checks and ten readbacks.
  The game drew native 1280 × 720 and 1920 × 1080 images. The 1024 × 768
  and 1680 × 720 windows used the existing fitted 16:9 areas of 1024 ×
  576 and 1280 × 720. Tested 80%, 100%, 125% and 150% sizes, extreme day
  and purse values, camera changes, a long letter, nineteen replies,
  disabled offers and a save warning across the map and pause menu.

### Reproduction and limits

The 10A and 10B checks each used an export of the staged Git tree
before the next milestone. 10A passed the two-wrap windowed film,
49 opening, 85 character and 53 slot checks. 10B repeated the film
and opening checks and passed its 65 welcome checks. The final welcome
suite also protects a newer solo file and a damaged hosted game. They
are refused without changing them.

Two assumptions in the old test drivers surfaced during regression
checks. The Road book now loads when opened. The living and keeper
checks now use each guest’s menu reader and load the Road book
script directly. The oven check used to look for the words “Talk to Rue”
on the button. It now requires the **A Talk** pill and Rue's selected
name in view before it confirms, then checks the reply and promise
as before. `b04265c` updates only these external drivers.

* Both passes covered 75 test groups and 92 Godot launches each.
  They matched at 8,179 passing output lines per pass. A disconnect
  interrupted the combined repeat. The first 32 completed groups
  had exit checks and a following launch. We ran the interrupted
  delivery group again in full and finished the remaining groups
  individually at `b04265c`. The processes in each restart test
  share only that group's disposable profile.
* Thirteen source ENet scenarios ran on loopback, including the full
  welcome flow and changed seats. Three restarts are particularly
  useful here. One test preserves the first helper at Fern Hollow.
  Another follows the same guest through P2 → P4 → P2 across three
  days of introductions, promises, a receipt and a confidence.
  The third follows Tess across the High Pass and midnight.
  See [the measured walks and costs](performance/2026-12-27-welcome.md).
* The controller post route followed Rue from Ink & Quill without
  moving the player by script or editing the clock. It saved on the
  hill, restarted through Continue, reached the oven ahead of Rue
  and watched the 17:45 coach on the return. The closure matrix
  passed all 672 cases. The stock and shift checks include a late
  load from the forge and an alternative counter attendant.
* Four observers more than 600 m apart kept four travellers in physics
  and one in view on the host. At 17, 529 and 1,041 travel records the
  host dispatched 23, 1,234 and 2,439 events in 1,800 ticks. Timed host
  p95 was 3.200, 3.525 and 4.492 ms. The scheduler alone took 0.021,
  0.070 and 0.147 ms at p95 over the next interval. The larger trials
  used synthetic journeys. None triggered a new route search during
  sampling. Four separate paired rounds against Quay Stores showed
  substantial variation in both builds.
* During 10C, thirteen earlier source builds from 0.13.0 through
  0.22.0 wrote solo and four-person saves for the upgrade tests.
  These ran before the last presentation changes. The final Quay
  Stores data packs wrote new examples for both Welcome packs.
  All four pairings passed, including old backups and the second load.
  The three playtest ZIPs share a dedicated profile name.
* Extracted source, Windows and Mac data each passed menu, solo,
  resume, 49 opening, 75 welcome, 156 interface, 69 graphical film
  and 19 controller checks. Each desktop pack passed another
  16 keyboard and mouse checks in a Godot window. A fresh source
  extraction deliberately omitted the OGV. The High setting fell
  back to the still, honoured music mute and a separate ambience
  level, and accepted held A without creating a save.
* Eleven additional four-player sessions ran on extracted data.
  Eight mixed Windows and Mac data and switched the host pack at
  restart. The others covered the courier with each pack and combat
  with Windows data. Seven longer input-only controller routes switched
  packs between New Game and Continue. They passed 1,112 checks over
  14 launches for the tin delivery, escort, gathering, mine, home,
  shop and post.
* The private Windows x64 player is unsigned. The Mac app has an
  ad hoc signature and no notarization. The archive tests checked
  Windows version resources, Mac executable permissions, both Mac
  architectures and the dedicated identifiers. Both PCKs contain
  identical game data. A Linux release template ran the Windows
  pack through menu, solo and resume. Cloud disconnects interrupted
  the first suite and export runs. We verified the stored archive
  hashes and repeated unfinished tests. Only completed runs count.

All measurements used Godot 4.7.2 in Linux Cloud with disposable
profiles. Graphical checks used Mesa software OpenGL and a virtual
display. Controller, keyboard and mouse inputs were injected. Test
routes may set up speakers, time or player positions unless labelled
input-only. The Dummy audio driver allows checking buses and playback
positions. These checks leave native Windows and Mac startup, real
controllers, hotplug, scaling, first outdoor frame times, listening to
the mix and co-op between separate devices for personal review.
There was no publication, protocol change or additional story work.

## 28 December 2026 — Oak and the road · Cloud playtest

The private branch starts from Welcome `91bf079`. The separate worktree
and disposable Godot profiles keep that build, its saves and its review
files intact. The aim is a morning at the Stag and a self-directed ride
to Tideglass or the mine. Story writing, more buildings and changes to
the online starting paths stay outside this pass.

Before any game edits, Godot 4.7.2 on Linux passed the 39 `mine` checks,
including the second launch, surface return and loot. There was no audio
resource error in this run. This leaves the Windows shutdown report open.

### A confirmed arrival, a key and a morning

* In 0.23.1 the live character stays on screen for a solo confirmation.
  A fresh save starts as an Adventurer in Oak with a key, supplies and no
  pinned job. The camera starts manual and remembers a change to Assisted
  in this slot. Saving a sound setting cannot overwrite the old device
  choice. A cancelled draft creates no slot. Co-op and undecided legacy
  visits keep the register. The film keeps its title and start hint. The
  welcome still explains optional story. Wallet totals stay in the HUD.
* The solo-only arrival record stays out of hosted snapshots. Story 31
  and hosted 30 carry the actual checkout day and the fraction of hunger
  already spent. Protocol 42 keeps older clients from misreading the
  changes. In the migration I guarded against resetting shop tills from
  0.22 and 0.23. A damaged version beside new fields triggered a failure
  in the first run. The corrected reader rejects it and tries the backup.
* Returning a key releases the bed. Luggage and today's included roll
  remain available. The kitchen and the table share a day stamp. The
  server honours a roll accepted by 10:59:59 on the same day. A new stay
  cannot buy a second breakfast. First-day solo outings can keep the key.
* A mounted rider spends half a walking second per second, including at
  a gallop. The tick splits at the sprint limit and at empty. In the
  60 Hz test, 60 seconds cost 5 / 6.25 / 2.5 / 2.5 percentage points for
  walk / sprint / ride / gallop. A 67-second gallop cost 2.7917, including
  the fraction saved for next time. Empty still starts a real 180-second
  grace period. This tests elapsed time independently of the road.

Godot headless passed opening (63), slots (59), character (89), welcome
(75), interface (159), saves (85), evening (107), needs (65), lodge and
the previous dining regression (111). These include injected controller
and keyboard events, a held confirmation, Back on Leave, two launches and
a Citizen save. Shortening the key action brought reply width back to 298
at 1280 × 720. The report below covers the later change to seated service.
The old source writer check now imports one historical version at a time
to keep temporary disk space bounded.

The controller mine route also passed twice through the new title, with
a save between launches (38 checks). Leaving no longer requires a desk
detour. This is why the input sequence differs from the 39-check baseline.
There was no shutdown error on Linux in either build.

### Last bite at the table

* Checkpoint `379712a` and its staged runtime passed all fourteen source
  migrations (0.13.0 through 0.23.0, including the original Welcome tip).
  Each used the actual earlier writer, a solo record, host plus three
  saved guests, a preserved backup and a second load.
* Bea, Mina and Juno now set down a dish before the clock for eating
  starts. The three existing gestures share a 2.5-second interval with
  a small marker over the serving. Food shrinks separately from the
  crockery. The last bite checks the seat, guest, ticket, day, money and
  fullness again. It charges and restores together, clears the plate,
  plays a quiet bell and leaves the player seated.
* A plate is a pending order until the last bite. Standing early,
  disconnecting or closing the game drops it without cost or benefit.
  Only a completed meal is durable. This avoids restoring an occupied
  seat for another guest after a restart. Kitchen offers rotate after
  use and when someone stands. Guests receive progress and an offer
  number with the existing service positions. They cannot report elapsed
  time, a price or an entitlement.
* `dining` passed 145 checks, including four concurrent orders, cancellation
  before delivery and during a drink, a save during service and another
  order from the same seat. Breakfast roll, pancakes, toast and lemon tea
  with biscuits each measured 2.50 s in the 60 Hz test. `supper` passed 161
  and `needs` passed 65. Four-process checks and visual review follow.

## 28 December 2026 — Oak and Road, boarding and basic kit

* The first solo guest at the Stag can use the Whistle tab immediately.
  A voluntary pin leads to the west road. Each horse has a preview and a
  separate permanent choice. The credit belongs to that solo arrival,
  even after checkout. A paid owner keeps the same horse. Hosted and
  older characters keep the 8 Gold offer. The personal horse field
  remains the single record of ownership.
* Cinderbell uses the existing equipment controls. The permanent Item Box
  card draws or stows that sword where permitted. It never puts the
  sellable costume accessory into stock. No drawing indoors, in towns or
  while mounted. Legacy and hosted players still have the free loans.
* The four-process ENet campaign passed after the dining changes, including
  an order from another client, replay rejection, a new day, a restored
  host and a guest changing slots. Stable passed 131 checks, with all four
  choices, full bags and both 0 and 500 Copper. The waypoint resolves to
  (-138, -25), the walkable cell 0.4 m from the named mark. Combat passed
  232 checks with both camera modes, safe zones, the starter and the
  version 21 loan kit. Bag passed 568. These were simulated input and
  headless engine runs. Long-distance riding and visual review follow.

## 28 December 2026 — An affordable meal on every road

* The Stag retains its seating, soup and breakfast service. Its dining
  table also sells the existing fruit loaf. Suncrest uses its communal
  oven. Each of the six other regional squares has a small, locally
  streamed stall, a price sign, lamp, pot and loaves beside the existing
  market. One Silver buys local fare even under a stock delay. Hot dishes
  give way to packed portions from 20:00 to 06:00. A second option packs
  a fruit loaf for the road. The host checks identity, location, current
  offer, time, balance, fullness and space where applicable.
* R3 or F on the map previews the nearest reachable kitchen, then free
  fruit. With less than one Silver it offers fruit first. Keep the active
  waypoint until an explicit choice. A low-fullness reminder can name
  the traveller’s actual biscuit even over an active pin. Nothing runs
  path searches for that reminder. Approach fixes came from walking into
  an adjacent worker’s space and finding the forest map steered travellers
  just short of the fruit. Keep the forest clear and add a short final
  spur only to the actual picking spot.
* Kitchens passed 137 checks. They include walking to all seven counters,
  both Stag services, rain, overnight parcels, a full Item Box, an empty
  purse at Pier Orchard and twelve wayside fruit approaches. The first
  map capture clipped the last percentage. Short Coin notation now fits
  the measured column. Tests send pointer events in viewport coordinates.
  The new four-peer test used simultaneous street orders at Tideglass,
  Cairnwatch and Suncrest with a fourth guest at the Stag. They changed
  slots after quitting. The diner who left mid-bite retained the roll.
  We corrected the replay assertion to expect the actual breakfast
  refusal and the whole campaign passed.
* The Oak route passed 50 assertions across two launches. On simulated
  stick input from the Stag after marking Tideglass, walking used 28.97
  fullness points in 347.67 s over 920.56 m, sprinting 13.12 in 126.03 s
  over 922.62 m and galloping 2.78 in 66.67 s over 934.18 m. The gallop
  followed the trip to Orchard Stables and back. Only the last leg is
  timed here. Live steering and frame timing change the line through a
  bend. This is Godot 4.7.2 on Linux, at 60 simulated ticks a second.
  No claim of a physical controller or Windows run.

## 28 December 2026 — Private package preparation

* The Oak export flag accepts only 0.23.1, protocol 42, Story 31 and
  hosted 30. It uses its own profile, stamps the Windows resources
  and refuses to replace an existing Oak ZIP. The playtest archive
  includes the game, notices and a route guide. The source travels
  separately as a Git bundle. All four metadata tests passed.
* Reviewed seven 1280 × 720 frames from the kitchen test using Mesa
  llvmpipe. The corrected offer shows the entire price and +44% with
  a previous waypoint still drawn. The snack suggestion, plated soup,
  bar advancing, empty place with A to stand and X to order, oven prompt
  and rainy night menu were visible. The Linux graphics driver could not
  change V-Sync. These are fixed-tick fixtures, not a frame-rate trial.
* The input-only mine check again made floor 2 and returned to the
  surface with loot across a restart. Neither the clean Welcome source
  run nor this Linux run logged the Windows audio shutdown error. Keep
  that error open for a native retest.

## 28 December 2026 — Breakfast from the door and back through reception

* A new input-only route starts at the title, reads Cinderbell’s card,
  walks down from Oak and meets the innkeeper. It cancels a key return,
  checks out, sits for the roll, watches the actual arm and plate, stays
  for twelve more seconds, opens service again and stands deliberately.
  A second process reads the save. All 38 assertions passed. The fresh
  objective points to the whistle while the lamp, journal and jobs remain
  optional. A player who has already chosen a horse gets a different hello.
* The first Windows package preflight passed on Linux, including its PCK,
  both graphical title loops and the ride and mine restarts. Include
  breakfast in the next package check. A source pointer check initially
  refused the wrong test profile. Using the source driver’s `--trails`
  switch inside the disposable root passed keyboard entry, Escape, safe
  recapture and bag isolation.
* Reviewed six breakfast frames at 1280 × 720. Shortened the sword copy
  to separate it from the pad legend. Back at a price or key review now
  returns to reception. Carrying Bess’s sack adds a page below the room
  list. B and Esc step back without delivering or paying. Hospital recovery
  dismisses the whole review. The expanded interface run passed 165 checks.
* The development sweep exposed old entry assumptions in camera and
  hollows, and the previous LB shortcut in two Guild routes. Exercise the
  reviewed solo start, preserve a Citizen fixture and verify the Whistle
  tab on the way to the Guild card. Camera (46), hollows (59), wild (119),
  wardjob (302) and delivery (105) passed on rerun. The last two walked
  through hand-in and restart with exactly one payment each.
* Standing roll and packed loaf purchases at the Stag now require a host
  offer as well as proximity. Rejecting a stale reply leaves a newer
  conversation open. The first ticket for each service uses independent
  randomness, leaving weather and the timetable deterministic. Expanded
  the four-player kitchen restart to exercise an old and an unquoted
  request alongside a fresh order. The full campaign remains to be checked.

## 28 December 2026 — The kitchen from the square

* The first Tideglass approach showed the lettering touching the edge
  of the price board and a blank front below the canopy. Scale text to
  the board using its actual font and add a gold-rimmed steaming bowl
  to the six kitchen fronts. Batch it with the counter when the nearby
  detail loads. The second rendered walk showed both the sign and bowl
  in front of the lighthouse, with Corin’s own counter still behind it.
  Bought the 1 Silver chowder on the same input route.
* The reception rerun passed interface 165, lodge, economy 55, needs 65
  and Suncrest 119, including the return across the old boundary and an
  unpaid flour checkpoint. Added optional review and saved slot captures
  to the opening test. Use separate disposable profiles for these views.

## 28 December 2026 — A detour with a chosen pin

* A repeatable input-only outing now covers the longer walk. Leave
  Oak, walk 920.56 m to Tideglass, double back 249.13 m towards the Stag,
  then return 250.31 m to the lighthouse. Time advanced normally at
  60 fixed ticks per second. The 30% prompt appeared at 16:00 with
  Tideglass marked. At the sprint limit the reminder followed the
  general warning at 17:03 and 24.72% with the Stag over 850 m away.
* Both Food previews preserved that manual route. The biscuit from the
  Item Box restored 27 points and sprint without spending Coin. Confirming
  the counter then changed the pin. Walked another 15.77 m, ate one bowl
  and spent one Silver. The first run passed. Retest the extra assertion
  that the counter preserves the entire bag on both versions of the trip.
* In a forced single draw the character pedestals were blank. Those
  3D viewports update only when the parent has drawn their texture.
  The graphical check now draws again and measures both transparent
  images. Review showed 199 × 402 pixels of character bounds and the save
  picker 199 × 401. No change to in-game rendering was necessary.

## 28 December 2026 — Receipts after changing places

* The four-process kitchen check passed again with the standing table
  offer included. On disk the checked-out diner went from slot 4 to
  slot 2. Leaving mid-bite cost nothing. The second session recorded
  one roll, one 26 Copper fruit loaf, 474 Copper remaining. Replaying
  the earlier ticket and a bare order did not close a new offer.
  The other three balances and bags remained with their original keys.
* Repeated the long detour in a 1280 × 720 Linux window with Godot
  drawing selected frames. At 17:03 the HUD rounded to 25%, named the
  biscuit and kept the Stag trail at 922 m. The map offered chowder
  17 m away, with an explicit **Replace waypoint** and **Back**.
  The full outing and the stricter bag comparison passed.

## 28 December 2026 — Bellhorn and four-person checks

* The second mine driver walked 288 m into Bellhorn Glade, inspected
  and drew Cinderbell in the Item Box, checked the ready stance and
  stowed with a left stick press. No strike or missing goods. It then
  used the loan staff for the mine route and returned through the hoist
  after a restart with both the sword and glowcap. All 44 input checks
  passed across the two headless processes. The ordinary mine driver
  remains available for the separate audio reproduction.
* The development campaign finished all fourteen four-player modes on
  Linux loopback. The default mode kept purchases for all four horses,
  rejected an already connected key, restored rain and the private
  lavender timer, and kept the chart, letter, origin and wallet with
  the right returning players. It included real restarts and deliberate
  disconnects. This campaign spanned several code checkpoints. Check
  the exported game data separately before using the ZIP.

## 28 December 2026 · Finish rendering both rooms in the capture check

* The opening driver’s first two graphical captures printed successful
  assertions. The complete process output also reported two leaked GLES3
  textures of 349,524 bytes at shutdown. The earlier check looked only at
  the in-game log and missed those errors. Retain the original stderr.
* With automatic drawing disabled, sampling only the menus skipped the
  room between the two portraits. An external driver repeated the error
  on unchanged Welcome. A minimal Godot 4.7.2 scene with a procedural sky
  but no game code also reported the leak when the sky was removed before
  any draw. The same test without a sky, with a draw before removal or
  with the continuous render loop exited cleanly.
* The opening screenshot driver now draws the room on each successful
  entry when taking pictures with the normal render loop disabled.
  The regular 1280 × 720 opening, the corrected captures and 63 headless
  opening checks passed. Also ran the external driver in an empty folder
  containing just the Windows ZIP’s PCK. Both menu frames matched the
  originals byte for byte. Checked the complete output through shutdown.
  The only graphical warning was unavailable V-Sync on Linux llvmpipe.
  The game and packaged data did not change. The separate Windows audio
  report about Starbolt is still open.

## 28 December 2026 — Check the private Windows package

* Staged Windows x64 from the clean `0d19ca3` checkout. The last game
  change was `51a1807`. The later work added controller checks and notes.
  The private export uses **Starfall Oak and Road playtest**. The standard
  source checkout retains the regular profile path. Welcome remains at
  `91bf079`. All 15 files on the Welcome manifest and all seven files
  on the Living World manifest still match their SHA-256 digests.
* On Linux, the ZIP passed file, version, x64 and CRC checks. The extracted
  PCK passed menu, solo and Continue. External drivers reported 63 opening,
  75 welcome, 165 interface, 69 film, 38 breakfast, 50 Oak travel,
  38 mine and 19 start checks. The title wrapped twice. The Linux release
  template loaded this same game data. Four local ENet processes passed
  the packaged kitchen, welcome and living-world cases, with restarts.
* The first extra resource inspection ran from the source checkout, where
  Godot could resolve test scripts outside the PCK. Launched from an empty
  directory, the same PCK found none of those scripts. Independently read
  the pack directory, checked the bounds and embedded checksum of every
  one of the 629 entries and matched the SHA-256 of the final ZIP to
  the builder’s digest. No profiles or test drivers are in the ZIP.
* A windowed Bellhorn and Orchard Mine pass showed Cinderbell on the
  safe verge, the staff at the first gallery and the second landing after
  Continue. A separate three-run repetition of `node tools/astra/check.mjs mine`
  passed 38 checks each time. Clean Welcome passed 39, with its earlier
  key step. The combat sound code, standard driver and `starbolt_hit.res`
  match Welcome. The reported Windows shutdown error remains open. None
  of these Linux runs reproduced it.
* Extra arithmetic checks compared 192 mixed travel histories to a
  continuous-time calculation, with 1,187,945 small steps, 497 in-memory
  JSON round trips, 65 sprint cutoffs and 121 transitions to empty.
  The largest difference was under 0.000001 stored units. Riding did
  not extend the grace timer.
* All 14 older source writers, 0.13.0 through 0.23.0, passed solo and
  four-resident hosted migration, original backup and second-load checks
  against 0.23.1. Keep full copies of old profiles when testing upgrades.
  Native Windows startup, physical control feel, sound, rendering
  performance and internet conditions still need review.

## 28 December 2026 · Verify the private handoff and resident travel

* `node tools/astra/check.mjs all` passed all 79 suites on the clean
  `d41539a` source. The 98 Godot launches emitted 8,601 individual
  PASS lines. The lodge check uses its completion marker. Among the
  results were 23 journey checks, 119 for Suncrest, 137 for kitchens,
  38 for breakfast and 50 for Oak. These counts include repeated
  assertions across launches. No engine error or warning in this run.
* From the Stag, the direct approach to Tideglass took 347.667 seconds
  and 28.9722 fullness points on foot over 920.56 m. Sprinting took
  126.033 seconds and 13.1215 over 922.62 m. Galloping took 66.683
  seconds and 2.7785 over 934.33 m. The foot and horse times come from
  the full sweep. Sprint used its own run. All three used injected
  controls at 60 fixed ticks a second. The longer detour found chowder
  17 m away while preserving a pin 922 m away.
* At `0d19ca3` the clean four-process loopback campaign ran 30 host
  launches in 31 minutes. The passing modes were welcome,
  living, keeper, relay, suncrest, wild, combat, guild, branches, depths,
  homes, trades, kitchens and the default campaign. A guest left while
  eating, rejoined in a different slot and retained one breakfast and
  one loaf. Earlier tickets could not buy more food. The other three
  used counters in different towns. The default run also restored rain,
  private trade state and four paid horses after a host restart.
* Tested a local clone of the preserved Welcome bundle and an incremental
  bundle ending at the packaged revision. The clean import and the
  journey, breakfast, Oak and relay checks passed. The playtest directory
  is specific to the export. The clone used temporary profiles only.

[Full travel evidence and test limits](performance/2026-12-28-oak.md)

* Rechecked the original `phase5/living-world` revision `30c94a3`.
  Nine suites passed 399 checks. Three loopback campaigns verified a
  shared recipe with private relationships, one recorded rescue and the
  overnight handover after a position save and a change of slot. Across
  four separated views the movement and public news streams matched
  byte for byte for 17, 529 and 1,041 schedules. Each trial compared
  7,200 observer samples before transport. These exclude RPC overhead.
* Compared the 672 choices to all simple routes using the segment
  lengths measured by Godot. The offline atlas agreed to within 1 mm.
  Each of 11 possible single closures kept all 56 ordered pairs connected.
  Closing Northern Road lengthened 20 trips. Bellwood Way caused the
  largest detour at 2,498.4 m. Calendar delays affect freight. The
  hypothetical closures are tests of the planner.
* With four separated observers, median host frame times were
  1.993 ms at Highroads, 2.274 ms at 17 schedules and 2.382 ms at 1,041.
  The Phase 5 versions kept four travelling bodies active and one in
  the host view. There were 2,416 extra queue pops over 1,800 ticks at
  the largest population, with no extra searches or distant motion calls.
  A deliberately shared timestamp for 1,024 extra trips took a median
  16.478 ms for arrivals and 34.046 ms for departures. Avoid synchronizing
  large crowds on one tick. The timing tests exclude drawing, networking
  and disk saves. The extra residents were test data only.

## 28 December 2026 · Halls and Watch · Tideglass pilot

* Private branch from Oak and Road `65107f11`. Preserve all public door
  and seat numbers, then append rooms. Solo 32 and hosted 31 keep the Oak
  arrival and kitchen ledgers. Protocol 43 distinguishes the new addresses.
* Give Lighthouse Kitchen and the Guild one openable entrance each. Keep
  both original service points. The kitchen counter and Della settle
  against the same purse, menu and meal credits. Either the registrar or
  notice board opens Tideglass services. The chart offers directions
  without taking over a trail. Corin can help before Tess arrives.
* Collision, waiter routes and tickets exist without the local room art.
  Approach loads the fittings in pieces. The host sends regional waiter
  poses only to guests at that kitchen. Capture the real daytime and
  nighttime street for each visible room with the window tool and
  `--bake-views --public-rooms light_kitchen chart_hall`. A synchronous
  texture load still cost one 224 ms latch in a contended software render.
  Decode sheets during the approach and release after departure instead.
* Linux Godot 4.7.2 with disposable saves. The controller driver went from
  title to Honey, rode to Tideglass, recovered a wrong turn, found the
  express meal, opened both doors by hand, ate chowder in 150 ticks
  (500 to 490 Copper), stayed seated, stood, registered, checked the
  desks and rode back. The first return attempt exposed a snapped map
  endpoint just short of the handle. Keeping the true mat fixed it.
  Checks passed for dining (154), kitchens (137), doors (208),
  regional branch (92), saves (85), Guild (92) and highroads (132).
  Inspected the thresholds and interiors in Godot OpenGL on llvmpipe.
  Cleaned grass off the approach, separated labels and furnished an empty
  corner. Rest signs use the orchard planting rule. Pending the staffed
  road run, other towns, co-op, migration and final performance checks.

## 28 December 2026 · Pier Walk and the second shift

* Eastgate, Pier Orchard and West Light are the three staffed posts.
  The collision and safe return point exist before the local guard models.
  The ground guard gives directions on request. The archer watches the
  road. A view change only affects the observer, never the host’s decision.
  Leave stone routes and existing habitats alone. No current camp can
  reach a post. In an isolated test, a wall and a cancelled chase both
  withheld the shot. A visible, committed goblin chase drew one warning
  shot and a retreat, with no damage, reward, kill or change to a hunt.
* Check both travel lanes with the measured coach and mounted shape.
  Kept the orchard bench, fruit, camera and remount accessible from
  the controller route. Moved the outdoor conversation view off the
  tower wall. Its text still crossed both faces in the first retake.
  Give the dialogue system the actual guard to frame and check the text
  as well as sight lines. Preserve old saves in a new foundation by
  finding the nearby public approach for that specific building.
* Headless checks in Cloud passed for towers (48), hearth (292), sight
  (157), slots (59), witness reports (30), highroads (132) and the
  extended title-to-inn controller route (100). The public room walk
  (76) also tested a night order with a full bag and occupied chairs.
  The first exit walked straight into the server. Keep that collision
  covered and take the open aisle around the server. Rendered comparisons
  to Oak on Linux use the same path and camera at the west entrance.

## 28 December 2026 · Bread Lane and the grain lodge

* Put the red mill bakery alongside Bess’s oven and leave the blue tin at
  the outdoor desk. Follow the grain pennants to Perrin. Clove serves a
  golden oatcake, and the bread queue still works without a seat. The
  indoor hatches and the ledger use the same services as the square.
  R3 / F still finds the original counter. In a town with a public room,
  the next rows on the atlas lead to the dining door and the Guild.
* The first footprints redirected Ena. Other paths put a player against
  Senn or Kip at midday. Turn the bread table, leave the stall on its
  original plot and use the empty space between the oven and the east
  cottage. Apply the player’s preference for an empty lane after planning
  the resident walks. Compare all points and distances with the Oak
  survey. All 170 routes match exactly. Keep a regression for the three
  walks through the lane, including the old lengths used in saved trips.
* In a headless two-town run, walked 15.72 m from the centre of Suncrest
  to the bakery, 36.94 m to the lodge and 37.20 m back. Public rooms
  (149), journey (23), living (129) and highroads (132) passed. Captured
  windows in the engine for both times of day after moving the sign clear
  of the lens. Kept the assisted camera clear of the eaves.

## 28 December 2026 · Bell Landing and the forge shift

* Keep Fenn's pans, the saplings, Una's deliveries and the takeaway pins.
  A sign at each west counter points to the landmark across the square.
  In Mossbell the timber walk follows the bell tree to Fern's mushroom
  kitchen. Asha's nursery has a chime loft and a working model of the
  forest route. Cinderstep has two shift tables, beans, a bell, roof
  lights, a copper workshop and a south-facing Guild door around the yard.
  Mapped walks between the doors measured 14.03 m at Mossbell and
  30.90 m out, 29.64 m back at Cinderstep.
* A Guild chart now marks the dining door on request even if the map has
  never been opened locally. The market boards in Mossbell, Cinderstep
  and Tideglass use only the existing public delivery counts. Distant
  keepers still make the sales. The Road book test follows Bryn through
  the delay, three physical pans, one purchase and two left on both signs.
* Corrected the baker's price board behind the server, a blank wall in
  the workshop yard and blocked views in the day and night window sheets.
  The camera check takes seven assisted views at each mat and 3.14 m
  back. Initially the cottage behind the bakery pushed the player into a
  steep overhead view. The first setback changed Ena's route without
  changing its length. Shortened the rear footprint to preserve all 170
  surveyed lines. This pass leaves the camera and nearby homes in place.
* Headless checks in the four completed towns passed 288 public room
  assertions. Also passed Road book (53), dining (181), traffic (59),
  residents (83), kitchens (137) and branch (92). Reviewed all eight rooms in
  engine on Linux. Further towns and hosted visits are next.

## 28 December 2026 · Beacon Hearth and the Arch Court

* Cairnwatch turns its inn away from the wind. Approach from either end
  of the takeaway stall and walk between the two wooden screens. Mads
  serves hot stew. The watch lodge has a firelit roster, three signal
  cloths, a clock driven by world time and a model of the High Pass.
  Opposite the market in Crownmere are Alda's pie room under a hanging
  garden and a civic Guild with an open colonnade, reading shelves, an
  aqueduct table and a moving printing press.
* Headless walks between each pair of doors measured 46.92 and 47.45 m
  in Cairnwatch, 43.54 and 43.59 m in Crownmere. Both pairs passed the
  full visits and the 170 resident paths still match Oak. Actual engine
  views exposed a lamp in the lodge window, a blocked view under a
  canopy and ivy on the Guild name. Moved the window perspectives and
  lowered the ivy, then inspected the new day and night window sheets.
* The second chart choice now has a regression alongside the dinner
  directions. The Cinderstep clerk must offer Suncrest Oven, the name
  on the map. Reran Cinderstep and Crownmere, including both destinations.

## 28 December 2026 · Stop at the mat

* The horse stops 1.78 m from the player. Remounting uses a 1.934 m
  radius. On a rainy walk in from Pier Walk, Honey followed, the latch
  prompt disappeared and the action key put the player back in the
  saddle. Give a regional handle priority while standing on its mat.
  Keep the dismount clearance, follow distance, whistle and stable
  interaction unchanged.
* Added the saddles check. Start on real approaches at the shortest
  view distance, with the assisted camera, in rain. Whistle and ride
  in, step down away from the entrance, walk around the horse, follow
  the last stretch on foot, open, walk through, leave and ride away.
  Both court stops in Suncrest leave the bread queue clear. Passed 205
  checks through twelve doors. The island is the last pair to add.

## 28 December 2026 · Star Pier

* At Driftlight follow the shade across from the original quick counter.
  Rilla serves citrus rice, with the lime wrap after dark. A rigged roof,
  percussion instruments, lantern porch, brass telescope and island chart
  mark the dining room and Tarn's desk. The terrace follows the island
  road. Keep the middle clear for arrivals from the causeway.
* Lark and Elsie still rig their own canopy over the bench. Attach the
  eastern end of their string to the shifted lamp using the actual lamp
  positions. In the engine at 16:00 the two friends appeared together
  under it. Raised the frontage flags and put the sign on the eaves.
  Moved the window view past the lamp and inspected the panes again.
* Passed the public visit, night orders, the return walk, both rides in
  rain with a following horse, and 170 unchanged resident routes. It was
  22.24 m from the centre to the dining room, 34.46 m to the Guild and
  35.36 m back. Passed Road book (53), residents (83), traffic (59) and
  highroads (132). All seven pairs now have working interiors.

## 28 December 2026 · Eleven roads on watch

* Put 27 named pairs on the eleven roads. Pier Walk keeps Eastgate,
  Pier Orchard and West Light. The north has Trough Hill, Bluebell Hill
  and Three Ways. Harbour ends stand clear of the signal lamps. Three
  Ways serves both forks. The shortest distance between posts is 93 m.
  Guards read the actual freight timetable. Freight holds never apply
  to a player. Shelters and staff retire with local detail. Their
  foundations and guard positions still block movement at low detail.
* A coach sweep caught a lamp on the approach to Trough Hill. Moved the
  post along the original road and checked its foundation, both passing
  lanes and the new view. The existing eight hostile areas remain out
  of range. The host test brings one real pursuer into view in isolation.
  The interruption needs a live target and a clear line from the bow.
  Retire the alert on loss of the last observer. No killing, loot,
  standing, quest credit or new encounter on a public road.
* Passed towers (383), wild (119), living (129), doors (340), public
  rooms (490) and saddles (239) in disposable Linux profiles. Allow the
  door runner the long route budget for fourteen more doors. The Stag
  chart test checks both its snapped position and distance to the pin.
  All 170 route polylines and lengths still match Oak byte for byte.
  Inspected the signs in Godot at player height and moved the island
  posts off the lights. The lamp test uses authored geometry. It does
  not simulate a second coach driver.

## 28 December 2026 · Through the open window

* The listener's street, room, clock and weather drive the existing
  mixer. Pass the forge door during a shift, then compare it with the
  quarry tiles and rugs indoors. Listen for market activity outside the
  reading hall, wind in the pass, leaves under the bell tree and water
  by the two sea roads. Away from the road use the local terrain height
  to find water. No extra ambience player per building or per visitor.
* The old audio route still expected a dirt main road. Check both
  paved lanes, the shoulder, a real tree and the actual Quiet Bank
  bench. The bench is 11.8 m from the pond. It should be quieter than
  the map pin. Listen through a bar of Zella's rehearsal after setting
  the afternoon shift instead of sampling an instant between strikes.
* Linux Godot headless at a real-time cap of 60, with the test mixer
  enabled. The regional room recording peaked at 4,209 on a 16-bit
  scale. Town life peaked at 5,365, footfalls at 6,320, weather at
  3,701 and interactions at 4,212. Each run produced audio. Listening
  in the Windows build is still open.

## 28 December 2026 · Four for chowder

* Added `node room_3d/party_check.mjs --halls`. Nine Linux Godot
  processes over two sessions on loopback. The host fixture sets the
  clock, hunger and positions by doors and furniture. Players use the
  real latches, directional input, chair claims, menus and network.
  Four ordered together after a seat conflict. Three stayed seated with
  490 Copper each. One left during a bite and came back to the running
  game with 500 and no chair reservation. Replaying the ticket after
  payment did nothing.
* After reopening and swapping slots the four left Tideglass, ordered
  at Star Pier, Mill Bakery and Forge Kitchen and registered in Crownmere.
  At 20:21 in the rain they used Bell Landing, Arch Kitchen and Beacon
  Hearth and read the Driftlight board with the same card. The last save
  held one loaf and one membership with four independent balances and
  safe outdoor positions. Corrected the first disk check's mistaken
  Gold conversion. The game charges 10 Copper per Silver. The rerun
  passed in 184 s. This tests Linux processes on one machine.

## 28 December 2026 · Save at Eastgate

* Added the separate 0.24.0 Windows x64 playtest target, profile
  `Starfall Halls and Watch playtest`, Story 32, hosted 31 and
  protocol 43. The private builder rejects a mismatched branch or an
  existing destination. The metadata test caught the former numbers
  in both export presets. After stamping them, four tests and all 208
  staged runtime requirements passed. Never redirect Oak's profile.
* Extended `node tools/astra/check.mjs halls` through the actual
  pause menu, save and Continue from a second process. Passed 109 checks
  with injected Godot controller events, including dismounting after the
  return ride. The meal and membership remained paid once. The traveller
  still had the Oak key, biscuit and Honey. Check the exported runtime
  separately. Windows and a physical pad are still for the owner.

## 28 December 2026 · Preparing rooms on approach

* Reuse window frames, lamp housings, wood panelling and chair frames.
  Split the moving door into a separate builder. Keep all projections,
  hinges, light sources, upholstery and orders local to the room.
* Built all fourteen on top of an unvisited game, with no drawing. The
  earlier run added 7,881 nodes and 85.34 MiB of Godot static memory. The
  first shared version added 7,461 and 50.91 MiB. Builder steps totalled
  2,254 and 1,055 ms respectively. Those are single comparisons for
  tuning, independent of the mounted frame timings. Recheck after art.
* Inspected the new woodwork in Tideglass, Cairnwatch and Crownmere.
  Passed 574 public room checks. Count the panes, chair frames, texture
  bindings and live weather updates during each visit and after leaving.
  Six independent views per room. No extra windows in the weather list
  outside. A nearby room can retain its preloaded street sheet until
  the visitor leaves that part of town.

## 28 December 2026 · A chair made here

* The first room survey showed fourteen sets of the same red chairs and
  seven identical bread cupboards. Keep the inn's seat height, back,
  footprint and arm clearance. Carve one local pattern per town and
  reuse it next door. Match the windows to each trade. Fit cooling
  trays, hanging fish, seed pots, pans, firewood, tarts and rice hampers
  to the old shelf footprints. These are visual details. Only an order
  can put a plate at someone's chair.
* At 17° pitch from the far side of the counter the backs of the menu
  boards hid the player. A ray over a waist-high counter never touched
  its sign. Cut away the posts and sign together when looking from
  behind, including the registrar's nameplate. Keep the counter solid.
  Remove the four walls and sign from the camera's work list on exit.
* Checked Godot views of all seven chairs and the fourteen counters
  both ways. Passed 637 public room checks in disposable profiles.
  A name conflict in the first joinery script surfaced between the
  controller ride and Continue. Renamed the lantern housing and passed
  109 checks on a fresh two-process ride. Repeat on the package.

## 28 December 2026 · A second watch

* On a first sample of 24 Tideglass rides the slowest new construction
  task was a tower base. Cache the masonry, gallery and guardroom
  meshes for the last three regional designs. A visit still owns the
  name board, light, three halos, guards and any response to danger.
  This matters on the way home and near two posts of the same design.
* The road watch check passed 412 assertions. Revisited West Light
  and Beacon Shore, which share the same harbour roof, and verified
  three reused meshes, each local name and all three lights leaving
  the weather list. Check the cold and return costs separately.

## 28 December 2026 · The Crownmere binder

* Compared preparing all fourteen rooms on one machine, four pairs
  of runs. Against the first finished interiors at 4f6047e, 3783566
  used 51.64 MiB instead of 85.34 MiB extra Godot static memory and
  7,479 additional nodes instead of 7,881. Median total time inside
  the building tasks fell from 2,136 to 893 ms. Each first approach
  makes one piece per frame. At 3783566 the sole task over 16.7 ms
  in each run was the first wall of the reading hall, 18 to 33 ms.
  Bind five rows separately and reuse the meshes across the three
  bookcases. Checked by the 672 public room assertions. Measure again
  with the final floor plans.
* Isolated the three Pier Walk towers on 3783566 and 7c8499a in
  another four paired runs. Constructed the masonry, gallery and
  shelter in travel order, released each, then repeated in reverse.
  Same 7,980 / 7,980 / 8,252 triangles. Median cumulative work went
  from 83.6 to 68.4 ms out and 46.3 to 1.6 ms back. Static memory
  after the return grew 1.82 MiB vs 0.49 MiB over the initial room.
  No extra nodes or halo registrations after retiring the sections.
  Timed these builders only. These numbers exclude patrols, other
  scenery, draw time and loading the initial scene.

## 28 December 2026 · Return to the Forge Kitchen

* A connected guest receives only the regional server they can see.
  After visiting a different room the guest could briefly see an old
  tray, chair ticket and server pose. Retire those when entering.
  Show the server at the first fresh position and start interpolation
  there. The host keeps the real orders. The cook stays at the hatch
  for new arrivals after hours, and completes hot orders already placed.
* The 672 public room assertions include replaying a mid-meal plate
  and returning to an empty room at all seven kitchens. A fresh host
  and three guests passed the Halls ENet check in separate profiles.
  The fourth guest left during chowder and returned unpaid. The three
  who stayed paid once each. After reopening with new slots, the
  Cinderstep diner came back through the door after the last visitor
  left. No old order, surprise charge or duplicate server.

## 28 December 2026 · Space around the stove

* Reviewing the 14 rooms side by side made the repeated rear counter
  obvious. Move Suncrest's oven, the grain hall fire, the beacon
  cauldron and the copper hearth to the centre. Turn three serving
  passes towards the main aisle. Angle the two Mossbell corners
  and turn six Guild boards and four desks towards their queues.
  Use the same axes for the solids, staff, tray turns and approaches.
* Passed 784 public room assertions, including 112 seats. From the
  entrance, sweep the player down the aisle and around either table
  end to a free arm and back. Verify the nearest chair actually wins
  the prompt and has a stand point. One real lunch per town and a
  walk in both directions. The high stove now hides several room
  names from the floor. Move those signs out from behind it.

## 28 December 2026 · Last orders at the forge

* Read the four names on their new chimney brackets from the tables
  and main aisle in engine. Put the flour and bread racks either side
  of the oven. Drive the Guild gear on the chimney face between two
  copper risers. No second cook, till or menu.
* In Cinderstep ordered the shift beans twice without standing up.
  Placed the second ticket in the minute before closing, received
  the hot meal after 20:00, paid once on the last of the three bites,
  then tried to order again with a fresh ticket. The hatch stayed
  open, the third table order was refused. Both portions took 2.50 s.

## 28 December 2026 · Turn the menu at closing

* The chalkboard inside still advertised the hot dish at night.
  Remove the duplicate dish strings. Set the sign with the real till's
  title and price on arrival and when service changes. Fit the letters
  to the board when the market stock line changes as well. There is
  no kitchen update loop in a distant town.
* Passed 810 room assertions, including the 14 sign readings, the
  Cinderstep change in the same visit and both 2.5-second portions.

## 28 December 2026 · A word from Della

* Six of nine seat views lost the greeting. Before suppressing a
  line, try the space on either side of both faces. Leave the menu,
  existing shop greetings, toast and bottom controls alone. Repeated
  all nine angles in Godot and in the public room check. Read the
  greeting with real menu and stick events on the ride from the Stag.
* Measured a loop on the approach to Eastgate in the original test
  driver. At full deflection it overshot closely spaced route points.
  The four crossings took 569–682 physics ticks, with no contacts.
  Ease the test stick in turns. Four repeats took 512 ticks each,
  with no backtracking. No change to horse or player movement.
* Passed the Halls controller route and Continue in a new process.
  Reviewed the first sampled GL recording of the entire journey.
  Automated pad input on Linux. A physical pad remains a PC check.

## 28 December 2026 · Signs for the seven counters

* Bring the street materials into the serving pass and registrar's
  desk. Fit brass, red tile, forked branches, copper, bound pine,
  double arches and sailcloth in the seven towns. Split the supports
  into their own preparation step. Batch their geometry with the name
  so one camera test still cuts away the entire sign and its posts.
* The new mushroom caps and arches crossed the kitchen lettering.
  Mount those two names over the pass and lift four rear plaques
  above the foliage, arches, lime baskets or rigging. Checked the
  signage in engine from the aisle, an angled view and a wider lens.
* The repeat after fitting the rails passed 819 public room checks.
  The metadata and staging checks passed including the 209 required
  game files. Include the shared joinery when checking the package.

## 28 December 2026 · Leave room for another guest

* Check both directions of the tray walk against live seat, bar and
  hearth collision. Stand a visitor on each leg. For a detour, cancel
  before, at or after the turn as well as letting the server finish.
  The host's movement fixture returned home in 3,448 trials across all
  56 chairs. 2,160 waits, 1,288 detours and 966 cancellations. No
  step exceeded walking speed or touched the visitor or furniture.
  These are movement trials. Use Halls and the party test for payment.
* While a guest stays inside the Mossbell Guild, advance over the night
  between Bryn checking in after closing and walking from the gate.
  The final 45 seconds on the world clock and the shelf update run at
  ordinary speed. The board stays on Due from Bryn, then shows three
  skillets. One purchase at Fenn's counter leaves two on the board.
  The road book check passed including this visit.
* Four alternating pairs preparing 14 rooms in one headless process
  per trial, 4f6047e and 1b9d696. Median total 2,066 to 1,040 ms
  over 351 and 406 preparation steps. Engine static memory delta
  85.34 to 52.50 MiB, added nodes 7,881 to 7,513. Largest steps over
  all runs 98.54 and 20.74 ms. No extra global weather materials.
  These totals include every piece of furniture across the region.
  The ride, drawing and input latency need separate measurements.

## 28 December 2026 · Reading the market board

* The text assertions passed with the new bulletin on the bottom rail,
  but the hood covered most of the price line in the close view.
  A first raise lost the top 85 pixels. Shorten two rows of notices
  at the three trading branches and put the current shipment above
  them. Test the projected plaque, hood and receipt at the actual
  reading spot. In the 1280 × 720 view the line clears the top and
  the hood by about 28 pixels each. Checked the pending notice,
  three skillets and two after purchase in the renderer.
* Share the immutable surround and coal meshes. Keep each light,
  fire animation, cook and mantel local. Give a Guild's table models
  a separate step for combining geometry. The headless Road book
  passed 61 assertions, public rooms 819. The repeat timings follow.

## 28 December 2026 · Preparation across the region

Compared the first complete regional build at 4f6047e with 5d425df
in the order AB, BA, BA, AB, one headless Godot 4.7.2 process each.
The fixture runs the furniture and window preparation for every room
on one machine. Regular play spreads the same work over approaches.
It excludes rendering, window texture decoding and network traffic.

| Median over four trials | First regional build | Current |
| --- | ---: | ---: |
| Added nodes | 7,881 | 7,499 |
| Change in engine static memory | 85.34 MiB | 51.06 MiB |
| Preparation steps | 351 | 421 |
| Total work | 2,331 ms | 1,123 ms |
| Median step | 4.71 ms | 1.56 ms |
| 95th percentile step | 22.83 ms | 9.16 ms |
| Steps over 16.67 ms | 29.5 | 0.5 |

Largest individual steps across all four trials were 75.16 and
41.17 ms respectively. One current run had 17 steps above 16.67 ms.
The slowest was Star Pier's Guild floor. A cached visual room can
remain in memory after a visit. Its lights, windows and posing follow
the current view. A direct load inside a room can finish the remaining
construction synchronously. Check the first frame on a PC.

## 28 December 2026 · The short view at Lighthouse Square

Used the same title, stable, map and ride instrument in clean Oak
65107f1 and Halls 5d425df trees. The driver eases its simulated stick
at the gate in both builds. Both use their normal horse physics.
Six alternating pairs per detail level, 36 headless rides and two
additional OpenGL rides with eleven forced frames each. All arrived
after 919.24–919.74 m, with no stationary ticks. At 64 m the median
of the 95th percentile frame intervals was 3.06 ms in Oak and 7.82
ms in Halls. Across these six trials the longest were 104.99 and
124.10 ms. The 104 m medians were closer at 5.34 and 4.61 ms.
These intervals include operating system scheduling and no drawing.
Individual hitches remain a concern on approach.

* A single express office job took up to 19.51 ms in the first
  two short-view rides. Let the roof and wall load first. Keep one
  shared express desk mesh and separate live lettering. Defer distant
  room work on frames already building street details. Outside 16 m
  prepare up to 30 furnishings per second. Give an opened door priority.
* Check readiness before actually opening the door. Public rooms passed
  840 assertions. Removed 64 spare ticks at the end of the mounted
  approach. That check had omitted the original capital window and wall
  counts when it inherited the indoor checks. The first ride verified
  both sides of the threshold but failed the comparison with zero.
  Capture both counts before either trip. Reran all fourteen mounted
  approaches in rain and the shortest view. Passed 464 assertions.
* All 170 resident journeys, including each turn and length, still
  match Oak. A wider assisted camera survey found a steep angle 4.62 m
  out from Mill Bakery, behind the checked handle and step back.
  Investigate the sightline without moving the old cottage.

## 28 December 2026 · Compare living schedules with Oak

Add `--oak` to the existing traveller benchmark for matched runs at
17, 529 and 1,041 schedules on both trees. The ordinary Highroads
comparison remains available. Count the arrays for each road observer
after the timed interval. Compare active people, event work and
payload sizes within each pair. A first 529-schedule Halls probe gave
each road observer 36 bytes of nearby traveller data and the existing
312-byte capital service array, with no regional table data. One
local post (Bluebell Hill), no built regional rooms, four active
travellers and no new searches during the interval. Four repeated
pairs at each population follow on the final game.

## 28 December 2026 · Look along Bread Lane

* From 4.62 m back the cottage behind the old position raised the
  assisted lens to about 78 degrees. At 5.52 m only the hood and
  pavement were in the shot. Surveyed positions across the facade
  in Godot. Place the handle 2.78 m farther east so the lens can use
  the gap between existing homes. Keep the west wall and the oven queue
  where they are. The two bread windows now sit together beside the door.
* On the new line the seven views at each of ten setbacks kept the
  handle on screen. Inspected the old and new renders including both
  angles at 5.52 m. Extend the routine projection check from two to
  five distances for every door. Regenerated and reviewed both sheets
  of day and night windows. Take the paving all the way to each handle.
* Walked 22.72 m from the centre, 37.36 m across and 37.97 m back.
  Both buildings passed the meals, Guild, horse and low-view checks in
  Suncrest. The sweep still matches every point and length in the
  170 resident paths from Oak. Retest the final paving in the full run.

## 28 December 2026 · Four roads at once

Four Godot 4.7.2 processes, ENet on Linux. On the restarted host
the interrupted diner's profile returned as P2 with 500 Copper.
The three who finished had 490. After the next table orders and
registration, start 322 m before four different towers. Cameras
face each successive turn. Use forward and sprint, then slow down
near the sentry. Friends wait with their conversation open until
all four reach their post. No toll or automatic pin.

| View | Post | Travel on foot | Both people ready | Peak local posts |
| ---: | --- | ---: | ---: | ---: |
| 64 m | Pier Orchard | 324.58 m | 52.32 m | 1 |
| 220 m | Foxglove Bend | 324.81 m | 52.27 m | 1 |
| 104 m | Snowcap | 323.95 m | 53.42 m | 1 |
| 220 m | Quartz Ridge | 324.91 m | 52.61 m | 2 |

The host validated four distinct speakers over 600 m apart.
No peer had another player's destination loaded. All four released
the previous watch on moving to the night fixtures. Rain, meals,
one card in two Guilds and the final save passed. The markers
place players between test sections. These walks use real movement
and four client views in headless Godot with no GPU timing.

## 28 December 2026 · Keep the test launchers isolated

An intentionally incomplete Godot launch correctly declined the profile
but printed resource leaks on exit. The shared party driver had already
created an entire room, including unattached nodes that need its normal
startup to find their parents. Create it after checking the arguments
and the disposable profile. The five direct launches (Halls, standard,
Living World, combat and Suncrest) each returned the expected 2 without
a resource or script error. The live runners still use separate profiles
and real loopback connections.

## 28 December 2026 · An empty dining room and the first view back

The Oak comparison stopped on the first pair with identical traveller
work, but 29 enabled bodies against 22. The seven regional servers had
no visitors, movement or artwork. Their aisle blockers were still live.
Leave those layers and masks off until someone enters. Wake the blocker
**before** checking a saved landing. The host runs each active kitchen
until the last visitor leaves and the server finishes walking home.
A guest needs one local kitchen at most. Chairs and walls stay solid.

Leaving during Della’s greeting exposed a second problem. After 180
ticks she had reached the hatch, yet speed was still 1.82 m/s. Returning
to the room showed a stride frozen at full extension and her back to
the door. Complete the turn while anyone is watching. Release the last
stride and tray on retirement. The same walk finished facing the room,
speed zero and both feet at rest, including on re-entry.

Under ENet a new pose can reach the client before the next physics
space update. Check the layer and visible actor at admission, then the
capsule after a full physics step. A slot swap caught a different race.
The seat assignments arrived on the reliable channel while the first
server update could still be in transit. Include one tagged kitchen
snapshot in the welcome for a diner, an empty array for every other
arrival. Reuse the same reader at 30 Hz. This belongs to the new
0.24.0 protocol 43. Solo and hosted saves need no new fields.

* 901 public room assertions. Every server’s home position was a valid
  landing while dormant, then blocked on restore. The player used the
  clear doorway. Reject a short packet or a packet for the wrong room.
  208 capital dining, 63 aisle, 85 hosted save and nine scale assertions
  also passed. 529 schedules had 22 enabled bodies and four active
  travellers.
* Four independent processes on Linux, five minutes. All five restored
  views had exactly one visible solid server. Three paid 10 Copper,
  the interrupted diner kept 500 and returned in the second slot. Three
  regional servers remained solid for the split party on the host.
  Each guest had only the occupied local kitchen or none in the Guild.
  All blockers retired on departure. The next Forge visit had no
  stale place, tray or charge. Four road conversations, night purchases
  in rain and the final world save all passed.

## 28 December 2026 · A Guild receipt across two thresholds

Add `node room_3d/party_check.mjs --desks`. Keep the earlier outdoor
`--branches` test. A member at Bell Nursery and another one outside
took the same request, confirmed it and submitted a late reply. One
player handed over fruit and earned 40 Copper. The other kept both
pears. A third guest registered on Driftlight and had a Bellhorn
processed. A full bag left them at the desk.

The indoor guest signed up to walk with Rue at Grain Lodge. The first
test moved that player outside and advanced the clock in the same
call. The journey correctly earned nothing. The host had no active
observer yet. The guest now opens the door and walks through using the
real input path. Only after the outdoor player joins the host's list
does the accelerated fixture advance the courier. It positions the guest
beside Rue in small steps. The normal escort code witnessed the required
150 m and the actual arrival.

After a complete restart that guest came back in the second slot,
collected the horn and hide in Tideglass and received 140 Copper.
Replaying the reply did nothing. The other guest returned inside Bell
Nursery. Check both saved room IDs and all four balances. Use the same
test in the private package through `--desks-pack`.

## 28 December 2026 · A warning for one road

Keep the isolated hostile in the tower scene. There is no present-day
habitat in reach. In the four-game ENet run, mark a clear spot beside
Foxglove Bend and send the two ordinary warning messages to its lookout.
The client checked the local direction, draw and release. The host was
at Pier Orchard, over a kilometre away, with no Foxglove scenery. Its
own post, Snowcap and Quartz Ridge all stayed quiet. There was no
spawn, hit, reward or quest action. The check covers delivery of the
visual signals. It does not demonstrate a live monster attack.

The four approaches were 324.58, 324.70, 323.92 and 324.96 m on foot.
All four held sprint. The member who registered at the reading hall
instead of having lunch took 122.7 s on the High Pass. The three
diners took about 45.4 s. Keep the longer timeout for that conversation
and check the separate satiety values before setting out.

## 28 December 2026 · Two people see one shipment

Extend `--desks` with two guests in Mossbell. One stays at the
Bell Nursery board. At 23:00 Bryn was in lodgings and the sign still
read **Due from Bryn**. Skip the overnight wait and play the last
minute on the usual clock. The sign changed to three iron skillets.
Another guest saw all three pans on the outdoor shelf and the same
number in Fenn's offer. Bought one through the dialogue. Two remained
at both ends. No extra RPC or independent Guild inventory.

All four Linux Godot games reopened. The customer kept the two pears
from the failed hand-in, one skillet and a 40 Copper purchase debit.
The reader kept the 40 Copper payment and had no pan. Confirm the bag
and balance using the returning identity and check the two snapshots
on disk after changing slots.

## 28 December 2026 · Replay the same ride in Oak and Halls

Move the short stick input on a bend into a shared controller driver.
Use the same full title, Item Box, Honey and map path for the normal
Halls trip and a separate uninterrupted gallop benchmark. Keep the
original Oak test intact. No riding or clock change. The new 64 m
driver reached Tideglass in 3,845 ticks, covering 919.28 m in 64.083 s
with no stalled ticks. The normal Halls round trip and Continue passed.

`node tools/starfall/measure_pier.mjs` compares six rides across
the three view settings. `--full` rotates the order for six pairs per
setting. `--draw` adds a separate graphics check. `--trace` includes
the actual frame rows and logs. The comparison uses the same temporary
Git archive and profile code as `measure_living.mjs --oak`. The printed
revision is the committed tree. Neither runner needs the player's
own profile.

## 28 December 2026 · Four sets of footsteps on the old sites

An Oak save can put several friends on open ground that now has a
guard, wall or table. Picking a compass direction by slot could move
two people onto the same free spot. In a temporary cross-version check
this happened at eleven towers and the pie room. Recovery now follows
the local direction of the step and counts **clear** places. Only a
collision with a marked structure can move a valid street save. The
back of the shallow mill building is a good example of ground that
must still work without relocation. No save fields changed.

The tower regression checks 164 placements at 27 posts and 14 entrances.
Sweep the real body to each mat, test separation and use the fixtures
before visiting the corresponding scenery. All 494 watch checks and
901 public room checks passed. In a separate Cloud run the actual Oak
writer at 65107f1 created 41 solo and 41 hosted saves on these sites.
Two Halls processes read the solo files and reopened and saved the
hosted groups with changed guest slots. Four separate positions, bags,
horses, purses, time and Tess's place on the pass survived both rounds.
This was a host save exercise without sockets. A warning when one
window was still loading on shutdown is being checked separately.

## 28 December 2026 · Close both windows when going back to the title

A session that ended immediately on the seafront still had a pending
background request for the street image outside the Guild. The loader
held a reference even after teardown. A new regression deliberately
left two requests outstanding. Before the fix, two objects remained.

Poll while inside too. On departure, collect each outstanding request
once, even if the street art never became visible, then drop the two
local sheets. The seven-town run passed 905 checks including immediate
exit and loading both images again. All 471 mounted checks passed in
the preceding placement run. The separate Oak → Halls → Halls
exercise with the 41 groups and solo saves also passed again, with
no errors or shutdown warnings.

## 28 December 2026 · Choose a bench and follow a resident

At the Guilds, turn across the long grain scales or the copper hammer,
take the side aisle by Driftlight’s telescope or sit at Mossbell’s
field book, away from the seedlings. Cairnwatch’s loom faces the fire.
The chart in Crownmere now runs across the room. The benches, seats,
mats and use points follow their new floor plans. Tideglass retains
the original maritime layout.

Sit at any of the 56 regional Guild chairs. X or F opens the local
copy of the Road book to an appropriate page, including your own
notes. Page through, mark a trail with A, or use B to go back to
the chair without changing your destination. No charge, membership
requirement or increase in trust.

On Linux, 906 public room checks passed including a two-way clearance
sweep to all 112 seats and a full walk, sit, stand and return beside
the island telescope. Passed 129 book checks, with one reader at each
of the 15 work and chart tables and page bindings at every seat.
All 471 mounted checks passed again. Pad inputs were simulated.

## 28 December 2026 · A private promise at the public chart

Four separate Linux Godot processes passed the extended Halls run
over ENet loopback. The host fixture set a previous promise to Tess
on the third player's record. After closing the host and rejoining
as P4 that player registered at Crownmere, took a seat and opened
The night walk with X. The promise appeared only in that reader's
margin. The host ate rice on the island while the others had beans
at the forge and an oatcake by the mill. B returned to the same chair,
purse and trail. All four reached their guards, spoke at once and
walked into shelter after dark. The card worked again in Driftlight.

The driver places the players at the desk and the chairs. It does
not play out a new meeting with Tess. For that trip use the relay
suite. Added an independent check on both host saves for the next
run. It checks the same visitor key in both files and excludes any
shared promise, new credit or change of confidence.

## 28 December 2026 · Start the window before fitting the room

A diagnostic with a direct arrival, skipping all outdoor frames,
took 113.38 ms at the median over 56 initial entries. The game could
finish all the joinery before even requesting the local street sheet.
The next entry without any approach still took 37.22 ms. Prepared
entries in the same headless comparison took 4.17 ms at the median.

Start decoding the sheet while finishing the room. Retain the
current view for a quick return and drop references from the previous
neighbourhood. The normal approach still prepares nearby rooms with
the outdoor scenery budget. Passed 926 public room assertions including
direct arrival, immediate return, release at distance, pending requests
at teardown and all 112 seats. Repeat the timing on this commit.

## 28 December 2026 · Table angles, trays and close cameras

Turned the two pairs at the Crownmere arches, both smaller Star Pier
tables, two near the curve of Bell Landing and the long table
by the alpine hearth. The server walks parallel to the short end of the
table. At the inn the two ends have separate approaches. Compute the
turns once when registering the chairs. The host and a guest see the
same service point even if only the guest has built that room's art.

The first close camera test in Cinderstep lost the welcome twice.
The top of Bronn's hat had left the frame. A seated guest now gets a
short named line. If the pointer would be misleading, try a caption
clear of the faces, hints, wallet and map. Only rewrap at a change of
column. Walking conversations and the camera settings stay the same.

* Public rooms passed 1,778 checks. Test both armrests, a way to stand
  from each chair with the server in any handover position (448 pairs)
  and 14 camera poses per kitchen at 80%, 100% and 150% interface size.
  Wait for the body to reach the physics space before checking the arm.
* At minimum zoom a ray could pass over the walking capsule and still
  go through Bronn's hair. Check the visible crown in the local kitchen
  and fade a blocking hat like the rest of the person. Reviewed 14
  angles rendered at 150% after the fix. A nearly invisible shoulder
  may be behind the caption when facing straight into a server.
* A separate Godot diagnostic projected the staff member and guest at
  all 56 dining chairs, 1,091 shots per chair. No hidden greetings or
  overlaps in 61,096 poses at each of the three scales and again with
  a 960 × 540 canvas. Another 34,648 close angles in the shift kitchen
  passed at 150%. Those numbers measure layout. Only the 14 angles
  above were rendered in that last Cinderstep pass.
* Kitchens 137, dining 208 and aisles 63 passed. The 3,428 tray trials
  include 2,140 waits, 1,292 detours and 969 mid-turn cancellations.

At efe76fe the repeat of the door diagnostic gave 4.54 ms median
prepared entry, 82.71 ms on a direct cold arrival and 3.59 ms on
immediate return. Direct Continue is still much heavier than walking
in from outside. Keep that case in the PC frame check.

## 28 December 2026 · A table by a window

A side-by-side look at the fourteen rooms showed the limits of
putting every meeting and meal in an 18 by 15 m rectangle. Kept that
floor at the lighthouse, the shift kitchen and the alpine inn. Drew
thirteen window bays for the other eleven addresses, seating people
in the extended space. The grain buyers get their own window, the
Tideglass pilots can spread their charts, Mossbell's long table looks
across the landing towards the bells and Ludo has two reading bays.

Each wall and corner now comes from the same rail as the cutaway and
the saved position test. All six panes still look out on the right
street. The new board surfaces and brass edges follow the room. Keep
the lamp positions local and share the joinery for equal spans.

A reverse angle through a central oven showed several layers of orange
even where the camera faded the nearest furniture. Fixed cupboards and
chimneys now cut away with the rear wall. The warmth and solid fixtures
stay put. The first run still reported a duplicate connection where
two fittings shared a wall. Switched to one callback per wall.

* Public rooms 1,889, Road book 129 and controller ride 111 passed.
  Covered all 54 unloaded side sections, 13 valid saved positions in
  bays and 13 invalid positions outside the returns, as well as the
  changing street view, all chairs and 448 simultaneous handovers and
  stand-ups. Rechecked the reverse camera in five rendered kitchens
  and offices. The player and exit are clear.
* Aisles passed 63 checks on the moved tables, including 3,428 tray
  journeys with 2,059 waits, 1,372 detours and 1,029 cancellations.

## 28 December 2026 · Looking back across Lighthouse Square

Matched the Oak ride at four points and two views on foot. In one
additional reverse shot, Corin's blue and gold nameplate filled the
screen in both builds. Assistance cleared it. In manual orbit at
13.4 m, −132° yaw and 10° pitch the lens was inside the sign.
The six regional markets now lift their awning assembly out of sight
when it blocks the player. The till and stock stay in place. Turning
back restores the name. Checked the same angles in Godot after the fix.
Public rooms 1,892 and sightlines 157 passed.

## 28 December 2026 · One frame around each room

Before furnishing a single room, there were 315 bodies, 315 distinct
shapes and 849 descendants under the fourteen new roots. Store the
fixed sides together and share boxes of the same dimensions. Keep a
separate ray target for each chair and counter, a separate latch and
a moving server. The same audit now gives 233 bodies, 59 distinct
shapes and 473 nodes. All 315 placements, layers, sizes and box axes
match within 0.1 mm, allowing the two faces beside the latch to turn
inwards. Those numbers describe the regional floor plans only.

Public rooms 1,906, aisles 63, dining 208, kitchens 137 and Road book
129 passed. Included checks for one perimeter at each address and a
shared seat shape. Playtest cost still needs measuring on the full ride.

## 28 December 2026 · The other arm of the chair

Perrin now works by the entrance to the grain lodge. In Cairnwatch the
desk faces the loom. Cinderstep posts work by the bench and Crownmere
sets out the requests on the way to the reading table. Rilla's counter
faces across the pier.

In a walk from the door, rounding a pair of equal distances at the
watch lodge could put the player on the far side of their chair. Keep
the side they arrived from if it is still open. For all 448 combinations
of a waiter handing over a plate and a seated guest in that room, the
guest could get up. In 56 the server occupied the original landing.
Public rooms 1,913 passed with all 56 alternate departures.

The old bar-to-aisle turns at the baker and pier left the server walking
almost the length of the room twice. Sweep a tray along the open floor
on the first order or greeting at each chair. Cache those turns. A
passing visitor still has right of way. Remember just the sidesteps on
this stretch so a cancellation halfway past a friend cannot cut back
through a table. The first walk exposed two of those collisions. On
the rerun all 2,216 aisle trials passed including 717 cancellations.
Mean one-way walk across the 56 seats fell from 12.31 to 9.09 m. The
longest, 18.66 m, takes about 16.3 s from acceptance to plate including
prep and the return to the bar, without a queue. Dining 208 passed.

A final fraction of a stride (0.0047 blend at the fifth chowder seat)
could leave the server frozen just shy of rest. Finish the pose before
letting the animation sleep. Retried all eight Tideglass seats.

## 28 December 2026 · A visit to all 112 seats

Added `node tools/astra/check.mjs seats`. Relocate to each inside mat
in a disposable solo game. Drive the sticks both ways from there and
use the same face buttons as a player. A fresh noon for each kitchen
keeps the daytime menu open. The fixture sets an appetite for each
meal and starts with exactly 56 Silver in Copper.

The tour through the new arrangements at a9f32ad ran for 154,324 fixed
ticks, about 2,292 m inside. All 56 orders reached their chairs. Each
portion shrank over 2.5 s, the payment happened once and the player
stayed seated. All 56 Guild chairs opened their own Road book page
and returned to the seat without registration. Finished with an empty
purse. Recheck the tour after moving any counters, displays or tables.

## 28 December 2026 · Shelves, clocks and the printing press

The lowest mill sail, pies and books could clip the hood near a wall.
Added a visible foot rail and 16 display cabinets, with shared boxes on
the existing stationary body. The extra thickness caught a tray walk
by the high pass clock and cut off a turn in the watch lodge. Moved
those tables inwards. Test restoration at the actual window, inside
the cabinet and beyond the angled corners separately.

In a local Godot probe, sampled wall vertices between 0.205 and 1.476 m,
binned every 4 cm along each panel. At the nearest free player position,
a 0.347 m horizontal hood allowance overlapped the display on 78 panels
before the change. No overlap in 4,202 new samples. This is an estimate
at standing height. Inspected rendered views as well. Behind the press
the shelves were clear but its upright hid the player. Measure raised
work once when building the table. Check only the current hall when
the camera moves, and restore the original material after the turn.
Retried the same view. Moved the alpine hearth so the fire and roster
are clear of the registrar, and stocked the new rear cabinets in the
grain lodge and Crownmere reading room.

Public rooms 1,954, including 13 valid bays, 13 outside corners and
9 blocked saves. Aisles 63 with 2,216 trials. The complete controller
input seat tour passed 618 checks and 2,312 m of walking in 154,600
fixed steps. Physical controls and Windows remain for playtesting.

The unloaded audit now gives 473 descendants and 233 bodies, holding
331 shapes with 68 distinct resources including the seven servers.
The new cabinets did not add any separate physics bodies.

## 28 December 2026 · Keep the three bites below the conversation

In the settled side view of the lighthouse and alpine tables, the
three-bite display projected above the plate crossed the server’s
eyes. Use the row above the stand/cancel prompt at these seven venues.
Look for free space beside that row or in the upper margin when a
close view, party card, toast or the other controls cover it. Allow
the shoulder of a faded character at minimum zoom. Keep the capital’s
existing projection and the full meal and payment timing.

Swept 279,032 camera projections for greetings and the same 279,032
for meals with pad prompts. Included 960 × 540, 0.8×, 1× and 1.5× UI,
plus a dense close pass in Cinderstep. First meal sweep missed a few
views through a faded server at 1.5×. The repeat kept each bar visible
and clear of both faces and controls. These are projected rectangles.
The original problem came from actual Linux renders.

Added 15 live meal views to the camera and seat checks. Dining 208,
public rooms 2,059, kitchens 137, seats 1,458. That last run walked
2,311.6 m in 154,600 controlled steps across all 112 places. It paid for
56 meals and read 56 pages. Only the meals changed the balance.

## 28 December 2026 · The light on the mat

In rain after dark the windows were visible from the square but several
door handles were hard to locate. Give each of the 14 doors a single
pool of warm light under its brackets. The nearby cell owns the lamp
and its halos. Initialise against the current weather, fade by distance,
retire both the light and its power record with the cell. Leave all
permanent pools on their original clock.

Compared seven pairs of daylight and rainy evening approaches in the
Linux Compatibility renderer. Extended public rooms to check the
lighting at the actual handles and release during a sit-down lunch.
The first check assumed every first walk to the Guild was at noon.
The Forge Kitchen case ordered a second bowl just before closing
and actually reached the Guild at 20.48 h. Measure against the
current clock. Repeat passed all 2,087 checks including 21 walks to
the mat and seven releases. Also saw a separate camera obstruction
at the house opposite the forge. Follow up at the same angle.

## 28 December 2026 · Lighthouse Square from the chart table

In the first set of views the new Guild window showed the foot of the
tower. Its lantern was above the frame. Tilt the front panorama up
twenty degrees and give the lantern more headroom. Take the side view
from beyond the nearest brass lamp. Rebuilt the four by four chart hall
sheet in Godot and inspected all four lighting columns in the Linux
Compatibility renderer. Only this hall's resource changes. The player
keeps the same camera controls and field of view.

## 28 December 2026 · Seeing the forge and the mill

The Forge Kitchen approach exposed the inside of a timber rail across
the road. At one real camera position the outer face of the rail was
at 3.645 m from the cottage origin and the lens was inside at 3.493 m.
Use the same local basis and height as the rendered cottages to stop
the lens short of ledges and low cloth. Reuse matching shape sizes.
The 96 regional cottages and 24 in Suncrest keep their original walks,
footprints and home addresses. No capital houses have moved.

At Suncrest, follow the angle of each canvas roof and the oven shelf.
When Bess herself is between the camera and the player, borrow the
resident foreground fade for her coat, hood and umbrella. Restore her
paints before her reply. Other cameras still see her normally.

Checked the problem views again in Linux GL and compared matching
frames. The player and forge front are visible. The oven corner
shows both the player and the walk to the grain lodge. The corner
of the fruit stand still needs an overhead angle, now with 2.85 m
of room above the aim point. Keep a tight turn there in the PC check.

Camera checks passed 46. The expanded sight and Suncrest checks passed
164 and 120 respectively, including the new rain, reply and restoration
checks. A second process loaded the flour on the bank and made the
354.91 m return from that save. Checked in disposable profiles.

## 28 December 2026 · Is there room for another bowl?

A diner can finish a paid portion and open the menu again before a
whole point of appetite has returned. The meter rounded to 100%, yet
the next bowl advertised the full 44 points. Quote the room left when
ordering at a regional table or counter, including the night parcel.
When there is less than one point left show **<1% gain** and warn that
a serving still costs a Silver. Keep the recipe on the map. Eligibility,
prices, meal credits and the host's final receipt are unchanged.

In a disposable GDScript build, kitchens passed 179 checks covering
all seven menus, dining passed 208 and the Pier Walk controller and
resume passed 112. The buyer opened the second order, saw the warning
and backed out with 490 Copper remaining from 500. The day’s Guild
registration comes later on this route.

## 28 December 2026 · Eastgate from the saddle

On the way back from Tideglass a low branch reached across the rider
at the inside of the bend. A trace at the recorded camera pose found
the seeded pine at (151.189, −8.571). Start the pine canopy one tier
higher within 10.5 m of Eastgate. Leave every trunk, path, collision
and random placement intact.

A new sight check casts three lines against the actual canopy triangles
at three places on the bend. In a temporary copy with the old foliage
the two riding zooms each failed with assistance on and off. All other
165 checks passed. With the change all 169 passed. Also reviewed the
matching Linux GL views. Use a physical pad to check the turn on PC.

## 28 December 2026 · From simmer to supper

Seven day and night comparisons showed a lintel clipping the stew and
a candle covering the player. Use a shared base and coal bed, one
surround per town and individual ironwork, dishes, lids and steam.
At 20:00 the same change that updates the sign banks the fire and
covers the pot or oven. Check the morning reopening too. No second
clock or vendor. The Guilds keep their fires and local crests or roster.

Fade the taper separately from the plate and use the top of the
carved backrest to check an edge of the hood. Keep the player's own
chair under the sitting camera rules. At the mill a spindle passed
5 cm clear of the centre ray but still covered part of the player.
Rechecked that pose and the candle in Linux GL. The new tests passed
2,269 public room checks, 46 camera and 169 sight checks. Inspected
stoves in every room, with a second view after closing in all seven
kitchens. Tested on temporary profiles.

## 28 December 2026 · Timber over the tables

At Star Pier a low view of the serving hour left the upper third of
the frame open. Fit joists and a lining inside each actual outline,
including the projections at the windows. One combined mesh per
matching pattern. The room's wall rule looks down through the
rafters when the camera rises above 4.29 m. The largest protrusion
is 27.45 cm. There is no ceiling collision or extra light.

Reviewed 40 Linux GL views across Lighthouse Kitchen, the chart
hall, Star Pier and Crownmere's reading hall. At each of two player
positions per room, two low camera angles kept the lining and three
higher ones cut it away before the lens reached any timber. Also
checked all seven price boards by the stoves. Public rooms passed
2,292 checks and the Pier Walk controller passed 112 with resume.

## 28 December 2026 · Looking past a notice board

At Crownmere's reading hall a view through the back of the board
could leave “LOCAL REQUESTS” over the hood. At Driftlight a corner
of the menu caught the same line of sight. Include the name rails,
chimney plates and printed notices in the local tests. When the
wood fades, its lettering clears as well. Walk round to read the
notice again. No change to stock, service range or physical boards.

A private angle survey used free positions at floor level and the
actual lens, directed back through the centre of a label. Of 14
rooms, 12 had positions for this check. All 277 aligned views
originally left visible text in the path. None did after the change.
Verified 26 pairs of matching captures in Linux GL. Five positions
from this survey stay in the game tests, including news from Bryn.
Public rooms passed 2,300 checks, camera passed 46.

## 28 December 2026 · Leave space for the person placing the order

The warning on a second portion at Lighthouse Kitchen covered the
guest's eyes once Della returned to the counter. Try a narrower menu
beside the pair, reserve the name tab above the price and test the
rounded pixel of the button edge. A server across the room can have
a place in the layout without getting an arrow for distant speech.

A private headless test set the camera at every regional dining seat,
with staff there and back at the counter, at 80%, 100%, 125% and 150% scale.
In the small initial pass at 100% the card covered the centre of the
guest's face 392 times in 1,456 views. After the change, 373 angles
and distances for each setup passed, 167,104 views in all. Checked
that the price, badge, replies and wallet fit, that the guest's face
was clear and the centre of the server's face stayed clear of the
buttons. This is a geometry test, separate from the Linux pictures.

The room check now reopens the actual menu after service, cancels
in the same seat and includes the 125% step. All 2,825 checks passed.
Halls passed 112 including Continue, dialogue 51 and dining 208.

## 28 December 2026 · Count the watch at the square

The last suite of the first full run on 6d8d51f rejected two animation
counts at High. Traced all four animators among 79 loaded groups.
The fountain
was running, the carousel, Windmill Farm and Eastgate were asleep and
the water carried twelve boats. Indoors the only registration was the
sleeping fountain. The second exterior loaded a fresh Eastgate watch.

Keep the streamer. Check for exactly those four registrations at the
right places, the Eastgate post itself asleep, twelve distinct live
boats and no watch held over from the previous view. Verified the two
old assertions failed again in the instrumented build. The stronger
test passed 75 scenery checks. Towers passed 494. Repeat the full run
on the integrated version with the new UI and furnishings.

## 28 December 2026 · Looking up from the road

A continuous controller ride turned up a camera problem that standing by
a tower missed. At the normal street setting of 25° and 5.4 m, looking
along the road, the guard on the ground stayed in view but the platform
could sit above the frame. The harness kept its own log at each approach,
including Eastgate on the city side of the streaming boundary.

* Assisted now lifts the view on the approach by up to 8.25°. The weight
  fades with the angle of the road, the distance, the player's tilt and
  zoom and the direction the player is looking. It comes from the survey.
  Loading or retiring a building cannot move the camera. The player's requested
  pitch, zoom and movement axes stay unchanged. Manual, reduced motion
  and underground play skip the lift.
* On the same 22.23 km ride at 64 m detail, both faces entered the
  viewing volume with an open ray on 54 of 54 passes, previously four.
  These are geometric checks. The ray ends 78 cm before the head to
  exclude the person. The screen can still contain blossom, the rider,
  a railing or a roof. At Three Ways on the way down, 18 of 119 samples
  in the frame had both rays clear. Try slowing at the junction.
* The second ride used the same 94,437 movement steps. The nearest
  guard was 6.81 m from the horse's path. The 27 posts were staffed
  before the rider came within 50 m of each one. At most two posts were
  active together. The permanent test also checks zoom limits, opposite
  headings, monotonic tilt, both heights on Pier Walk and reduced motion.
* The staged headless run passed towers 533, sight 169, camera 46 and
  halls 112 including resume. The separate Pier Walk comparison used
  the same mounted pose for each pair of Manual and Assisted samples.

## 28 December 2026 · Reading Three Ways from Suncrest

The return view past the lookout showed the mast through the backs
of the Cinderstep and Crownmere signs. The four arrows now straddle
the post, with the names outside both faces and a brass point at
the travelling end. The stream, sign cutaway, route coordinates
and collision footprint are unchanged. The tower check looks for
four pairs of outward-facing names on the actual streamed sign.

## 28 December 2026 · Copper Ascent on horseback

* The first framing pass left as little as 1.8% above the centre of
  the Red Peak archer's face at the best clear point on the uphill
  bend. The Assisted view now accounts for the surveyed height of
  the platform base. It gives the player the same response whether
  the tower is loaded or still outside the scenery radius.
* The repeated ride with gallop released near towns and gates covered
  21,966 m in 110,137 steps. The best margin on that bend rose to
  4.8%. Both guard rays were clear together for at least a moment
  on all 54 passes. Three Ways on the way back remains a short view
  of both guards. An extra test on the bend checks headroom, with
  uphill tilt control sampled at every post.

## 28 December 2026 · Turning back to the orchard

* A first film pass from the saddle went through a lowland fruit
  canopy and the adjacent lantern. The existing sight check for
  signposts now knows about the two local trees and both pieces of
  the rest sign. The lamp and the tree are still solid. A player
  looking up from a picking spot sees fruit. An overhead view can
  cut back the leaves to keep the character visible.
* At a long zoom some cameras sat inside the gallery across the
  road. The new local bounds let a viewer see through an obstructing
  section, including its archer. Turning back restores the same
  lookout. Ground interaction and the host's guard rule stay live.
  The extra tests visit the actual loaded post and both picking spots.
* Rechecked the 85 mounted angles in the Pier Orchard turn and
  1,512 lens positions at the twelve trees on six roads. Each line
  to the head and chest cleared the sampled local drawing meshes
  after these changes. This geometric test leaves out moving people,
  wind in shaders and distant scenery.

## 28 December 2026 · A view down the pavement

* With Doors & stairs on, the old street angle looked through
  several of the new buildings on the way out. Each doorway now
  looks across the pavement, including between the Suncrest cottages.
  A forward stride held through the cut carries on straight off the
  mat. Turning the camera or changing the input gives control back.
  With guidance off, the view stays where the player left it.
* Covered porches, the suspended grain tray and projecting gables can
  clear a sight line without changing zoom, tilt or collision. A night
  check caught a lamp disappearing with the wall. The light now belongs
  to the same streaming cell and keeps its usual position and hours.
* The 21 actual exits and new control checks passed in publicrooms
  (2,875 checks). The route table starts the second and third walks
  after 26 held steps and release. Two checks gave the same distances.
  A separate diagnostic sampled 1,176 doorway views and 4,116 more on
  the first four metres. A bakery flag and the roof opposite accounted
  for the last fourteen blocked views. Facing the gap at 45 degrees
  cleared all fourteen on the rerun.

## 28 December 2026 · Separate pack checkpoints

The party test used a list of older playtest names when inspecting
a packed host save. It now requires one regular host checkpoint in
the isolated Godot folder. The tests cover a current pack, the
ordinary source folder and the ambiguous case. Neither the game's
save format nor its loading policy changed.

## 28 December 2026 · Hold a step through the door with friends

On Linux, a host and three guests walked through the Lighthouse Kitchen
doors and ordered at a table. A disconnected diner rejoined, the host
reopened and every guest changed slots. The second circuit now holds
forward through each exit and checks the street position on release.
All nine held exits in `halls` passed across six dining rooms and two
Guilds, including a return to the forge and four exits into rain. Each
walker moved 0.93–1.41 m down the apron with no sideways drift. The
input override cleared on release. The reader who skipped a meal took
123 seconds to reach Snowcap while the three fed runners reached their
posts in 45 seconds. These are simulated actions over ENet loopback.

## 28 December 2026 · Four roads, then four seats at the same table

Three supplementary tests used fresh Git archives and the real ENet
launcher. Only the test scenes and launch code changed in those copies.
All used Godot 4.7.2, Linux, isolated profiles and loopback. The
instruments and run logs are in the private check archive under `network`.

* Put four players beside Northern Road, Forest Pass, High Pass and
  Island Steps. The nearest starts were 835.98 m apart. In separate runs
  at Living World `30c94a3` and Halls `0b3d3a2`, all four players met
  different residents at about 13:16, accepted in the dialogue and used
  simulated stick input. The host measured 36.001 m alongside Rue,
  36.024 m for Bryn and Tess and 36.017 m for Lark, in both versions.
  Largest resident step on the host was 4.14 cm. The local process
  frames included up to 26.87 cm in Living World and 33.1 cm in Halls.
  After a restart with three different guest slots each kept exactly
  one contact and one walk. No confidence, item or charge for repeating
  the answer. The world reopened at 13:31.
* Started four players on the same Phase 5 timetable. Three ENet
  sessions saved one personal biscuit repayment, a shared delivery,
  one kept invitation and one shared crust. Opened the same host in
  Halls twice. Four people read the mill and tin pages at Suncrest.
  The reader with three days of visits kept the soft middle and the
  receipt, moving from P3 to P4 for the last reading. The visitor with
  one shared bite kept the crust. The other two saw no private notes.
  No duplicate wages or leaked notes in shared progress. A first script
  compared the receipt array and witness dictionary by object identity.
  Reproduced that false failure with two parses of identical data.
  Compared whole memory and bag contents by value, checked that removing
  either field was detected and reran all five sessions successfully.
* Whistled up Bramble, Honey, Lark and Ink. Used 64, 220, 104 and
  220 m view ranges. The host lined the riders up in opposing pairs by
  the three Pier Walk towers and in single file by Trough Hill on the
  Northern Road. Sixteen short rides with movement input covered 293.51 m
  in total with no slide collisions. The closest pair of riders came
  within 2.87 m, measured centre to centre. Passing the scheduled mail
  coach with Rue aboard left 3.06 m clear of the wagon and 3.56 m
  clear of the team after accounting for radii. All four dismounted.
  Four distinct owned horses, four empty purses and four empty bags.

## 28 December 2026 · All sixteen multiplayer modes with disposable profiles

Ran all 16 multiplayer modes at `0b3d3a2` on this Linux machine without
any other Godot jobs. Each mode used the regular ENet timers, a fresh
host and disposable guests. One full pass took 3,495 seconds. No
retries were needed during this pass.

* `halls` and `kitchens` covered a seat dispute, leaving during a
  bite, rejoining, rain, all seven rooms, one Guild card and one
  packed loaf after saving. With the players separated, three could
  sprint and the reader who skipped lunch walked. On the approach
  to each of the four chosen watch posts, the bow and ground guards
  appeared 52.63 to 53.60 m from the base.
* Default, `suncrest`, `combat` and `wild` covered changed seats,
  the full Item Box, old rewards, horses and restart in the field.
  `living`, `keeper` and `relay` covered private promises, Fenn's
  one rescue after two requests and Tess walking past midnight.
  P2 returned as P4 to meet her at 03:46. Two buyers tried for the
  same offer. One sale left one bag after Corin received both.
* `guild`, `branches` and `desks` included the tin, the escort,
  one promotion, a delayed delivery and the same receipts after
  reopening. In a separate rendered ENet session the notice board
  inside Bell Nursery and the skillet rack outside went from
  expected stock to three pans, then to two after a purchase.
* `depths`, `homes`, `trades` and `welcome` included three active
  floors, a lease contest, a visitor key revoked during an offer,
  one payment by Willa while the keeper was away and four title
  menus through a host restart and Rejoin.

For screenshots only, allowed longer test waits, drew the four
outdoor player views one at a time and extended lost-peer detection
in the second session of the capture script. A simultaneous software
draw had dropped a peer. One synchronous frame also took 2.93 seconds
before the departing player sent their leave action. That finished
the 2.5-second service and spent the Silver. Repeated the run with
the action on the first bite before recording the last local picture.
The host cancelled the interrupted dinner. The ordinary headless run
reproduced this cancellation. These experiments cover loopback and
simulated button input. Internet latency, controller feel and native
Windows behaviour remain open for the PC.

## 28 December 2026 · Shorter steps for the first sight of a lookout

A four-process evening drive on `0b3d3a2` recorded 41.93 ms for
the keep at Pier Orchard in one headless test. A different run had
four software GL contexts, a first draw before admission and no full
scene draws while moving. The gallery there took 80.84 ms. One of the
other galleries took 89.31 ms. Some long process intervals occurred
far from a new tower. The host still moved runners by at most 12.26 cm
on each physics tick. Keep local presentation and shared positions
separate in the PC review.

* Tried spreading the shapes across updates first. It helped, but
  baking the whole pattern at the end could still take 65.85 ms in
  a same-process comparison. Next accumulated the surfaces with
  each layer. The final design splits the masonry, corner posts,
  pairs of faces, deck, rails, roof, shelter and store. This keeps
  material order and saves the same finished geometry. No new
  timed task or worker thread. Each step takes an existing stream
  slot and observes the same elapsed-time budget between calls.
* The cell owns the hidden pattern. Leaving the area mid-build
  releases its nodes and progress. A replan can keep working on an
  active cell. Completed visits share one mesh per section. The three
  recent designs still own no people, lighting or signals. Only the
  final step registers a visible section with the camera and weather.
* Four pairs of fresh headless launches exercised all nine designs
  at two brightness levels. The 54 geometry and material checksums
  per pair matched before and after. All temporary nodes and halos
  were released. The median trial's longest cold construction call
  fell from 14.55 to 6.58 ms. The median total for all nine designs
  rose from 158.0 to 210.5 ms. Returning uses the same three
  single-step cache hits per post.
* Timed both sets of art callbacks in one process with copied
  primitive caches, alternating which ran first per style. The
  first comparison driver preloaded the original game before
  Settings was available. Changed the driver to load both on
  startup after the autoloads. The final prototype shortened the
  longest step for 200 of 216 fresh parts headless and 213 of 216
  with software GL. The GL test also had a single 90.219 ms call.
  Keep measuring the tails. None of these are frame-rate results.
* The new interrupted cell test covers all three sections with
  changing stream anchors. 578 tower checks and 75 scenery checks
  passed in an isolated copy on Linux with Godot 4.7.2.
* A single 64 m view ride from the bridge covered 22,234.61 m in
  94,437 movement ticks through midnight. Honey reached all 27 pairs
  twice. Both guards were ready at least 52.057 m from the base, with
  6.81 m to spare between the horse and nearest ground guard centres.
  Clear head rays at least once on all 54 approaches. The return past
  Three Ways still gave just 18 clear samples. Slide totals on the
  capital and mill lanes matched the previous drive. No additional
  contacts, no halt at a gate. With this result the shorter pauses
  on first assembly are worth the extra preparation work.
* The scratch ride ran alongside the menu and public room checks.
  Halls 112 including Continue, public rooms 2,875, camera 46, book
  129, Living World 129 and scale 9 passed. No time comparisons
  with that load. Repeat the full game, networking, camera and
  packaging checks from the new source checkpoint.

## 29 December 2026 · First-day shifts on Continue and Host

* A repeated comparison with 17 and 1,041 schedules gave 20 or 21
  enabled bodies at 13:08 on day one. Recorded every change in body
  identity over 34,560 ticks. The difference could be reproduced by
  having Lyra wake at 13:06 or 13:24 after night watch. At either
  wake time the small and large runs agreed on every person.
  Starting the benchmark with the same seed before building the room
  made all five count samples identical across the three populations.
* That raised a separate question about loading real saves. In the
  direct room menu the town can plan today's hours before the player
  chooses a world. Restoring another first day set the seed correctly
  but kept the menu's household shifts. The packaged title enters
  with a pending choice and was already correct. Reproduced the menu
  defect on the older 0.17.0 game and at 8b1c354, in both solo and
  hosted saves. The test used two deliberate seeds at opposite ends
  of Lyra's normal nine-minute variation.
* 422db97 recomputes the twelve shifts in HomeTime.settle when loading
  the world. The game already uses the same calculation at day change.
  This adds no work on a normal tick or on a walk through a door.
  No changes to time, weather, travel payments, file formats or protocol.
  The new regression failed with the old loader. All 75 home checks
  passed with the change in both source trees in disposable copies.
* Twenty separate headless launches included creating the saves and
  loading them in new processes. Ten of the twelve end times changed
  in each of four uncorrected menu restores. All twelve agreed after
  the fix. Lyra's collision and visibility matched her shift. The title
  choice matched before and after. The four travelling residents kept
  their legs, wages and scheduled positions at the same instant.
  The instruments used the actual direct menu actions and the choice
  passed from the title. They did not exercise the title controls.
* The 0.17.0 files and branch are unchanged. A private two-file patch
  for the older source contains the same loader and regression.
  Applied the patch to fresh Git archives of both revisions. Both
  files matched the current source exactly. All profiles disposable.
* Ran eight comparisons through ENet, 16 host sessions in all. The
  guests changed slots and had different household times on their
  menus. Each version saved at about 10:05 and resumed with the
  opposite preview. The uncorrected games followed the preview in
  both directions. Both fixed games followed the saved shift. All
  16 corrected views saw one Lyra walk out near her door, within
  five game seconds of her planned 13:06 or 13:24 departure. The
  host restored the four route positions and purses. The check
  placed the observers and skipped ahead to 13:03. It measured
  visibility, collision and movement in real time from there.
* Traced Tess across midnight with the regular four-player relay.
  On 0.17.0 with and without the change and the 0.24.0 checkpoint
  `422db97`, all 10,081 host samples agreed on time, position, target
  and phase. The two watchers on the High Pass left. The host closed.
  Two more watched on the Old Road. The original High Pass guest
  rejoined in P4 and saw Tess come through the gate. Across the
  three runs 12,176 sampled guest targets matched the host in order.
  Horizontal movement matched the client step rule to 0.2 mm in all
  24,937 guest steps. The largest visible change in one frame was
  57.06 cm over eight physics steps. This is a hitch to check on the
  PC. The three runs each saved one handover and one purchase.

## 29 December 2026 · Point to the nearer Guild service

* A reader in Mossbell stood at the notice board through Bryn’s
  late arrival and the first sale. The pictured stock count changed
  from Due from Bryn to three skillets and then two. The compass
  still said 7 m. The action already picked the closer service.
  The compass always pointed across the room at the registrar.
* The walking test reproduced the 7 m reading at a 2 m approach
  to the board on `422db97`. Added checks against the actual
  direction and distance at every notice board, desk and night
  counter. A single service location calculation now drives the
  prompt and compass. The chart, route pins and office actions
  stay as they were.
* Ran the same walk with the change. All 21 readings agreed,
  including 2 m at each notice board. The headless public rooms
  suite passed 2,896 checks on Godot 4.7.2.

## 29 December 2026 · Halls and Watch · Ashwood arrival

In the first network run on `932cc35`, fifteen modes passed and
`--wild` failed at the fourth guest's arrival. The check required
a position, a wildlife snapshot and a fighter record together as
soon as the position and wildlife were present. They use separate
ordered ENet channels. Temporary copies of the test held back one
sender by 300 ms on the crossing from Suncrest to Ashwood Camp.

With the fighter delayed the original assertion failed. The guest
was at the correct entrance with three living animals, one active
pack and no local fighter yet. The revised test checked the pack
immediately. It then used the ordinary bounded wait for the visitor
and required the unarmed fighter, location and same three animals
together. That took another 303.645 ms in the delayed case. Delaying
the wildlife update instead also passed. Both four-player trials
carried a single badge through rescue, restart and a seat change.
On return we now check the local pack and visitor again.

The committed change is confined to the wildlife party test. The
delays and diagnostic traces were private test fixtures. No changes
to simulation, rates, guest authority, save formats or export.

## 29 December 2026 · Halls and Watch · A timing check at the fork

At `5b1b455` the Linux headless run passed all 85 suites with 20
resumes, 105 launches and 15,214 counted PASS lines. The 16 network
modes also passed. A separate six-process walk behind Tess found
something the connectivity test could not see. She waited 24 minutes
47 seconds in Tideglass for work on a road nine hours away. In a
delayed grain delivery Ena also walked the same road both ways
before taking Foundry Trail.

Check the time at the affected road, look ahead to the next transfer
and continue a diversion after a meal when the shortest path would
turn around. Allow a longer wait when the alternative would put the
carrier back here after the repair. All decisions still belong to the
host and use the existing clock, cached paths and save fields. The new
regional lives checks cover a saved repair wait and a saved meal on
a diversion. The comparison normalises both nested trip dictionaries
through the same JSON reader so numeric versions and string keys have
the same types.

Before committing, I tested the change in disposable archives of
`5b1b455` and `30c94a3`. Both produced identical trip and shift logs.
At Tess's pace, 56 ordered pairs at 508 starts in the five-day calendar
gave 28,448 arrivals. Compared with the old clock, 504 arrived earlier
and 27,944 exactly as before. There were no repeated towns, down from
101. The 17 longer waits, up to 7½ hours, all saved time. The 1,200
ordinary days across 16 weather seeds had no repeated towns even
before the change. Holding Ena at work for four game hours reproduced
one. On the new clock she reached Una at 09:31 the next day instead of
10:21. This comparison used the host delay call. It leaves the original
Living World and Oak branches and their playtests intact.

## 29 December 2026 · Restoring an overnight journey

The full regression at `3e55a27` stopped on the residents test. The
new full precision JSON comparison fixed a type difference in one
case but rejected two adjacent floating point departure times in
another. On day five, while Nima was paying for a bed, Rue’s restored
departure differed by 5.82 × 10⁻¹¹ game seconds. The route, distance,
waiting time and measured actor positions all matched. Nima delivered
her charts once the following morning.

Compare every saved trip field directly. Keep the route, version and
field list exact. Allow at most 10⁻⁸ seconds or metres per measurement,
independent of the day. The test changes and removes each field in
turn and rejects even 0.0001 seconds extra. The focused repair and
overnight replay passed in Halls and in the disposable Phase 5 archive
with the same timetable changes. This only changes a test. The game
continues to write and read its original save format.

## 29 December 2026 · Leaving at the moment of a bake

A diagnostic left several days for the last solo save to settle. Rue
departed, arrived and supplied Bess. All three messages tried to read
the size of a viewport that had already closed. This also happens in
one normal tick. In a fresh Guild test, saving at 11:59:59 and closing
at noon baked the right four loaves but logged an engine error.

Continue to settle the tin, credit the player and save the last
instant. Only refresh the view and announce it if the room HUD is
still in the tree. The same 94 Guild checks now finish without errors.
They include the previous second on disk, the batch present after
exit, a rejected second bake and the original balance. The hosted
dispatch path has no change.

## 29 December 2026 · Halls and Watch · Leave room at Suncrest

The timetable could send Ena straight to Una and still fail to get her
there. Holding the conversation at the oven until 11:00 left her waiting
on the coach step during the Foundry Trail repairs. Paz stepped down
at the same point. With a player present, six neighbours boxed each
other in. One overnight test lost more than 61,000 game seconds stuck
in the queue. No delivery or wages.

Let a waiting walker use the verge across from the coach. Check the
way back and both corners at a dead end. When that fails a neighbour
at the edge can make space. Sweep each step again as people move.
Spread any physics correction over walking steps and keep the existing
elapsed time and offset in the save. Two residents saved in exactly
the same place may separate for one swept step with contact between
them restored immediately. Players and the street remain solid.

I found one more problem by placing the test player on the verge.
Repeated contact moved the player 84 cm over the wait. A check of
the next physics step alone still let a grazing contact move the
player 2 cm. Use the visitor's actual radius and leave a walking
margin. Check again after a short pause.

In a disposable archive based on `3e55a27`, the 75 traffic checks
passed. From a shared saved step Paz reached lunch and Ena left room.
At the centre and edge of the verge a stationary player stayed put
and she finished the walk when they cleared the space. In the close
evening group Rue took the coach for one fare, Ansel started home
and Ena covered 21.06 m in the first nine seconds past opening.
No changes to the save or protocol.

## 29 December 2026 · Mill Bakery shelves

A close shot from the oven showed daylight under the three rolls on
the back shelf. The bottom of each was 7.5 cm above the board. The
same centre-height mistake left smaller gaps at the two windows and
on the cooling trolley. Use the top of the board and the height of
the scaled bread to seat the rounded bottom in the wood.

The public rooms test builds all three displays before batching,
measures the bottoms of the actual meshes and checks their supports.
On the original shapes none of these 19 rolls touched the board.
The same test now finds six at the windows, three beside the oven and
ten on the trolley. The change leaves doors, collision and prices alone.

## 29 December 2026 · A rider at the coach turn

The test on foot left another problem hidden. Waiting on Honey
beside Ansel could move the player 39 cm without any stick input.
Checking the wagon still left a 39 mm push on the opposite side of
the stop when the lead horse swung round. Test the wider space just
before each step. A walker can slide along its edge and try again.
The host can hold the team's heading for part of a turn without
changing the path. Other players receive that heading as usual.
Only nearby bodies do this work. The saved timetable remains the
source of the journey, wages and fares.

The 89 traffic checks passed in a disposable copy. Two new trials
use a mounted player at the verge and beside the departing team.
In the latter the nearest clearance was 39 mm. The rider stayed
put. A separate sweep repeated the same 13 clear starts with
64, 104 and 220 m views. Honey stayed put in all 39 trials. Rue
paid one fare on 33 rides. Six times the player blocked the way
until the coach had left. Once the player rode away Rue walked
home, keeping the fare and his one delivery wage. The same timetable
survived a JSON round trip. All 54 on-foot trials matched
the previous results, including recovery at a deliberately overlapping
start. These are controlled positions in the real street, reached
by a test fixture. No physical pad was used.

The Oak measurement script now verifies both timing windows.
For this fixed seed, neither game makes a new route search in
the 1,800 whole frames. In the second 1,800 clock steps, the
revised planner builds two more trees for the larger populations.
These are the first requests to leave the incoming road behind
at Starfall and Mossbell. A separate diagnostic recorded every
query. Of 512 and 1,024 synthetic journeys, respectively 11 and
16 used one of those answers at a break. No such query was
needed by the 17 people with written schedules in that window.
Keep checking the same dispatches and activity changes, number
of probes, state sizes, active travellers and four player payloads.

## 29 December 2026 · Turning into the mail coach

At Suncrest two guests watched the 17:45 service while the host
was in Mossbell and a friend was in Cairnwatch. An early check read
the packet received between ticks against the previous drawing of
Rue. At the next physics tick he was on Paz’s pivot and his seat was
exact. Measuring the model separately found a real jump of about
26 cm. The offset from the coach centre turned with his shoulders
until the moment of departure.

The step now lines up with the actual bench as Rue turns. A guest
meeting the parked coach halfway down the steps also gets the
arrival direction. Replay the same full shift with `coach`. It tests
both climbs using the host's own packets and a fresh viewer at
each stop. At 30 samples per second, the largest change in the
model's offset on the unobstructed climb fell from 58.8 to 0.91 cm.
On the way down it fell from 6.35 to 0.83 cm. At North Bridge a
fresh viewer saw the team within 0.06° of the continuous view,
previously 179.95° away. The new replay failed three checks on
`34103d1`. Both `coach` and `traffic` passed on this change in a
temporary archive. This checkpoint changes the drawing. A separate
occupied landing check still needs to cover the stationary team and
riders on both sides.

## 29 December 2026 · Halls and Watch · Room to step down

We tried the return stop at North Bridge with Honey waiting where
Rue usually lands. Re-enabling his capsule moved the stationary
rider 1.25 m. At Suncrest the equivalent displacement was about
a metre. The parked horse also had a collider at the opposite end
of the coach for the three seconds Paz took to climb off.

Use the normal step if it is clear. Check the two ends of the coach
if the step is occupied and wait if there is nowhere to land.
The travel clock and the existing saved offset keep the remainder
of that movement. There is one wagon. While the team turns the
host checks the two arcs, then each short forward movement. If a
rider still occupies the only clear side, the team waits. At rest
there are no arc checks. A new shift can start once the team has
room to face the road.

An unfinished turn can add one optional angle to Paz’s record.
The reader rejects an invalid angle, a moving carriage with that
field or a different owner. The protocol 43 guest can receive one
extra float before the nearby actors while the team is turning
or waiting to turn. Actor records retain their stride. Distant
players keep the old one-float stop header. Old slots require no
new field. Reopening a stop reinstates the parked collision before
the next player movement.

Two guests in the first four-process arrival saw the parked
carriage jump 45 and 53 cm ahead of the approach. The host recorded one fare.
A guest now eases the dock from the
last visible pivot using the traveller’s catch-up speed. In the
repeat, the biggest carriage step across the approach was 16.7 cm,
with no split between the horse and parked collision. The host
was in Mossbell and the fourth player in Cairnwatch.

The final staged `coach` run passed 107 checks, including a 1.30 m
gap recovered in steps of at most 13.7 cm at 30 Hz. Eight JSON
reopens covered stepping down, waiting and moving. A distant
Crownmere packet remained four bytes each time. At the two stops
Honey stayed still until steered away. Tests use disposable profiles
and real game physics with arranged approaches. The Phase 5
comparison and earlier builds retain their original dismount.

## 29 December 2026 · Halls and Watch · A clear view of the coach

Moving east on Honey to let the team turn at Suncrest put half
a straw roof in the Manual camera. At x 45.35, z −959.44 face
108°, tilt 32° and use a 6.8 m arm to reproduce it. The lower
camera walking past the same doorstep was clear.

A streamed row still shares its mesh. When a private cottage
blocks the line to the traveller or the top of the hood, leave
only that instance out of the draw. Restore its original transform
on the next clear view. The controls, zoom, catalogue, standing
room and permanent physics bodies stay the same. The other six
towns also use these houses.

An early box test hid a house unnecessarily in 1,414 of 15,556
poses, often after assistance had already brought the lens forward.
Testing the mesh after rejecting distant rows matched 1,450
obstructions across 20 marks. An independent pass over the
individual triangles found no missing or extra cuts in that sample.
The first attempt to index the thatch on demand took 11.085 ms.
Build one index per shared design with the town meshes instead.
The nine took 39.55–96.30 ms together at startup in three software
GL launches, about 6.98 MiB of static memory per process. Median
roadside visibility time in those sweeps was 16–18 μs. The longest
individual call was 27.89 ms. These are wall times on Linux.

The expanded sight check caught 18 failures on the previous game.
On the staged repair the same 209 checks passed headless and with
OpenGL. The dummy renderer keeps the count but returns identity for
every instance. The display run also verifies which houses remained
and every transform after the turn. This covers specific sightlines,
including reloading the coach lane at low detail. Try a slow camera
pan and a gallop through the rain on the target PC.

## 29 December 2026 · Watch the guest as well as the host

Two of the sixteen ENet modes needed repairs in the test driver.
In the yard, two successive polls could miss a short rebound or
see different sets of players. Draw the blade before stepping up,
watch both rebounds on the guest's physics ticks, and check each
contact at the host. The two swords must do zero damage. Verify
the returning guest sees all four sets of equipment, the spell and
the damaged target together. The normal drill and two variations
passed, including one where the guest's view expired and returned.

At the mill, slow admission could put the test clock ahead of the
chosen spot on Rue's approach. Turning the clock back left the
test reading a previous copy of his diary. Prepare returning guests
while the host is closed, admit them in order and accept a later
meeting without rewinding. On the next two visits wait for the guest
to see Crownmere and leave the courier behind before offering the
next conversation. Check the day's number and who can speak at
both ends. Two normal trials and one with a guest held back for
over two minutes passed. P2 came back in P4 with the same promise.
The third contact still needed a third working day.

These checks ran in temporary Cloud archives with four Godot
processes over loopback. The three changed files are test drivers.
The game keeps the same clock, visitor keys, rewards and guard timing.

## 29 December 2026 · The last few metres to the Stag

One Oak ride stopped 2.25 m from the mark on the way back from the
stables, before the timed trip to Tideglass. There was no contact
record on that run. Fourteen repeats at ordinary speed cleared the
crossing. In a slower experiment on both builds Honey met Wren and
coasted to a stop 3.65 to 3.69 m short in all four cases.

If the rider stops short within braking distance, the test now
nudges the stick once towards the Stag for at most 140 ticks and
lets go again. It still requires arrival inside 2.10 m and counts
the extra time, distance and hunger. All four slow approaches on
Oak and Halls finished inside 1.19 m with that input. The paired
benchmark uses this same driver on both archives. No changes to
pedestrians, horse physics or the timed ride.

## 30 December 2026 · Eight towns and the hours between them

In the private comparison, all 56 directions between towns still
worked with each of 11 links closed. A second experiment used 508
departure times in the five-day freight calendar. Each run had the
same 54 Copper, weather seed 713 and Tess's walking pace. It ended
at the last town centre. The original Phase 5 and a later town
prototype gave the same rows. They matched again after I applied
the new travel decisions to both.

The largest change came at 14:15 on day three. From Driftlight to
Cinderstep both walkers crossed Lantern Causeway. In Starfall the
revised walker went west before tomorrow's work on Foundry Trail.
The earlier plan led to Suncrest, Crownmere and the High Pass.
Going by Mossbell saved two meals, 6 Copper and just over 16 game
hours. Across 28,448 departures, 504 arrived earlier, none later.
The comparison book replays the records. Its offline browser check
matched 52,471 original and 51,892 revised events across both plans,
including every pause for repairs, recorded purse and road choice.

In play, try a different decision. On the fourth morning, talk to Ena
at the mill until eleven. She can wait at Suncrest, share the space
with the coach and leave at 18:00. Check the stock the next morning.
The real shifts also depend on visits, conversation, weather, wages,
sleep and when the customer opens.

## 30 December 2026 · Four stations and an empty road

Used the same Linux x64 Cloud computer for the final pairs after
a change of machine. See docs/performance/2026-12-28-halls.md and
the eight data files next to it. One comparison put four observers
in one host. A second ran four separate Godot processes on loopback.
Each person used local detail at 64, 104 or 220 m. The stations were
on different roads with Rue, Bryn, Tess and Lark.

Across 24 connected runs, all four travellers agreed to a millimetre
on the host at every one of 1,800 ticks. In each run only those four
got detailed host movement. Each guest had one local traveller. With
17, 529 or 1,041 schedules, the host processed 23, 1,234 or 2,439 due
items, with at most 2, 7 or 11 on one tick. No new route searches.
With everyone inside, 300 ticks passed with no traveller movement
callbacks or bodies. At 1,041 schedules the queue still processed
320–325 items. The final saves contained the same 17 authored jobs.

At 1,041 schedules the median of two host frame p95s was 19.68 ms
for original Phase 5, 22.08 ms with the four travel repairs, 20.92 ms
for Oak and 21.10 ms for Halls. This includes a 60 fps cap. Extra
journeys are artificial. The trial does not measure a dense crowd.

Thirty-eight paired benchmark rides finished. At 104 m a Halls
trip had two intervals over one second near the inn, the longer
one 1,242.214 ms. Sixteen more rides with script and Linux timers
did not reproduce the long stall. I kept the original measurements.
Test a cold start and a direct indoor restore on a real GPU. Guests
can see several steps together even with continuous host motion.

## 30 December 2026 · Pier Orchard and the regression pass

The full run stopped on a script error even though the tower suite
printed zero failures. Its call to the roadside camera check still
had two arguments. The cottage cutaway now also uses the rider's
height. The live town already supplied that value. Typed the test
reference, used the mounted lift for the two saddle poses and zero
at the trees and gallery, then restored the actual blend. All 578
tower and 209 sight checks passed in an isolated copy.

At `fe292d5`, `node tools/astra/check.mjs all` passed 85 suites,
105 launches and 15,372 PASS lines, including the seven restored
orchard checks. All 16 four-player ENet modes passed at `b086805`,
before that test-only change. The kitchen guest who left during a
bite kept 500 Copper. All three others paid once. Every guest changed
slots on the second visit. One kept the private promise. All nine
exits went straight. The four sentries were ready at 53.11–53.69 m.

Checked solo and hosted saves with backups and a second load from
16 source revisions, including the original Phase 5 and Oak tips.
Oak characters on each of 41 new footprints returned on safe ground.
Tess kept her position on the High Pass. These tests use disposable
data, scripted input and one Cloud machine. Windows, controller feel
and a multi-machine party are still PC checks.

## 30 December 2026 · The two private Windows playtests

Built Halls and Watch 0.24.0 from
`59087edf489cd656a808d414e38ccb4f27936720` with Godot 4.7.2.
The four files in the unsigned Windows x64 ZIP use the separate
Starfall Halls and Watch playtest folder. This is Story 32,
hosted 31 and protocol 43. ZIP SHA-256
`ec102923b689645c60cbe54a9c9130c81eaa2a5220ccca9557346c9dd4e17f6f`.

The extracted data passed 372 opening, interface and movie checks
and 257 scripted controller checks. The five routes cover breakfast,
Oak, the mine, the Tideglass round trip and the starting controls.
Six ENet modes ran in 14 sessions, including the interrupted diner
who returned during lunch and the Guild member who earned a payment
while away. Leaving during a bite freed the chair and cleared the
plate without a charge. The returning reader still had the private
promise.

For the separate 0.17.0 comparison, started at
`30c94a330071a93fd7423f31ea1377009d92e285` in a temporary directory.
The four changes handle saved hours, known repairs on a later road,
waiting for a coach and passing a rider. The original branch and
its playtest remain intact. Of the 303 staged files only the profile
setting and five game scripts differ from the original package.
This copy uses Starfall Living World hours and roads playtest,
Story 25, hosted 24 and protocol 36. ZIP SHA-256
`f6a7066086b552e065b98f539e8b24772310c066a193b98417c3fbc65d07df8c`.

Both source and extracted data passed 482 checks and two controller
routes with 44 and 20 checks. Three ENet sessions with the pack kept
one repayment, one delivery and a private confidence while the same
guest moved from P2 to P4 and back. The later coach boarding and
camera changes belong to Halls and Watch.

Both game packs opened the menu, started solo and resumed in a Linux
release player. The file check identified the wrong pack in two
deliberately mixed temporary folders. All runs used isolated Cloud
profiles. Use the same ZIP for every player and keep each version
in a separate folder. Check cold starts, native Windows rendering,
pad feel and a real network during the PC playtest.

## 29 December 2026 · Armoury 01

Added nine combat-area designs, three moves per weapon, Item Box formation,
timed charges and a controller move list. The main game supports variants
in the training yard, wilderness and dungeons. The host selects legal
targets and validates hits, movement and pickups. Protocol 42 includes
live weapon, cast, mark and cooldown state. Story and hosted save versions
are unchanged. Desktop packaging now includes the new models and shaders.

Replaced attack guides in guardian encounters with in-world cues. Keeper
Arena 1.4 and Aquatic Workshop 4 keep coaching in drills. The workshops
remain local playtests with separate builds and source copies.

The full 77-suite run passed on Godot 4.7.2. An initial mine shutdown
warning did not recur on fresh and resumed standalone checks or the full
rerun. Four-player source tests passed for combat, wild creatures, keeper
and depths. The Windows pack passed the four-client combat run, including
a late join, disconnect, rejoin, ward, heal and host checkpoint. The full
training snapshot measured 892 bytes. Both desktop packs passed 183 yard
and 31 field checks. The field covered Fenn, Mara and persisted pickups.

Keeper passed 237 checks with 162 special casts. Aquatic passed 1,376
checks across 54 matches. All three Windows applications booted in
disposable profiles. Native Mac launch, physical gamepad feel and
cross-device tests remain open. No new story, price, unlock requirement
or Cloud merge. See [the move guide](STARFALL_ARMOURY.md).

## 29 December 2026 · Sawtide

Sawtide curves upwards in the forward guard. The teeth, charge glints,
tip marker and cutting edge now follow the blade. The hilt, hand pose
and attack timings are unchanged.

The new yard test checks the point at rest, the grip and leading edge
on both diagonal cuts and the overhead finisher, and three distinct
hits for the original damage. Both desktop packs passed 195 yard and
31 field checks. The four-player test and both workshop checks passed.
Windows launched with temporary saves. Mac launch and physical
controller feel still need testing on hardware.

## 30 December 2026 · Starfall 0.24.1 desktop playtest

The private desktop build at `d6b1830` combines Oak and Road, Halls and
Watch and the local Armoury. Both packages use protocol 44 and their own
playtest save folder. The review branch stays separate from master during
player testing. See [Dungeon travel](STARFALL_DUNGEON_TRAVEL.md).

A cleared solo vault in each of six towns offers a rematchable Keeper.
The attacks need more space than the original vault provides, so the
fight runs in a full-size arena while the vault waits. Bells, ordinary
guardian loot, descent and co-op progression keep their existing rules.
Orchard Mine and The Copper Works remain introductory shafts. Trials
also offers the Keeper drills and three mounted hunts at Whistle Pier.

The desktop test shortcut opens unsaved travel to any of eight shafts.
Select one of six floors and twelve weapons, change weapons in place
or reset the room. Grozabrand is available separately in Keeper fights.
The test never opens a network session or gets a player save path.

Verification on Godot 4.7.2 with disposable profiles

- All 87 source suites passed. A local reporting helper failed while
  adding up the results. Each suite's exit status and PASS marker were
  checked separately and the helper now counts booleans.
- The Windows executable started, played solo and continued a save.
  Both desktop shortcuts were checked. The Windows and macOS packs
  each passed 288 travel checks on Windows including every combination
  of the eight shafts and six floors, every field weapon and six duels.
- A fresh solo character cleared Winterglass, tried the Keeper,
  saved, ran the unsaved selector and continued with the original
  save bytes intact. A rematch left the chest and descent usable.
  The test drives controller events and scripts positioning and damage.
- Local four-player sessions with each pack as host passed shared
  vaults, menu isolation, rejoin and changing seats. The peer driver
  recognises the combined profile only inside its temporary test tree.
- The arena checked 162 controller casts. The pier covered 54 mounted
  matchups and 131 control checks. The rumble check now reads and
  restores the separate trial preference.

Still to try on hardware are native macOS launch and controller feel.
The six optional duels and sea hunts are single-player. Hunts remain
at the pier and do not affect world loot. Promotion waits for playtesting.
