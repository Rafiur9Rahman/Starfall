# Starfall 3D playtests

The project registers three tools under `oracle_godot` in [Codex settings](../../.codex/config.toml).
Open the trusted **Starfall** project in Codex and start a fresh thread there. A thread attached to the older Oracle inc folder has a different project configuration. From the Starfall root, `codex mcp get oracle_godot` shows the enabled tools and paths. If MCP tools are missing in an existing thread, use the CLI equivalents below. Keep these tools scoped to this project. The server has an eight-minute timeout. Use the standalone CLI for a full run on slower machines. The commands below also work in PowerShell from the repository root. Use the game window for manual play and the tools for disposable runs.

## Portable checks

For Linux and Windows, run the commands below from the repository root
with Node 22 or newer. They call Godot **4.7.2** directly. Set
`GODOT_BIN` to an absolute path if needed. Linux defaults to `godot`
on PATH. Windows defaults to the console executable on the Desktop.
Each suite redirects the player profile to a temporary folder. A
new checkout needs a Godot import first.

```sh
node tools/astra/check.mjs opening
node tools/astra/check.mjs breakfast
node tools/astra/check.mjs oak
node tools/astra/check.mjs outing
node tools/astra/check.mjs kitchens
node room_3d/party_check.mjs --kitchens
node tools/astra/check.mjs welcome
node tools/astra/check.mjs interface
node tools/astra/check.mjs dialogue
node tools/astra/check.mjs hearth
node room_3d/party_check.mjs --welcome
node tools/astra/check.mjs journey
node tools/astra/check.mjs suncrest
node tools/astra/check.mjs highroads
node tools/astra/check.mjs combat
node tools/astra/check.mjs wild
node tools/astra/check.mjs habitat
node tools/astra/check.mjs post
node tools/astra/check.mjs guild
node tools/astra/check.mjs delivery
node tools/astra/check.mjs branch
node tools/astra/check.mjs escort
node tools/astra/check.mjs keeper
node tools/astra/check.mjs guard
node tools/astra/check.mjs wardjob
node tools/astra/check.mjs counter
node tools/astra/check.mjs standing
node tools/astra/check.mjs mine
node tools/astra/check.mjs cottages
node tools/astra/check.mjs homewalk
node tools/astra/check.mjs terms
node tools/astra/check.mjs wares
node tools/astra/check.mjs quayshift
node tools/astra/check.mjs tradewalk
node room_3d/party_check.mjs --trades
node room_3d/party_check.mjs --homes
node tools/astra/check.mjs all
node room_3d/party_check.mjs --depths
node room_3d/party_check.mjs --guild
node room_3d/party_check.mjs --branches
node room_3d/party_check.mjs --living
node room_3d/party_check.mjs --relay
node room_3d/party_check.mjs --keeper
node room_3d/party_check.mjs --suncrest
node room_3d/party_check.mjs --combat
node room_3d/party_check.mjs --wild
node room_3d/party_check.mjs
python3 -B tools/starfall/test_source_upgrade.py
```

Use Python 3.11+ (`python` on Windows) with Git history including `1c3568f`,
`310f91f`, `d044fb6`, `8d054a4`, `604e2af`, `e5b1da9`, `e14e5b6`, `7de8abd`, `1217861`, `23b2aad`, `aa211c2`, `5ba2186`, `5c9abd3`,
`91bf079` and `65107f1` for the last command. It
stages the current runtime and reads saves made by 0.13.0, 0.14.0,
0.15.0, 0.15.1, 0.16.0, 0.16.1, 0.17.0, 0.18.0, 0.19.0, 0.19.1, 0.20.0, 0.21.0,
0.22.0, 0.23.0 and 0.23.1.
Writers since 0.21.0 lease Primrose, lend the host a key, move a chair
and deposit a print. Since 0.22.0, they also open a store, stock nuts,
leave fruit drying, give the host permission to help and take one guest
payment. The new reader must preserve the receipt, purse, backup,
recorded stock and second checkpoint.

### Halls and Watch checks

Run `node --test tools/astra/test-profile.test.mjs` to check how the
multiplayer launcher locates the host save. Source tests use their
temporary Oracle Inc folder. Pack tests also recognise the pack's own
playtest folder. They stop if the host has no matching checkpoint or
more than one. These checks use synthetic files under a fresh test host.

See the [ride and room guide](../../docs/STARFALL_HALLS.md).
Use a fresh temporary profile. Run the suites one at a time.

```sh
node tools/astra/check.mjs halls
node tools/astra/check.mjs publicrooms
node tools/astra/check.mjs seats
node tools/astra/check.mjs book
node tools/astra/check.mjs saddles
node tools/astra/check.mjs towers
node tools/astra/check.mjs doors
node tools/astra/check.mjs dining
node tools/astra/check.mjs aisles
node tools/astra/check.mjs kitchens
node room_3d/party_check.mjs --halls
node room_3d/party_check.mjs --desks
python3 -B tools/starfall/test_metadata.py
python3 -B tools/starfall/test_source_upgrade.py
```

- `halls` sends controller events from the title. It chooses Honey,
  stops at Pier Orchard, uses both doors in Tideglass, buys dinner and
  a Guild card, rides back through Eastgate and checks Continue in a
  second process. It can take several minutes.
- `publicrooms` starts each visit in the town. The local route, latch,
  chair, desk, chart and night menu use gameplay controls. A separate
  fixture tries to restore each diner into the server’s place and checks
  for a safe landing at the door. Test the greeting and both orders
  at all four interface sizes. Cancel the second, then stand. Check
  rendered views separately.
- `saddles` approaches all fourteen doors with a mount in rain and
  low detail. `towers` checks both passing
  lanes first, then visits each guard and exercises a hostile in an
  isolated fixture. There is no live habitat overlap.
- `seats` walks from the inside mat to all 112 seats in turn using
  simulated stick and face buttons. It buys and finishes 56 meals,
  checks the page at all 56 reading places and walks back to the mat
  each time. It sets an appetite at the start of every visit. The
  fixture allows up to 250,000 ticks and 30 minutes of wall time.
- `book` seats a reader at each of the 15 regional Guild tables.
  Check the starting pages at all 56 seats, a page turn, back to
  the chair and choosing a new trail. Also inspect Bryn's delay
  from the Bell Nursery and buy a skillet from Fenn.
- `aisles` sweeps each regional server's actual tray route in a
  controlled fixture. A visitor blocks different points. The test
  cancels just before, at and after a detour. This exercises host
  movement against the room's solids. It does not run the meal clock.
- `--halls` uses ENet and disposable host and guest identities.
  Markers coordinate the test. The host sets up arrivals and the time.
  Four players contend for a chair, order, reconnect and change slots.
  One guest has a seeded promise to Tess. After a full restart only
  that guest can see it, even after changing slots. Three people eat
  in different towns while that guest reads in Crownmere.
  On the last 322 m of
  four roads everyone holds sprint and forward. The reader who skipped
  dinner can only walk. All four guard conversations stay open together.
  Watch for the `HALLS watch` lines. The fixture turns the cameras and places players at
  the start of each route. A separate visual signal fixture aims at
  empty space beside Foxglove Bend. The tower suite independently
  checks the actual hostile detection and cancellation rules.
- `--desks` repeats the `--branches` hand-in race with one player
  inside Bell Nursery and the other at the existing express window.
  The reader watches the board through Bryn's delay and delivery.
  The shopper uses the actual dialogue with Fenn and sees a pan leave
  the shelf. The sign inside must agree. The same run exercises a full
  bag at Driftlight, the featured letter and escort at Grain Lodge, a
  slot change, personal collection and a stale payment at Tideglass.
  Players start at the desks. The escort opens the lodge and walks out.
  The host fixture advances the trip and places the escort beside Rue
  in small increments. Arrival and payment use the normal game checks.
  For the full solo regression use `node tools/astra/check.mjs all`.
- `node tools/starfall/measure_living.mjs --oak` alternates the Oak
  checkout and committed HEAD, comparing the same four road observers
  and three populations. It requires the Oak commit. The default mode
  still compares Highroads with the current game. Run alone. Neither
  timing run opens sockets or writes real saves.
- `node tools/starfall/measure_pier.mjs` uses the same isolation. The
  six rides start at the title, take Honey to Pier Walk and continue
  to Tideglass. Each 64, 104 and 220 m setting gets a pair. Use
  `--full` for six pairs per setting, `--draw` for a separate
  OpenGL pair at 104 m and `--trace` for the raw frames and logs.
  The optional draws require a display. An output line for each ride
  follows the revision and CPU header. The headless wall intervals are
  in microseconds and eastings in metres. Compare the same settings.
  Long frames include operating system scheduling. The eleven forced
  draws per build count objects, primitives and draw calls. No FPS
  estimate comes from these individual views.
- `test_source_upgrade.py` uses old Git objects. It stages an older
  writer at a time, including Oak. Run it from a checkout that has
  these revisions. A source ZIP by itself lacks that history.
- To run the regional mixer check, point Godot at a disposable
  StarfallChecks profile. Run the scene `room_3d/audio_check.tscn`
  with `--headless --max-fps 60` and user arguments `-- --branches`.
  Let the real-time mixer run.
- For a new window capture use a working renderer, that same profile
  isolation and `tools/starfall/window_views.tscn` with user arguments
  `-- --bake-views --public-rooms light_kitchen chart_hall`. This writes
  the selected `view_*.res` files. Inspect day and night panes before
  committing them. Use `--all` in place of the two names only when
  the whole regional survey needs a new bake.
- The private build target is `tools/starfall/build_playtest.py --halls`.
  Supply a new empty output folder and the Godot 4.7.2 templates with
  `--output` and `--templates`. `--party` adds extracted PCK testing.
  `--film` also requires a display. Keep the Windows ZIP separate from
  the previous private versions.

### Oak and Road checks

`breakfast`, `oak` and `mine` all launch the main scene twice, driving it
with Godot joypad events. They check the roll after checkout, the ride
from Orchard Stables to Lighthouse Square, and the return from floor 2.
`outing` also walks 1.4 km in one launch with a Pier Walk detour. It lets fullness fall to 25%, then checks the prompt, active pin, biscuit and kitchen. No character positioning or quest state is injected into these walks.
For the alternative trips use the source route driver in a fresh
StarfallChecks profile as described in [Oak and Road](../../docs/STARFALL_OAK.md).

`kitchens` uses staged starting points and actual walking on the local
route to each counter and wayside fruit stand. It also exercises active
pins, time, food prompts and affordability. `--kitchens` runs four ENet
peers, interrupts a meal, changes slots, then retries consumed offers.
Use separate profiles from ordinary play. Stop a network suite before
beginning another.

### Welcome checks

Use the [opening guide](../../docs/STARFALL_OPENING.md) for the film,
controller routes, visual comparisons and the private export command.
Use the production main scene for these checks.

- `opening` covers early confirmation, held buttons and keys, click,
  device changes, loss of focus, sound, solo review, Continue and a
  second process. The headless suite checks logic. The separate
  `--film` run needs a display and actual Theora decoding.
- `welcome` exercises About, Playing together, the creator's note,
  hiding and restoring the panel, invalid guest addresses and the
  same settings with a real save. `--welcome` on the party driver
  starts a host and three loopback peers through the actual menus.
  They check F2 and Start, hold four simultaneous conversations at
  reception and rejoin in a different order.
- `interface` exercises the two lower panels, minimap, save warning,
  innkeeper, Mara, real quotes and shop controls. `dialogue` exercises
  long letters, scrolling, unavailable replies and device changes.
  `hearth` covers the conversation camera and face clearance.

### Quay Stores checks

- `terms` measures labels, wrapped text, choices and default controller
  focus at 1280 × 720 on both the cottage and store pages. It uses the
  actual UI with simulated customers and long names. It also checks
  the four party badges next to the hunger warnings, and individual
  receipts for the keeper, helper, honesty bell and player sales.
- `atlas` checks the quay pins and through routes in both directions
  between Ink & Quill and each of the harbour, shell bank, store and
  cottages. Keep the path clear of Toma even if he is elsewhere at
  the time of the test.
- `wares` covers the fruit crate, full bags, prices, private stock,
  cancellation, a wet walk, time away, a handoff between shifts,
  partial collection, old tickets, JSON, a corrupted file, camera and
  both sides of the sill. Check the unbatched facade meshes on both
  plots too. Two leaves share a gate. The real latch and a walk in
  both directions have to pass Willa without authorising a purchase.
  A window bar in the entry recess can look like a closed
  door without blocking a physics probe. `--capture` as a scene user argument in
  rendered Godot selects the posed South Quay walkthrough.
- `quayshift` leaves one bag on the honesty bell and a print on a cottage
  mantel. Four host-side visitors are in different districts with 512
  additional journeys offscreen. The check counts every phase of Willa’s
  visit, public state size and frames with local shop detail. It restores
  the shop through JSON and tries to draw the proceeds twice. Run the
  scene with `-- --population 1024` in a disposable profile for the
  larger case. These are simulated visitors. The separate `--trades`
  check uses four actual ENet processes.
- `tradewalk` drives two launches by controller input alone. The first
  gathers, follows a map pin, dries fruit, changes a tag and waits at
  the real till for Willa. The second reads the saved receipt, cancels
  a withdrawal, takes earnings, walks to Clover Row, rents a home
  and reads a note twice without another payout.
- `node room_3d/party_check.mjs --trades` places three guests at the
  register and the host in Orchard Mine. The host supplies one shell
  and pays Toma for nuts in the fixture. Guests use controller events
  for shop actions. The fourth player disconnects on a live price,
  returns to the unchanged shelf and replays the old reply. Another
  offer expires when the price changes. Two live buyers then compete
  for the same last unit. A helper serves Willa while the keeper is
  offline. The keeper reconnects and
  checks the till. After restart with different seats the keeper recalls
  an outstanding helper key, draws once and reclaims a spare shell.
  The harness also checks the host files directly.

To export the combined home and trade preview to a private directory
outside Git, use the matching 4.7.2 templates. This exercises both
sets of controller trips. Four mixed-pack sessions cover `--trades`,
`--homes`, `--depths` and `--branches`. The test launcher finds the
single generated host checkpoint in its own temporary profile. The
builder checks the Windows file, product and description, the macOS
bundle version and identifier, and each extracted game's profile.
`python3 -B tools/starfall/test_metadata.py` checks the stamping logic
and playtest version guard without templates.

```sh
python3 -B tools/starfall/build_playtest.py --trades --party --templates /path/to/templates.tpz --output /path/to/private/output
```

### Clover Row checks

`node tools/astra/check.mjs cottages` covers four deeds, empty wallets,
a full Item Box, keys, fraudulent or replayed submissions, mouse and
keyboard placement, the held overhead view, camera restoration,
access paths, checkout, old bed and breakfast rights, a change of address
and backup recovery. It also walks all four thresholds at the shortest
and longest zoom, with manual and assisted camera settings. `homes` still runs the existing
resident routines. `homewalk` uses two real Godot processes in sequence.
It sends controller input from New Game to the map, a lease, furniture,
sleep, exit, entry, saving, Continue, purchase and a chair.

`node room_3d/party_check.mjs --homes` races two live lease quotes,
brings a helper through the door, moves a chair, restarts the host,
changes seats, takes back the key during an overhead preview, retries the old
edit and buys with credit. The combined game also checks delayed
offers arriving behind a bag or atlas, visible failures on a refused
save, retry and both sides of a cancelled trade. A fourth player
visits Orchard Mine.
The host fixture places the starting group, fixes the weather seed and
opens the shaft. Each client then uses the real controls and ENet.

For CPU comparisons, use a freshly imported project with a new isolated
`StarfallChecks-` profile. From each checkout use the same absolute path
to this revision's `tools/starfall/quay_bench.gd` after
`godot --headless --path . --fixed-fps 60 --script`. Repeat with
`-- --medium` and `-- --high`. On the combined game, add `--shop-first`
after `--` to measure Quay Stores first. Each door gets 120 outdoor
steps at its own address before entry. The driver reports uncapped wall
intervals, peak loaded cells and detail jobs at both ends of the quay.
It can be run on the original 0.20.0 tree. Threshold stages run for Clover and Quay Stores
when the build includes them. These are headless CPU comparisons with scripted positions.
The fixed path keeps periodic outdoor autosaves. The indoor probe
uses direct placement and skips the save at a normal crossing.
Use `homewalk` or `tradewalk` for input. Check frame pacing on a
real display. See the [same-machine comparisons](../../docs/performance/2026-12-27-south-quay.md).

For the 0.21.0 ZIPs, use a separate checkout of `5ba2186` with Python
3.11+ and official 4.7.2 export templates. The switch chooses the
profile and checks. It always builds the checkout you run it from.
The original 0.21.0 export presets describe 0.19.0 in file properties.
The refreshed comparison packages use the version stamping and binary
verification from `6e75827` with the original runtime, inventory and
tests. Use `--trades` on the 0.22.0 tree. It rejects earlier flags
to keep the playtests separate.

```sh
python3 -B tools/starfall/build_playtest.py --homes --party --templates /path/to/templates.tpz --output /path/to/private/output
```

Keep the destination outside Git. The script isolates its own profiles.
On Linux it runs the extracted data with the editor, boots a Linux
release template against the Windows pack, and uses both packs in the
network check. Native Windows and macOS require their own machines.

### Underways checks

Run `node tools/astra/check.mjs` followed by one of these scopes.

- `mine` walks from New Game at the Stag to Bellhorn Glade with
  controller events. It wins both galleries and the vault, claims,
  descends, quits, continues and rides the lift back to the surface.
- `survey` checks deterministic generation and reachability. For a
  full walkability sweep of every level in one test world use
  `godot --headless --path . --scene res://room_3d/survey_check.tscn -- --atlas`
  inside a disposable profile. The full sweep is separate from `all`.
- `descent` checks the ledger, migrations, expeditions and receipts.
  `hollows` drives a staged floor in two launches including map,
  combat, guard, rewards, reload and return.
- `company` tests formation and route clearance, a visit and travellers.
  `underways` exercises real desks in all eight towns, route pins,
  clues, sales, interrupted lifts, reduced motion and the branch meal.
- `node room_3d/party_check.mjs --depths` runs four loopback ENet peers,
  split floors, a vault, a restart and collection after a seat change.
  Run party suites sequentially to keep the local port free.

For a fresh export set `GODOT_BIN` to the 4.7.2 console executable.
Use the matching 0.20.0 checkout at `c375a7f`, official templates
and a new output folder.

```sh
python3 -B tools/starfall/build_playtest.py --underways --party --templates /path/to/templates.tpz --output /path/to/new-folder
```

The [0.20.0 playtest](../../docs/STARFALL_UNDERWAYS.md) uses a separate
profile. The pack checks on Windows exercise the Mac data with the local
engine. Still test the application on macOS and a real mixed session.

### Guild checks

- `guild` checks both boards, payment, inventory limits, the real
  morning departure, the tin on the postbag and the next bake.
- `delivery` uses injected controller input through New Game, the inn,
  Nell, the board, the bookshop, the road and the oven. The second
  launch resumes the same slot on the hill. No time or position skips.
- `node room_3d/party_check.mjs --guild` runs four real local ENet peers.
  It stages them by the counters and checks handoffs, stale input,
  a disconnected courier, two restarts and the exact saved balances.
- `branch` checks the eight stands, real board controls, the shared
  delivery race, restocks and first-hand reports. `escort` follows ten
  actual trips with staged participants. `keeper` exercises hazards,
  injury, aid, safe retreat and loss.
- `guard` drives New Game and walks alongside Rue using controller
  inputs over two launches. It uses the real clock and collision.
  Use this and `delivery` for a check without any player placement.
- `wardjob` uses the Guild board, follows the marked lavender trail,
  waits for the second pickup, pins the return from the Item Box,
  hands in the goods and eats supper. A second launch verifies seals,
  the public meal and personal claim. This includes a real 20-second
  harvest timer. The shorter `ward` scope checks the hospital itself.
- `counter` checks finds, quotes, sales, full bags, receipts and
  collection. `standing` checks old records, promotions and discounts.
- `node room_3d/party_check.mjs --branches` tests four ENet peers with
  supplied goods and staged positions. Check two people claiming the
  same order, unrelated members, the returning escort, one receipt
  and one promotion. Repeat across the two packs with the export below.

For the separate [Guild preview](../../docs/STARFALL_GUILD.md),
use the 0.19.1 checkout at `23b2aad`. Set
`GODOT_BIN` to Godot 4.7.2 and use its official standard template archive.
The builder checks the extracted source and both packs, runs the native
Windows executable on Windows and exercises the mixed packs with local
peers. Launch the Mac app on a Mac to check the platform itself.

```sh
python3 -B tools/starfall/build_playtest.py --guild --party --templates /path/to/Godot_v4.7.2-stable_export_templates.tpz --output build/Guild-0.19.1
```

### Living World checks

Allow at least half an hour for `all` on a Cloud CPU. Each individual
scope below also runs via `node tools/astra/check.mjs <scope>`.
Set `STARFALL_CHECK_TRACE=1` to keep individual assertions and measurements on stdout.

| Scope | Exercise |
| --- | --- |
| `post` | Actual title, key, checkout, route pins, promise, walk, right-stick turn, shoulder zoom, boarding and two launches using injected pad events only |
| `book` | Eight Road book pages, both pins each, oven conversations and visible changes at the shelf, pass and pier |
| `living`, `residents` | Measured roads, all single closures, offscreen decisions, local services, island meeting and overnight work |
| `traffic`, `coach` | Body sweeps, yielding, dock and boarding, return service and budgets across days |
| `companions`, `watch`, `keeper` | Personal time, promises, evidence, repayment, habitat contact and relief |
| `ledger`, `relay` | Checkpoint boundaries, damage rejection, six 32-day reload comparisons and multiple viewers across a journey |
| `scale` | Four host observers plus 512 synthetic travellers |

Use the three new party switches separately. Each starts a host and
three guests with disposable identities. `--living` covers the letter
run, a later lunch after disconnect, the honesty tray and two restarts. `--relay` follows
Tess, replaces the last observer, restarts across the night road and
races two buyers. `--keeper` takes two guests to the same fallen keeper
and checks the helper's identity after seats change.

For a repeatable CPU comparison on Linux run
`node tools/starfall/measure_living.mjs` on an otherwise idle machine.
It exports the committed HEAD and Highroads from Git into disposable
trees and writes twelve samples as JSON lines. See the [methods and
measurements](../../docs/performance/2026-12-21-living-world.md).

To make an offline copy of the road atlas, choose a new HTML file
outside the working tree and run from the project root.

```sh
node tools/starfall/living_atlas/build.mjs ../Starfall-Road-Atlas.html
```

Open the resulting file in a browser. It contains the in-game chart
and five days of five-minute samples from a fresh host timetable.
Use **Resident days** to check the ten highlights, then **Road
closures** to compare any two towns. The builder recalculates shortest
distances, walks the reported links and checks the highlighted events.
If a map or timetable change affects a highlight, update the recording
checks and template together. It requires no server or saved game.

To capture cuts in a temporary graphics session, use an isolated
`StarfallChecks-` profile and run Godot with `--fixed-fps 60
--disable-render-loop --scene res://room_3d/life_reel_check.tscn --
--capture`. Add `--film` for 30 frames per second of game time to
`user://life_*.png` or `--only=letter,north,mill,coach` to select scenes.
For two joined roads and a gate, try
`--only=high,court,night,charts,harbour`. For two low camera angles near
the parked coach, use `--capture --only=layby`. Check `through.png` and
`reverse.png` for the wagon, Paz and Rue. These are staged camera and
clock cuts. The separate `post` check never places a player or changes
the clock.

For screenshots of that controller run, start a fresh disposable
`StarfallChecks-` profile on a display. Run the following from the full
checkout, keeping the same temporary profile for both launches. The
first run saves on the hill. The second chooses Continue and plays
through the return coach. Each writes `user://post_*.png`.

```sh
godot --path . --fixed-fps 60 --disable-render-loop --script res://tools/starfall/capture_post.gd --quit-after 48000
godot --path . --fixed-fps 60 --disable-render-loop --script res://tools/starfall/capture_post.gd --quit-after 48000 -- --resume
```

For short motion samples, finish the first command with `-- --clips`
and the second with `-- --resume --clips`. This records bridge, oven and
coach sequences as `user://clip_<name>_0000.png` onwards. Play each at
30 fps. The input script gives the oven conversation a little more time
to read. It uses the same camera, controls and running simulation.

### Highroads checks

The `highroads` check verifies the baked survey, sweeps both shoulders
and the centre of each main road, and checks the signs, trailheads, stops,
map pins and the edge of the sea. For the extended controller tour,
free-pin stress run and video capture see the [Highroads guide](../../docs/STARFALL_HIGHROADS.md#repeat-the-checks).

`party_check.mjs --suncrest` also separates the party across Mossbell,
Suncrest, Cairnwatch and Driftlight. It checks remote movement and route
selection, preserves positions at host restart and pays the courier once.

The `wild` check exercises the real room, marker stones, map, controller,
hostile and peaceful encounters, sale, retreat and restart. The `habitat`
check exercises patrols, sight and hearing, committed attack directions,
time away and interrupted saves. `party_check.mjs --wild` starts a host
and three guests, separates them, races for one drop, then restarts with
changed slots. The regular desktop checker also plays both release data
packs with pad events from New Game to both lookouts and back. Its
`--party` mode adds mixed-pack tests for town and wildlife.

In a fresh disposable profile you can reproduce the field clip using
`--scene res://room_3d/wild_reel_check.tscn --fixed-fps 60 --resolution 1280x720 --write-movie trails.avi -- --capture`.
Add `--proof` after `--capture` for stills in `user://` in a separate run
without the movie option. Location cuts, clock and weather are staged.
The game resolves locomotion, aiming, contact and pickups.

The `combat` check starts at the inn, plays the real controller route,
exercises melee, blocking, projectiles and menus and resumes a second
slot in another process. `party_check.mjs --combat` checks remote training
with the host indoors, a late join and a reconnect, then all four players
using different gear in the same yard. For the private Windows playtest,
`node room_3d/party_check.mjs --combat-pack path/to/Starfall.pck` runs
that route against the extracted data, using external test scripts.
The private ZIP builder also runs `tools/starfall/controller_start.gd`
twice per extraction. Controller events alone take the user from New
Game through the register to the yard, fire an arrow and a spell, walk
to the painted mark and perform the combo. A second process chooses
Continue and checks the automatic restore of position and bow carry.

The separate [pointer route](../starfall/pointer_start.gd) needs a window
to check capture. It starts a new game and reaches the yard with the
keyboard. It unlocks and captures the cursor, fires once, blocks and
checks map and inventory clicks. It uses the private playtest folder
only. For Linux, run from the Git root with a fresh profile and the
extracted Windows pack. Replace the example pack path. Let the test
window keep focus. It runs without continuous drawing and exits on
completion. A passing run prints `CONTROLLER START failures: 0`.

```sh
profile=$(mktemp -d -t StarfallChecks-XXXXXXXX)
HOME="$profile" XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache" \
  godot --main-pack /path/to/Starfall.pck --fixed-fps 60 --disable-render-loop \
  --script "$PWD/tools/starfall/pointer_start.gd" --quit-after 2500
```

To test the private source ZIP, import its game with Godot 4.7.2,
then repeat the commands with a fresh profile and replace
`--main-pack /path/to/Starfall.pck` with `--path /path/to/game`.
Use a separate, fresh folder for each run.

The timing baseline is `journey`. The `suncrest` suite drives a character
on foot, saves on the return route and starts a second Godot process.
The four-player checks use ENet on loopback and run separately. The
`--suncrest` run splits the party between the capital, bridge, pond and
oven, reconnects a guest, restarts the host and tests a changed player
number and repeated delivery. Allow up to five minutes per ordinary
process, ten per Suncrest walk process and eight per network run.

For Linux import or direct scene tests, make a throwaway profile in a
subshell. On Windows see [the PowerShell example](../../HANDOFF.md#open-the-phase-2-checkpoint).
This Linux example also runs a real-time mixer check. Repeat with
`-- --music`, `-- --town-life` or `-- --interactions` to select another
recording. Fixed frame simulation skips real audio time.

```bash
(
  set -eu
  export GODOT_BIN="${GODOT_BIN:-godot}"
  profile=$(mktemp -d /tmp/StarfallChecks-XXXXXX)
  export HOME="$profile" APPDATA="$profile" XDG_DATA_HOME="$profile/data"
  export XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache"
  export XDG_STATE_HOME="$profile/state"
  echo "$profile"
  "$GODOT_BIN" --headless --path . --import
  "$GODOT_BIN" --headless --path . --max-fps 60 --quit-after 16000 \
    --scene res://room_3d/audio_check.tscn
)
```

For a visual tour, use the same temporary environment on a computer with a
display. Replace the mixer command with
`"$GODOT_BIN" --path . --fixed-fps 60 --scene res://room_3d/suncrest_check.tscn -- --capture`.
Append `--hud` for the map and dialogue, `--hill` for the three view
distances or `--evening` for ten Low views of the opening forecast at
walking zoom. Run each option separately. The PNGs go to
`$profile/data/Godot/app_userdata/Oracle Inc/`. These are staged camera
positions in the game. The separate walking suite checks actual movement.

For North Bridge use a fresh profile as above for **each** of these commands.
The mix runs in real time. The photos and short movie use staged positions
and real weapon and shield inputs. The movie saves to the test folder.
Software rendering can be much slower than the 60 Hz simulation.

```bash
"$GODOT_BIN" --headless --path . --max-fps 60 --quit-after 2200 \
  --scene res://room_3d/combat_check.tscn -- --mix
"$GODOT_BIN" --path . --fixed-fps 60 --disable-render-loop \
  --scene res://room_3d/combat_check.tscn -- --capture
"$GODOT_BIN" --path . --fixed-fps 60 --resolution 1280x720 \
  --write-movie "$profile/yard.avi" \
  --scene res://room_3d/combat_reel_check.tscn -- --capture
```

## First-visit frame timings

Use a fresh profile for every launch. This route requires a real graphical
renderer. Close other games and profiling runs first. From the project root
in a separate PowerShell terminal, use the following commands.

```powershell
$profileRoot = Join-Path ([IO.Path]::GetTempPath()) ("StarfallChecks-" + [guid]::NewGuid().ToString("N"))
$env:APPDATA = $env:LOCALAPPDATA = (New-Item -ItemType Directory -Path $profileRoot).FullName
$engine = Join-Path $HOME "Desktop/Godot_v4.7.2-stable_win64_console.exe"
& $engine --path . --windowed --resolution 1920x1080 --disable-vsync --fixed-fps 60 --script res://tools/starfall/frame_route.gd
Get-ChildItem -LiteralPath $profileRoot -Recurse -Filter frames.csv
```

Close that terminal after testing. For a paced pass replace `--fixed-fps 60`
with `--max-fps 60` and append `-- --realtime --morning`. That run uses
one lap. For the direct lodge shortcut add `--shortcut` after the separator.
Use `--low` there to check the shorter view. The default route uses High,
manual outdoor camera, the 17:00 test clock and three laps. `--morning`
uses 07:00 and doorway guidance. To compare earlier revisions use the same
script by absolute path on both copies, the same route and a fresh process.

Use `-- --arrivals --realtime` with the same private profile setup and
no FPS overrides for a normal display run. It sets the camera west of
Cairnwatch at 08:54 and holds the virtual left stick and B. Keep the real
controller idle. It fails if the player stops short or doesn't see both
travellers. Each `ARRIVAL` line identifies the first visible frame by its
zero-based data row in `frames.csv` and reports its interval in microseconds.
Compare the slowest `run` frames too, including the three metres before each
appearance. Add `--low` to move the draw edge from 49 to 37 metres.
Add `--bridge` on a separate sprint to approach the mail coach, Rue
and Paz at North Bridge.

For a fixed path over all six approaches, use `-- --highroads` with the
original fixed-step command above. Use `--max-fps 60` instead of
`--fixed-fps 60` and append `--realtime` for a paced comparison. Keep
title, start and `load_*` frames separate. The load sections move the
player between test locations instantly.

Use `-- --morning --wilds` to cover the approach to North Bridge, the
two clearings, all three weapons and the quiet return. Add `--realtime`
after the separator for a paced run. The route stages exact points to
compare releases. See [the field report](../../docs/performance/2026-12-21-habitats.md).
Running `--script res://tools/starfall/controller_start.gd -- --trails`
with `--headless --fixed-fps 60` in a fresh StarfallChecks- profile is
the separate controller-only route from the title to both lookouts.

The default script runs the main scene, opens the door and holds forward to cross.
It samples fixed positions along the market and harbour route for repeatable
sight lines, changes the weather, then visits the yard and tries each kit.
Compare the first and repeat visits separately. Title and new-game frames
include setup. Wall time measures consecutive rendered frames, including
any pacing wait. Pre-draw time includes scene updates. Submit time measures
the render submission interval. GPU time can lag by a frame. At a fixed
simulation step the elapsed times measure work, with no 60 Hz pacing.
The route measures local frame costs. It does not measure network latency,
physical controller travel or display presentation.

## Recording an actual playthrough

The optional frame logger runs the regular project with its ordinary save
and settings rules. For development tests set APPDATA and LOCALAPPDATA to
a new temporary directory as above. A player who wants to investigate
their own session can opt in by running this from the full project in
place of the normal launcher. Close other game instances first.

```powershell
$engine = Join-Path $HOME "Desktop/Godot_v4.7.2-stable_win64_console.exe"
& $engine --path . --script res://tools/starfall/frame_watch.gd
Get-ChildItem -LiteralPath "$env:APPDATA/Godot/app_userdata/Oracle Inc/logs" -Filter 'Starfall-frame-times-*.csv'
```

Quit normally. The first line counts intervals over 25 ms after the first
draw. The last 1,024 slow frames are stored in chronological order on exit.
Use the elapsed seconds, broad location, kit and rain state to find the
relevant rows. The pre-draw interval includes any pacing wait. Focus loss,
a frame cap below 40 fps or a menu change can explain a long interval.
The file contains no names, IPs, save contents, audio or screenshots.
The normal launcher and exports never load the logger.

## Rebuilding the starting portraits

After changing a starting look, pose or studio lighting, run this from the
full checkout with the real renderer and an empty StarfallChecks- profile
as above. Inspect all six cards and the rotating traveller. Only commit
`room_3d/view_portraits.res` when the change is intentional.

```powershell
& $engine --path . --script res://tools/starfall/bake_portraits.gd -- --bake-portraits
```

## Windows development tools

### Check the connection

In a terminal in the Starfall folder, run `node tools/astra/verify.mjs`.
This verifies Codex points to this copy and that all three tools respond
over MCP. It looks up `Input.get_vector`, tests a week of play across a
restart and runs the walking, sprint and camera route. The save test uses
a temporary profile. Keep the pad and mouse still while the game runs.

`node tools/astra/verify.mjs --all` requests every suite in one tool
call. For a complete run that can exceed the server timeout, use
`node tools/astra/check.mjs all`. Run each four-player test separately. If the check
passes but a chat has no Godot tools, open a new chat inside Starfall in
the project list. The check talks to the local server and cannot change
the tool list of a running chat.

### Commands

| Task | Tool and example arguments | Command |
| --- | --- | --- |
| Check the engine API | `godot_reference {"query":"Input.get_vector"}` | `node tools/astra/docs.mjs Input get_vector` |
| Room and town | `godot_checks {}` | `node tools/astra/check.mjs` |
| Clock and weather | `godot_checks {"scope":"clock"}` | `node tools/astra/check.mjs clock` |
| Co-op save recovery | `godot_checks {"scope":"saves"}` | `node tools/astra/check.mjs saves` |
| Rest, hunger and breakfast | `godot_checks {"scope":"needs"}` | `node tools/astra/check.mjs needs` |
| Seven days of living costs, a restart and a mount | `godot_checks {"scope":"week"}` | `node tools/astra/check.mjs week` |
| Wallet and room quotes | `godot_checks {"scope":"economy"}` | `node tools/astra/check.mjs economy` |
| Timed journeys and handoffs | `godot_checks {"scope":"journey"}` | `node tools/astra/check.mjs journey` |
| North Bridge to Bess, save and walk home | `godot_checks {"scope":"suncrest"}` | `node tools/astra/check.mjs suncrest` |
| Kingdom roads, terrain, pull-offs and signs | `godot_checks {"scope":"highroads"}` | `node tools/astra/check.mjs highroads` |
| Habitats, clocks and population | `godot_checks {"scope":"habitat"}` | `node tools/astra/check.mjs habitat` |
| Live approaches, contact, loot and resume | `godot_checks {"scope":"wild"}` | `node tools/astra/check.mjs wild` |
| Four loaners, sparring and controller input | `godot_checks {"scope":"combat"}` | `node tools/astra/check.mjs combat` |
| Solo slots and character recovery | `godot_checks {"scope":"slots"}` | `node tools/astra/check.mjs slots` |
| Character creation | `godot_checks {"scope":"character"}` | `node tools/astra/check.mjs character` |
| Bag, trading and restart | `godot_checks {"scope":"bag"}` | `node tools/astra/check.mjs bag` |
| Lodge, bedrooms and stairs | `godot_checks {"scope":"lodge"}` | `node tools/astra/check.mjs lodge` |
| Door, stair, Coin and 120 Hz camera checks | `godot_checks {"scope":"camera"}` | `node tools/astra/check.mjs camera` |
| First evening, both jobs and restart | `godot_checks {"scope":"evening"}` | `node tools/astra/check.mjs evening` |
| Follow the minimap on foot | `godot_checks {"scope":"routes"}` | `node tools/astra/check.mjs routes` |
| View distance, lamps and scenery | `godot_checks {"scope":"scenery"}` | `node tools/astra/check.mjs scenery` |
| Cottage lease, keys and placement | `godot_checks {"scope":"cottages"}` | `node tools/astra/check.mjs cottages` |
| Player shop and customer | `godot_checks {"scope":"wares"}` | `node tools/astra/check.mjs wares` |
| Distant customer and four observers | `godot_checks {"scope":"quayshift"}` | `node tools/astra/check.mjs quayshift` |
| Full regression | `godot_checks {"scope":"all"}` | `node tools/astra/check.mjs all` |
| Walk, run, turn | `godot_playtest {"route":"controller"}` | `node tools/astra/play.mjs controller` |
| Open the lodge door and exit | `godot_playtest {"route":"door","screenshot":true}` | `node tools/astra/play.mjs door --shot` |
| Pass pedestrians on the way to the square | `godot_playtest {"route":"market"}` | `node tools/astra/play.mjs market` |

The default `both` scope runs `room` and `town`. In 0.23.1, `all`
runs 79 suites across 98 launches. The CLI also accepts `--all`.
Each suite gets its own temporary `StarfallChecks-` profile. Nineteen
use the same profile a second time to exercise Continue or a saved
world. These include `homewalk`, `tradewalk` and `mine`. See
[portable checks](#portable-checks) for the separate four-player
sessions and historical upgrade checks.

Additional Part 1 scopes work in both `godot_checks` and the CLI.

| Check | Scopes |
| --- | --- |
| Occlusion, crossings and street survey | `sight`, `doors`, `walks` |
| Speech, map and paper boards | `hearth`, `atlas`, `postings` |
| Orders, weather routines and harvests | `dining`, `shifts`, `farm` |
| Pella and Kit, third chair and horses | `garden`, `supper`, `stable` |
| Walking home, night work and rain shelter | `homes` |
| Artisan Row doors, stock and clear aisles | `artisan` |
| Hospital, charts, river and shared tablecloth | `ward`, `museum`, `water`, `apron` |

For example, run `node tools/astra/check.mjs sight` after a camera change.
This measures default and overview sweeps in addition to checking manual control.
For package checks, use the [desktop commands](../../HANDOFF.md#commands).

A passing run returns counts. Failures include the first relevant errors. For a particular subsystem, see the [3D file map](../../room_3d/README.md#development-notes). Use `godot_reference` for the installed engine version. It caches the API outside the project and returns up to 1,000 characters.

## Steering a live test

Use `shop` or `street` for a fresh starting point without scripted movement. For example, make these three calls to `godot_playtest` in the same session.

```json
{"route":"street","steps":[{"ly":-1,"buttons":["b"],"ms":850},{"ms":220}],"keep_open":true}
{"route":"continue","steps":[{"rx":0.45,"ms":300},{"ms":250}],"screenshot":true,"keep_open":true}
{"route":"stop"}
```

Each step specifies the whole pad state. Omitted controls return to neutral. The axes `lx`, `ly`, `rx`, `ry` range from −1 to 1. Up is negative Y. Buttons include `a`, `b`, `lb`, `rb` and `right_stick`. Available actions depend on the game bindings. Use up to 16 steps, 5 seconds per step and 30 seconds total per call. Input releases at the end of the batch. The test closes after the response unless kept open for up to 75 seconds. Leave the physical pad and mouse alone during tests.

## Reading the report

A passing input route means its control assertions worked. Comfort and clipping need separate review. Distances are metres, speed is peak metres per second over a step, angles are degrees. The lens measurement is from the camera to its focus. A dip below 65% of selected zoom triggers a review. A pedestrian centre coming within 0.70 m also triggers review. These are diagnostics. Inspect a screenshot or a short recording for visual confirmation. NPC timing and real-time input vary between runs.

The optional screenshot is a final frame. MCP returns it inline. The CLI prints its temporary file path. The default text report keeps image data and normal logs out of context.

## Isolation and installation

- `session.mjs` copies `room_3d`, `autoload` and `data/theme` into a unique temporary directory. It removes the custom save-directory settings from the copy, gives it a distinct project name and sets its own APPDATA. It checks the receiver log in that private profile. The test-only `probe.gd` tracks lens distance, input effects and nearby walkers. The original project receives no autoload.
- The underlying [Vollkorn Godot MCP](https://github.com/Vollkorn-Games/godot-mcp/tree/632530638448ea3e79394fbf74e9a5c92c4b67e5) launches real Godot on loopback port 9876. Keep one live session at a time. If the port is busy, stop the existing playtest or wait for it to close. Do not point upstream `run_interactive` directly at the working checkout. It modifies the target project's autoload list.
- This machine uses Node 22, pnpm and Godot 4.7.2 on the Desktop. The server's source lives in `%LOCALAPPDATA%\OracleIncTools\godot-mcp`. Its generated receiver requires a per-run session key and permits only the limited test commands. The Codex interface accepts no code, scene paths or arbitrary output paths.
- If rebuilding that exact revision, run `pnpm.cmd install --ignore-scripts --frozen-lockfile` and `npm.cmd run build` in the MCP directory. Then run `node tools/astra/secure-mcp.mjs` from the game root to reapply the local guard to generated files. Review the receiver and guard before upgrading.
- Project registration uses absolute Windows paths. On another computer, install that revision, update the paths in the project config, open the project once to populate Godot's cache and test `codex mcp get oracle_godot`. No separate API key is required for the local server.

### Rebuilding shop views

`room_3d/view_*.res` contains the street outside each shop at noon and
night. Add facades or move buildings before rebaking. Run the command in a
disposable Godot profile with a renderer. Use the town's default 16:9
aspect. This writes the generated assets in the checkout. Keep the
`--preview` flag to also save PNG sheets in the disposable profile.

```powershell
& $godot --fixed-fps 60 --disable-vsync --scene res://tools/starfall/window_views.tscn -- --bake-views --preview
node tools/astra/check.mjs artisan
```

The columns are noon and night. Rows correspond to the four wall
directions. Check the door frame, gutters and neighbouring buildings for
clipping. Moving people and signs over their heads are excluded. The retail
room binds its own sheet on entry and releases it on exit. The glass shader
shares the town lighting, weather and reduced-motion settings.
