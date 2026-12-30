# Starfall 3D handoff

_30 December 2026 · Godot 4.7.2 · 0.24.1 · Combined playtest · Story 32 · hosted 31 · protocol 44_

## Current playtest

Oak and Road, Halls and Watch and [Armoury controls and techniques](docs/STARFALL_ARMOURY.md) share the same build. Use matching 0.24.1 clients. The Windows playtest has an isolated profile. Keep builds, QA output and player data outside source control. Older versions below document the individual milestones.

### Dungeon travel and trials

Use [Dungeon travel](docs/STARFALL_DUNGEON_TRAVEL.md) for the eight locations, the six optional Keeper links, Whistle Pier, verification steps and limitations. The private export uses the **Starfall 0.24.1 playtest** profile. Story saves and co-op retain the existing formats. The dungeon tour never selects a save file. Keep the candidate on its local integration branch until playtest sign-off.

## Halls and Watch · private road test

[First ride and all 27 watch positions](docs/STARFALL_HALLS.md) ·
[Controls](tools/starfall/quick_halls.txt) ·
[Checks](tools/astra/README.md#halls-and-watch-checks) ·
[File map](room_3d/README.md#halls-and-watch-file-map)

`chapter1/halls-and-watch` starts at
`65107f113aa3d5a285961c6191c288f1304321ca`. Keep the private Windows
profile **Starfall Halls and Watch playtest** separate from Oak and
Road, Welcome and source F5. Run migrations on copies only.

* Mark Tideglass, meet Fia halfway along Pier Walk and head for the
  yellow awning. Test with Honey following, then turn her loose with
  the whistle. Open and walk through, choose a chair, order with X / F
  and let Della bring the chowder. Watch the three bites. Try backing
  out early and check the purse. Cross to the Guild. Try Elian, the
  board and the route model. Use the same card in a second town.
* Sit at a Guild table and read a local page with X / F. Each player
  keeps a private margin. B / Esc goes back to the chair. A / Enter
  marks the selected stop. Look for Tess at the Crownmere chart.
* All seven pairs of public doors use their own room coordinates. The
  host validates locations, seats, tickets and saves. Regional service
  sends a guest only the kitchen they can see. The player can resume
  safely without carrying an unfinished table service charge.
* Keep the original counter pins for collection, fruit and delivery
  routes. At night or with a full dining room use the counter. See the
  address table for menus and the two-way paths. The Guild operates
  alongside the express desks. No registration or fee to enter.
* Three of the 27 posts serve Pier Walk. Ask a sentry about freight
  works. The player can always pass. Paved roads remain safe and dirt
  paths can reach hostile wildlife. Guard response to a pursuer is
  fixture-tested. No current habitat overlaps a post.
* Check Windows display, audio, manual and assisted camera comfort,
  a physical pad and a real LAN separately. The checks use disposable
  profiles, virtual input and ENet on one Linux machine.

### Passing a travelling resident

The overnight timetable is shared. Stable visitor keys carry each
person's promises, biscuit receipt and confidences across joins. Try
[the four-player version](docs/STARFALL_HALLS.md#a-trip-without-a-request).
At the grain lodge compare the notes after Rue has kept his word.
Outside, keep Honey near the turning coach. The team waits for a
clear arc, the passenger needs a clear landing and a missed seat
leaves the traveller on foot with the fare still in their purse.
Watch the first live step, the view through the cottages and the
first frame after a rejoin.

The 2,256 × 2,472 m survey includes water. All 56 directions
between towns remain possible with any one of 11 links out. The
672 map tests are independent of timing. A second test covered
28,448 departures per version against the five scheduled repairs.
With the revised sign decision, checking the time at the entrance
removed 250 needless waits and 101 trips through a town twice.
504 trips finished earlier. The script gave each traveller Tess's
pace. For actual shifts follow Bryn when his tools miss closing
time or watch Lark meet Elsie on Star Pier without an invitation.

### Measuring the private build

See [travel, scale and room timings](docs/performance/2026-12-28-halls.md)
and the CSVs alongside it. The last gameplay change was `361a163`.
The benchmarks ran at `b086805`. A later tower test correction
reached `fe292d5`. All 38 benchmark rides finished. Of 1,192 room
switches, entry to a prepared dining room or Guild took a median of
6.60 ms headless. Direct entry on the first load had a 97.82 ms
median. At 104 m a ride in Halls had two frames over a second before
Eastgate. On separate four-way walks, guests sometimes displayed
multiple steps together. Check the first visit, distant camera,
cold restore and guest correction on the PC.

The four-observer host check uses 17 authored schedules plus zero,
512 or 1,024 synthetic journeys. Four travellers received detailed
movement. With 1,041 schedules, in 1,800 ticks the timetable removed
2,439 due items and made 37 changes of activity. It made zero new
route searches, followed by two at breaks in a separate half-hour
trial. Extra records stay out of the playtest. In 24 four-process
tests the host positions agreed to the millimetre. After the last
observer left there were no traveller bodies or movement callbacks
in the next 300 ticks. These checks do not measure hundreds of
people meeting at one place.

### Retest record

`node tools/astra/check.mjs all` passed 85 suites across 105 game
launches with 15,372 PASS lines. All 16 four-player modes passed.
The 16 migration sources include the original Phase 5 tip and Oak.
Each Windows playtest uses its own save directory. Keep everyone
in the party on the same build.
The original `phase5/living-world` tip remains `30c94a3`. Its controller
route and the differences between versions are in
[Living World](docs/STARFALL_LIVING_WORLD.md).

Earlier entries describe their own packages. The hold on regional rooms
and watchtowers ended with this pass. The eight settlements are unchanged.

_0.23.1 Oak and Road · Story 31 · hosted 30 · protocol 42_

## Oak and Road · private first morning

[Playtest route and menus](docs/STARFALL_OAK.md) ·
[Opening](docs/STARFALL_OPENING.md) ·
[Checks](tools/astra/README.md#oak-and-road-checks) ·
[Implementation](room_3d/README.md#oak-and-road-file-map)

Local `chapter1/oak-and-road` starts at Welcome
`91bf0797087e3ab6d6419f48e380de10e8728661`. The last runtime change
is `51a1807`. `e58a347` adds the long walk and preview checks. Keep these
private files separate from Welcome. No story sequence, new boss, new
interior or launcher update is included.

* Start a new solo slot. Try **B / Esc** at review. When you confirm,
  check the carried key, 5 Gold, Manual camera, Adventurer and Cinderbell.
  The film still loops. The welcome explains that the story is optional.
  Continue lists the traveller and place. Coin stays in play.
* Try returning the key and eating the roll before 11. The first 2.5
  seconds **after** the plate arrives count towards the meal. A guest
  can cancel before finishing. When it clears, order again or remain
  seated. Try packing a loaf at the serving end.
* **Y / I → Whistle** marks Orchard Stables. Choose one free permanent
  horse. Head east to Tideglass. **View / M → R3 / F** previews food
  and free fruit without moving an existing pin. At the square compare
  the kitchen to Corin’s stock. On a second save try Bellhorn Glade,
  floor 2 of Orchard Mine, Continue and the return hoist.
* The package uses **Starfall Oak and Road playtest**. F5 still uses
  ordinary Starfall data. Keep complete backups. Never share a visitor
  key. Older and hosted characters keep their own starts, acquired
  horses and paid stable rules. Use matching builds for four-player play.
* The earlier entries below describe their own revisions. In particular,
  the Welcome solo register, picking up a key, and charging at the moment
  a plate arrives have changed. Guild and dungeon work mentioned after
  the Living World checkpoint belongs to its own later phases.

### Verification and scale

The [travel review](docs/performance/2026-12-28-oak.md) separates the
original 17 schedules from the larger synthetic runs. It includes
all 672 ordered routes, real gate walks, the three four-player trips
and measurements on both sides of the Oak change. Closing any one of
the 11 links kept all towns connected. A synchronized set of 1,024
departures exceeded a 60 Hz frame budget. Spread large future events
out and test a crowded street before increasing the visible cast.

The ZIP comes from `0d19ca3`. The only script change since packaging
is the screenshot check in `ca30d0b`. It draws each room once when
rendering is manual, so that GLES3 can finish setting up the sky.
No game script, asset or save format changed after packaging. All 79
source suites, 14 loopback multiplayer modes and 14 migration sources
passed on Linux. The extracted Windows
PCK ran in Linux Godot. Check native startup, a real controller, sound
on mine exit and frame pacing on the PC. The previously reported
Windows audio shutdown error remains unresolved.

## Previous Welcome review · 10A through 10C

_27 December 2026 · 0.23.0 technical preview · Story 30 · hosted 29 · protocol 41_

[Controls and capture](docs/STARFALL_OPENING.md) ·
[Opening, travel and timings](docs/performance/2026-12-27-welcome.md) ·
[Source checks](tools/astra/README.md) ·
[File map](room_3d/README.md)

The playable revision is `76d5321` on `phase10/welcome-and-interface` from
`5c9abd3`. The title is `1a1adc0` and the welcome is `ea8a594`.
`b04265c` updates the multiplayer and courier check scripts only.
This checkpoint stops at 10C. **The main story is entirely optional
and still in development.** The current activities and all origins are
available without taking on a job or tracking an objective.

Use the private **Starfall Welcome playtest** for this visit. Extract
the whole ZIP into a new folder. The desktop editions use a
separate Welcome profile. The playtest source ZIP uses the same profile
name. Its Windows launcher keeps test data in the extracted folder. The full
development checkout uses the ordinary game profile. Keep the whole profile with
its keys and backups if you plan to update an existing save.

1. Let the morning play past 45 seconds. Try a single press, or hold
   **A** through the cut. You should reach the menu with no save selected.
   Try **Enter**, **Space** or click on another launch. Under **Settings**,
   choose reduced motion or Low view distance and relaunch for the still.
2. Read the welcome and **Playing together**. Hide the welcome, leave
   and reopen it with **About Starfall**. Check the same setting from
   **F2 / Start** while playing. Try a favourite text size and high
   contrast in **Settings → Interface**.
3. Choose **New Game**, dress a traveller and pick an origin. Take
   the key from the desk. Walk downstairs to reception. Use **A / E**,
   try **Keep my room**, then talk again. Check out of Oak and ask
   about booking a room. Back out of the price with **B / Esc**.
   Walk out to Honey Loaf. Talk to Mara, try the
   replies and use **Y / I** to shop. Check that a purchase updates
   your balance once. Pin a place on the map with **View / M**.
4. For a travelling speaker, try Rue outside Ink & Quill before 08:15.
   Away from the capital, try Fenn at Bell Landing. When Bryn’s tools
   arrive, the supplier notice becomes a price and the shelf fills.
   Check both the offer and the promise with large text. On a long
   page, turn with **LB / RB**, **Page Up / Down** or the speech arrows.
5. Leave for the menu. The next choice should be **Continue Game**.
   Check your slot, origin, purse, house keys and any shop receipts.
   The film returns on a new launch.
6. Use matching builds on a trusted network. The host shares the
   private address shown on **F2 / Start**. If several addresses are
   listed, page to the one on your shared network. Friends use
   **Join a game**. Talk at reception with different text sizes.
   Close and **Continue hosting**. Friends choose **Rejoin last host**
   with their original profiles. Join in another order and check
   each room, purse, welcome setting and interface size.

Cloud checks use Linux, disposable profiles, virtual controls and
software rendering. Native Windows and macOS launches, real sticks,
hotplug, monitor scaling, speaker balance at the loop, live frame pacing
and separate households still need human review. The private film shows
a staged supper with four traveller rigs. For actual multiplayer results
see the [development log](docs/STARFALL_DEV_LOG.md). On the Dummy audio
driver both tracks stayed together but trailed the picture by 1.49 s
at the second wrap. Please listen as night turns to morning over
several loops.

---

_27 December 2026 · Godot 4.7.2 · 0.22.0 preview · Story 30 · hosted 29 · protocol 41_

## 9 · Make a living

[First shift](docs/STARFALL_HOMES_AND_TRADES.md#9--make-a-living--0220) ·
[Checks](tools/astra/README.md#quay-stores-checks) ·
[File map](room_3d/README.md#quay-stores-file-map)

The second South Quay checkpoint is `69e3b83` on
`phase8-9/homes-and-trades`, including both milestones.
Use **Starfall Quay Stores playtest** for this build. The two
private builds have separate profiles. Use one matching version for a
group. Keep a backup of the whole everyday profile before testing an
upgrade from source, including the guest key and checkpoint backups.

- Check out at the Sleeping Stag and pick up an apple by the inn or
  Clover Cottage. **View / M** to pin **Quay Stores · Trade**. Go over
  the river. The green awning is next to the red packing shed.
- **A / E** on the latch, walk in and use the till. Take a free shift
  between 07:00 and 19:00. Slice one apple at the rack. Bag it after
  six seconds and use **My stock & prices**. Set the bag to 1 Silver
  8 Copper. Open the sign, serve in person and watch for Willa.
  If she misses you, try again on her next break. **B / Esc** backs out.
- Close the sign. Use **My till & receipts**, check the sale, collect
  the earnings and hand back the shift. Rent on Clover Row and look in
  the cottage book with **X / F**. Willa leaves the keeper a note.
- Try two friends competing for one item, let a helper cover for the
  keeper, or try the honesty bell while adventuring. One shared purse
  starts at 64 Copper. Each 10 Copper apple you buy from the shed
  tops it up. From zero it takes two purchases to cover lunch.
  Willa buys at most one bag per day across all keepers.
  The host clock stops with the world. Trays, tags, earnings and keys
  follow the original characters, even if the group rejoins in new seats.
- With an empty purse, find shells just north of the Starfall Harbour
  pin, by the railing opposite the purple sail. Wait 20 seconds between
  pickups. Face the green door of Ink & Quill with Toma to your right.
  At the counter, **Y / I**, then **RB / Page Down** for Sell. Five
  shells cover two nights at Clover.
- The shop has one counter, one craft, four goods and one local customer.
  Native Windows and Mac launch, physical pad feel, audio, door clearance
  in crowds and separate computers remain human checks.

### First checks with friends

1. Try crossing the shop threshold as Willa comes in. Watch both
   doors from either side. Try the close camera and a slow turn on a
   physical stick. Step back to read every shelf tag or open **Stock &
   prices**. Check speech, bells and rain indoors.
2. Put a chair beside the cottage entrance. Sit from either arm.
   Verify the central mat still leads out. Lend a key and recall it
   while a friend previews a move or has a trade open.
3. Race two offers, then open the map or bag before the host replies.
   Close the overlay and check that no Coin moved. If a save warning
   appears, restore write access and save again before leaving.
   The whole party sees a host write failure.
4. Restart with a different join order. Compare the till, mantel and
   Guild receipts, including the player who stayed in Orchard Mine.
   Try on different machines. The automated peers share one computer.

### Checkpoint tests

Both milestones passed `node tools/astra/check.mjs all` on Linux
in clean archives. Clover Row passed 67 suites across 81 launches.
Quay Stores passed 71 across 86. The same suites passed at `bdf4348`
with stronger sign tests. The desktop packs contain the game at
`69e3b83`. The [timing report](docs/performance/2026-12-27-south-quay.md) covers
three view distances, indoor stays and 1,041 simulated journeys. See the
[development log](docs/STARFALL_DEV_LOG.md#full-regressions-from-the-playable-commits)
and [feature notes](docs/STARFALL_HOMES_AND_TRADES.md) for the
controller walks, earlier save writers and package checks.

Watch the first trip west. Try Continue at Clover on High and stay
inside until the street unloads. One first exit here accounted for
14 of the 28 late steps after crossing in the revised game. Test
leaving while another player approaches. On this Linux host there
were fewer late steps after returning outdoors, but a save crossing
at Clover still took 60.87 ms. A separate Medium
return walk peaked at 108.67 ms. Both are headless measurements.

### Previous checkpoint · Clover Row

_27 December 2026 · Godot 4.7.2 · 0.21.0 preview · Story 29 · hosted 28 · protocol 40_

## 8 · A home of your own

[Walk home](docs/STARFALL_HOMES_AND_TRADES.md) ·
[Checks](tools/astra/README.md#clover-row-checks) ·
[File map](room_3d/README.md#clover-row-file-map)

The playable Clover Row code is `5ba2186` on `phase8-9/homes-and-trades`,
from the complete Underways handoff `c375a7f`. The broad
[roadmap](docs/STARFALL_RELEASE_PLAN.md) still ends with **A world of
your own**. The two review steps are **8 · A home of
your own** and **9 · Make a living**. The first checkpoint covers housing.
Use 0.22.0 for ordinary group testing. The 0.21.0 comparison build
predates the review fixes. A late lease offer can hide behind the map
and accept input there. Wait for the offer, then accept or decline
before opening another menu. Some arrangements near the door and
bookcase can obstruct a chair. Keep the starting layout when in doubt.
The party badge can cover Fullness and the map line to Ink & Quill
can cross Toma. Approach the door from a little to the left.

- Extract the private Clover Row ZIP. Use the same version for all four
  people. These builds use **Starfall Clover Row playtest**. A Git checkout
  still uses the everyday profile. Keep a full backup including guest keys.
- Choose any origin. Take the inn key, check out or keep the booking,
  then pin **Clover Row · Homes** on the map. Use **A / E** to read the
  terms at a striped awning. Confirm to rent for 6 Silver, then use the
  latch again and walk through. Use **X / F** inside. Change a chair,
  holding **LB / Tab** for a view from above. Release to place it,
  try the bed and come back with Continue. Buy with the rent credited.
- Friends can each hold one of four cottages. Inside, lend a helper key,
  watch a friend move a chair and recall their key during another preview.
  Try a reconnect in new seats with someone else in a shaft.
- A title belongs to the save and stable player identity. Keep the home
  record and wallet together during migrations. An expired lease packs
  everything, closes visits and keeps rent credit. One real item can rest
  on the mantel. Use a sign to collect it even after expiry.
- A visitor returning after redecorating keeps their saved spot if the
  door is reachable. Otherwise they return by the entrance. A friend
  must stand before you can move their chair.
- Still to review with people are pad feel, camera clearance, audio,
  native desktop launch, and lag on separate machines. Larger plots,
  building and joint ownership are outside this first home.

### Previous review · The Underways

_26 December 2026 · Godot 4.7.2 · 0.20.0 preview · Story 28 · hosted 27 · protocol 39_

## Phase 7 · The Underways

[First descent](docs/STARFALL_UNDERWAYS.md) · [Checks](tools/astra/README.md#underways-checks) · [File map](room_3d/README.md#underways-file-map)

The local branch `phase7/growing-dungeons` continues the complete 0.19.1
Guild preview. Play `build/Underways-0.20.0/Windows/Starfall.exe` on the
development PC. Open **Underways guide.html** beside the player ZIPs
for the route, a chaptered video and the full controller run. The two
desktop packages use **Starfall Underways playtest**. F5 in a source
checkout still opens normal saves. Keep that whole profile backed up,
including the guest identity. All peers need the same release.

- Pin Bellhorn Glade with **View / M**. Defeat three monsters in the
  same clearing. Enter the new arch on foot with **A / E**. Use the
  map underground, light both bells, then meet in the north vault.
- The host owns each site's deepest floor, opened gates, foes and crew
  clock. Each character in the vault at victory has their own claim.
  Check any Guild desk under **Underways**, one **LB** from Requests.
  No card is required to enter, read a report or take a find. A card
  lets you sell it at the Monster desk.
- The eight shafts use generated layouts, a shared two-gallery puzzle
  and three repeating keeper attacks. The optional nine-floor story
  and Phase 8 are separate. The ordinary 0.17.0 release stays on
  `master`. Keep the `Build` branch for the two regular player ZIPs.
- Next playtest priorities are human controller feel, a native Mac
  launch and separate computers with real network delay. Check the
  first lift and rejoin after someone else has opened another floor.

## Phase 6 · Eight Guild offices

[Playtest guide](docs/STARFALL_GUILD.md) · [Test commands](tools/astra/README.md#guild-checks) · [File map](room_3d/README.md#guild-file-map)

On the development PC use `build/Guild-0.19.1/Windows/Starfall.exe` or
extract either player ZIP. These packages use **Starfall Eight Guilds
playtest**, separate from everyday saves and the older Blue Tin preview.
F5 in this checkout still opens the normal profile. Keep a backup of the
whole profile before trying a save upgrade. Only connect matching builds.
Preview 0.19.0 saves continue here. See the offline `Guild guide.html`
beside the Windows folder for a video and controller prompts. The work
is on `phase6/guild-network`. The regular release stays at 0.17.0.

- Register once. At the capital request board use **Y / G** for regional
  work. Use **LB / RB** to change sections in the desk. The original
  letter, town papers, room, money and character remain available.
- The host owns supply closures, supper and the travelling residents.
  Keep signatures, payments, receipts, ranks and held goods with the
  returning character. Never trust a client quote or grant a second fee
  for a stale confirmation. Only an unfinished post offer is temporary.
- Try **Walk with Rue** before 08:15, **North Bridge outrider** with your
  own horse and **The bell at Fern Hollow** on foot. The last is a real
  wild trip. A safe turn at the fork can be a successful outcome.
- A packed Bellhorn can be sold or divided. Other creatures still drop
  individual goods. Six new offices are outdoor desks. This release does
  not add matchmaking, town interiors or a dungeon.
- For human review, check prompts and walking pace with a controller,
  the overnight trips and a friend reconnecting in a different seat.
  Check native macOS launch and a real two-machine session. Keep the
  Living World release and its ZIP branch intact during playtesting.

## Phase 5 · Living World

[Cloud checkpoint](https://github.com/Rafiur9Rahman/Starfall/tree/phase5/living-world)
from [Highroads](https://github.com/Rafiur9Rahman/Starfall/commit/e5b1da907306b801770ab171b4714d9c6bc033d6).
[What to look for](docs/STARFALL_LIVING_WORLD.md) ·
[Four-observer measurements](docs/performance/2026-12-21-living-world.md) ·
[Checks](tools/astra/README.md#living-world-checks)

**Current game on master.** The regular Windows and Mac builds include
Living World at `30c94a3` and the traveller and carriage fixes through
`5ec27c9`. See [approach measurements](docs/performance/2026-12-22-cairnwatch.md).
Open the [Windows guide](docs/players/Starfall-Windows.md) or
[Mac guide](docs/players/Starfall-Mac.md) to play. Use the same version
for all four players. Review the [save precautions](#saves-and-multiplayer)
before upgrading and [desktop packaging steps](#desktop-packages) to build.

### Separate controller playtest

The local review folder includes optional **Cairnwatch.cmd** and
**North-Bridge.cmd** beside the Windows folder. Each opens a fresh
temporary solo profile. Hold the left stick up and B for about eight
seconds. Check the first approach, turn around and repeat. These two
starts and their generated fixtures stay outside the Windows ZIP.

**Controller review.** Extract **Starfall-Living-World-Windows-x64.zip**
to a fresh folder and open **Starfall.exe** beside **Starfall.pck**.
Read **START HERE.txt**. This private playtest uses
`%APPDATA%\Godot\app_userdata\Starfall Living World playtest`.
Leave the original profile and guest keys alone. The separate source
ZIP also uses the playtest name. A Git checkout still uses the normal
profile. Use matching builds for all players.

1. New Game, take your key, leave the Sleeping Stag and confirm checkout.
   Press **Start, Down, Right, A** for the Road book. Mark **Ink & Quill**,
   check **View** and speak to Rue before 08:15. Promise to meet him.
2. Mark **Suncrest oven**. Follow the red coat north past the guild or
   get ahead on the stones. Look through the parked coach near 09:00.
   Only the obstructing foreground should fade. Try returning to the
   title halfway up the hill, then **Continue Saved Game**. Re-pin
   the oven if needed.
3. Near 16:40 on a clear first day, step closer to Rue than Bess,
   press **A** and keep the promise. Check the recipe by the bread.
   Watch the stile at 17:45. A seat depends on timing, weather and money.
4. Turn pages with **LB / RB**. At Mossbell check the pans the morning
   after the Forest Pass repair. At Driftlight watch the 16:00 fitting.
   Friends in different towns can see the result of the same trip.
5. For the long coastal route, look for Nima at Driftlight on the
   fifth morning. Lantern Causeway has freight work from 08:00 to
   18:00. Follow the charts over the Steps, through Tideglass and
   west along Pier Walk. Nima sleeps in Starfall after a late arrival.

**Map review.** Open **Starfall-Road-Atlas.html** offline. The ten
shortcuts jump to recorded moments, including both legs of Nima’s
detour. Pick two towns under **Road closures** and remove one road.
The map compares distances including the gate walks. All 11 links
carry resident traffic in the five-day recording. The planner handles
a closure on any one. The live rotation uses five specific freight
holds. Players may still walk those roads.

The 17 schedules in this review include the existing courier. Bess stays
at the public oven. Kip is the shepherd. Three counters now have limited
shared deliveries. Individual memories follow the saved player even
when guests rejoin in a different order. Only a real attack on the
optional Fern Hollow trail can end Fenn's route permanently. Stand
close and help with **A / E**. Roads remain safe. There are no fines.

**Evidence.** Extract **Starfall-Living-World-checks.zip** and open
**index.html** offline. The short controller clip uses the private PCK
on Linux, with injected input, the normal camera and a real save between
launches. The longer tour uses directed times and camera angles and
predates the bridge camera change. For a second evening with friends,
[change seats after making a promise](docs/STARFALL_LIVING_WORLD.md#try-a-seat-change-with-friends).

All 51 suites passed with the private runtime. All seven co-op modes
passed with four Linux processes over loopback. The Living World case
also passed inside the extracted PCK. The Suncrest party fixture at
`d9bdfac` waits for local scenery separately from the lamp update.
The [log](docs/STARFALL_DEV_LOG.md#four-views-of-one-traveller) explains
the original failure and the passing rerun. Migration checks used
six old save writers, from 0.13.0 through 0.16.1.

**Scale.** The planner kept all 56 ordered town pairs connected with
any one link closed. Four separate observers kept four travellers active and one
visible on the host with 17, 529 or 1,041 schedules. The extra records
are synthetic. Headless median frame times in milliseconds were
2.645 on Highroads, then 2.892, 3.220 and 2.830. The normal cast had a
79.804 ms outlier. See the [measurements](docs/performance/2026-12-21-living-world.md)
for the range, event costs and limits of these timings.

**Still to try in person.** Check reading time at the oven, how easily
the coach can be followed, crowded gates, the pier reveal and the length
of the new roads on the owner's controller. Try a two-machine session
with a native Mac client. Keep the other branches and escorts for Phase 6,
dungeons for Phase 7. Passenger transport and new full interiors remain open.

## Phase 4 · Highroads

The earlier regular 0.16.1 desktop packages and private North Bridge
training packages predate Living World. Keep them with their own saves.

### Eight towns and the wilds

[Routes and distances](docs/STARFALL_HIGHROADS.md) · [Performance record](docs/performance/2026-12-21-highroads.md)

Starfall extends south through Larkspur Gardens to South Quay. Walk
over North Bridge to Suncrest, west from Willowbank to Mossbell, east
to Tideglass or south to Driftlight. All eight settlements share one
continuous map. The six new destinations have streets, markets, gates,
landmarks and seats. Phase 5 adds travellers across the region and
working counters at Cinderstep, Mossbell and Tideglass.

From town, **View / M** then **LB / −** once opens the northern route.
Twice opens the World Atlas. **Right** pages from Towns to Wilds to Stops.
**Up / Down** changes the highlighted place. Press **A / Enter** to set
or change a waypoint. **Y** returns to your location. **B / Esc** closes.

Both lanes to Suncrest are paved. Follow the stones past the trough,
Pine Rest, Bluebell Hollow and Beacon Rise. Keep going north at Three
Ways. Bess serves bread by the oven **1,080 m** from the bridge. The
side roads at Three Ways reach Cinderstep and Crownmere. Pack food.

### Try the two closest clearings

1. **New Game** opens character creation. B backs out. Choose an origin
   after **Next** or pick **Decide later**. You wake at 07:00. Take the
   key and try breakfast before 11:00. Check out at the desk or exit.
   **Continue Saved Game** works with your existing slots.
2. On foot, **Start / F2** offers a visit to North Bridge training yard.
   It warns if you owe checkout. Walk east out of the yard and follow the
   road north. The direct route from town passes the guild and bridge.
3. **View / M** opens the map. Zoom out once with **LB / −**, select a
   clearing and press **A**. **B** closes the map. The trail ends in a
   safe place to equip a kit. Both roads to Suncrest stay peaceful.
4. Watch a herd feed beyond Sheep Gate at **Bellhorn Glade**. Keep away
   from the gold flowers. Look for a Moonbell and use **X / F**. Take
   the signed dirt turn east of Cart Lane for **Ember Camp**. Cross the
   orange stones and try a staff shot on the move. Guard a swing or step
   outside the red arc. Collect a badge. [Pad and keyboard route](docs/STARFALL_COMBAT_PLAYTEST.md)
5. Leave and revisit. Check that the survivors stay alert for a while.
   An empty territory starts to refill after several hours on the game
   clock away from visitors. A depleted Poise bar returns a player to
   the trail. Equipment, coins and the contents of the Item Box are safe.

### Saves and multiplayer

The project and regular desktop builds use the normal player directory.
On Windows it is `%APPDATA%\Godot\app_userdata\Oracle Inc`.
On Mac it is `~/Library/Application Support/Godot/app_userdata/Oracle Inc`.
Close the game first. Back up the full directory and protect every guest key.
Use the isolation steps below for tests. Story **25** and hosted **24**
add regional timelines and personal memories. Story **24** and hosted **23**
move saved visitors and finds with Suncrest and the two original groups.
The other six groups start independently. Preserve the entire pre-upgrade
profile and its backups. To roll back, pair an older copy with its
matching release. Avoid loading a new save in an older executable.

All Living World players use protocol **36**. Only the host advances groups, resolves
combat and hands out drops. One nearby traveller keeps a group active.
Far away, the host keeps a timetable. Routes, local alarm, health, losses,
return times and unclaimed items persist. Active attacks, targets, loans
and Poise are temporary. A traveller saved inside danger resumes beside
the trail. Bow carry stays on the local device.

### Review and next step

The original Phase 4 checkpoint is [604e2af](https://github.com/Rafiur9Rahman/Starfall/commit/604e2afc60c0af9cd49a63687765a91f21be58b5).
The expanded layout follows it on master. Keep the owner's profile
private. They plan to play later. Check the length of the run with a
physical pad, visibility of trail warnings on both forks, pace on
horseback and the feel of the coastal loop. Native macOS launch and a
real two-machine session remain untested. The owner authorised Phase 5
after automation and still plans to try these roads on a controller. The [earlier habitat timings](docs/performance/2026-12-21-habitats.md)
belong to the shorter map.

For a fresh-launch comparison, see [frame timings](docs/performance/2026-12-21-first-visit.md).
The [optional playthrough logger](tools/astra/README.md#recording-an-actual-playthrough)
writes slow frames locally when the game closes. Regular play uses no logger.
Regenerate the six starter cards after edits to the starter models using
[the portrait bake](tools/astra/README.md#rebuilding-the-starting-portraits).

### Current checks

See the [development log](docs/STARFALL_DEV_LOG.md) for this update and
[the frame timing procedure](tools/astra/README.md#first-visit-frame-timings)
for first-launch comparisons. The earlier videos and screenshots below
capture the previous controller behaviour.

### Earlier 0.15.0 cloud checks

The game in both ZIPs is [213ea33](https://github.com/Rafiur9Rahman/Starfall/commit/213ea33ac24734f3c151a184d5a196416b86ccd1).
The handoff adds documentation and a windowed input test. Linux
Godot 4.7.2 passed all 36 suites on a clean import. The extracted source and Windows game
pack each passed 197 combat checks through a restart. A separate
13-check controller route exercises the normal title, register and Continue.
The 14 windowed keyboard and mouse checks cover recapturing the cursor,
aiming, casting once, blocking and keeping map and Item Box clicks separate.
Four processes ran the yard together with a late join and a reconnect.
The road still passes its round trip and single-payment checks.
See the [test record](docs/STARFALL_DEV_LOG.md#north-bridge-playtest)
and [portable commands](tools/astra/README.md#portable-checks).

The offline gallery has 24 screenshots. Four use the extracted Windows
pack from the normal controller route. The others include side views of
the hits, hands and weapons at the same revision.
The short movie uses staged angles and live actions recorded during
integration. The Windows pack ran under Linux Godot. The unsigned
Windows executable and CMD launcher still need a Windows run.

## Open the Phase 2 checkpoint

The following road instructions describe the earlier Suncrest source
checkpoint. Use the section above for current playtest files and networking.

The branch [phase2/suncrest-road](https://github.com/Rafiur9Rahman/Starfall/tree/phase2/suncrest-road)
starts at `1c3568fbfd196e545546ffad121ef448c3aa6651`. This is a source
checkpoint. The 0.13.0 ZIPs, desktop shortcut and [illustrated town
guide](docs/reference/Starfall-0.13.0-Town-guide.html) predate this road.

For the private Cloud playtest ZIP, extract `Starfall-Suncrest-source.zip`
into a new folder and read `START-HERE.txt` beside `project.godot`. It
contains the game source and audio credits. Godot is required. The tests,
planning library and Git history are on the branch.

To use the full branch from the existing Git checkout on the PC, fetch it
and put a detached copy alongside it. Use a new folder name if this one
already exists.

```powershell
git fetch --no-tags origin refs/heads/phase2/suncrest-road
git worktree add --detach ..\Starfall-Suncrest FETCH_HEAD
Set-Location ..\Starfall-Suncrest
```

**Protect the original games.** Both checkouts use the same player directory
by default. Close Starfall and back up the whole
`%APPDATA%\Godot\app_userdata\Oracle Inc` directory, including the visitor
key, before opening an old save. Older builds cannot read upgraded saves.
For normal play, import this folder’s `project.godot` into Godot **4.7.2**
and press **F5**. The main scene is `room_3d/room.tscn`. **New Game**
creates another solo slot.

For a first look with an empty profile, run the following in a **new
PowerShell window** in the Suncrest folder. This redirects game data
only for that shell and its children. Reuse the last command in the same
window to test a restart. The throwaway saves stay under the printed
temporary path. Close the shell when finished.

```powershell
$godot = Join-Path $HOME "Desktop/Godot_v4.7.2-stable_win64_console.exe"
$testHome = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ("StarfallChecks-" + [guid]::NewGuid()))
$env:APPDATA = $env:LOCALAPPDATA = $testHome.FullName
$testHome.FullName
& $godot --headless --path . --import
& $godot --path .
```

<a id="first-walk-to-suncrest"></a>

### Earlier 0.14.0 walk to Suncrest

1. Pick either background or decide later. Take the key, go downstairs
   and leave The Sleeping Stag. Follow the teal banners past the guild.
   **North Bridge** is separate from Market and Willow and from Windmill Farm.
2. Press **A / E** at the notice to mark **Suncrest Oven** or just walk.
   Open **View / M**, then **LB / −** once for the whole road. Try **B / Esc**
   to close. The blue lamp still belongs to Nell’s optional job.
3. Walk between the sheep at 70 m. At 155 m take the right-hand cart
   lane. Look for the trough at 250 m. Follow the wheat uphill to the
   striped stalls and the oven at 360 m. The white sails turn above it.
4. Talk to **Bess**, the miller. Take the sack or leave it. The optional
   bread choice is separate. On the way back, take the **west** lane
   from the trough, on the right when facing town. Sit by the pond.
   Stand, quit and continue there to check the hillside save.
5. Walk back across the span and hand the flour to the innkeeper at
   **reception**. Check that you receive **1 Gold** only once. Rooms and the original
   jobs are still available. The journey is free with an empty wallet
   and works with a full Item Box.

See the [controls and scripts](room_3d/README.md), [eight-phase plan](docs/STARFALL_RELEASE_PLAN.md),
[planning library](docs/reference/README.md) and [development log](docs/STARFALL_DEV_LOG.md).

### Capital regression route

1. Choose **New Game**. A new character starts with 5 Gold. Take the
   key, go downstairs and check reception. Use **Continue Saved Game**
   on the title screen to see the original journey and new save side by side.
2. Walk behind a tree. Compare **Assisted** and **Manual** in Settings.
   Disable door guidance separately if desired. Open **View / M**, change
   your pin twice, then return to the street using **B / Esc**.
3. Visit Dain at Cinderbell Forge. Check the goods on the wall and the
   Item Box at his counter. At Honey Loaf, watch for Mara when it rains.
4. Eat from your Item Box, sit at Tide & Tea, and order with X / F.
   Sleep at the lodge. Collect breakfast with your room key from 07:00
   until 11:00. Check out to choose a new stay at 7 Silver or 1 Gold.
5. Use the market to earn 8 Gold for a horse. After dismounting, walk
   a little way. Use **H / D-pad Left** to recall the horse and call it
   back. Watch the ferry from the crest of either bridge at sunset.
6. Offer Nico a chart from the museum. Ask Lyra about the late shift
   after the other walkers go home. Visit the lodge tablecloth again.

### Saves and co-op

On Phase 2 the save schemas are story **21** and hosted **20**.
Connect matching protocol **30** clients for that earlier checkpoint.
A 0.13.0 save (20/19) gains an unclaimed flour order. The address, bread choice, handoff and pay are
private to that traveller. The host keeps each player's key, luggage,
wallet, work and personal conversations
along with public changes. The first patch stays visible when its maker
leaves. Dinner orders and unconfirmed trades expire. Horse ownership and
Item Box capacity persist. One old Coin converts once to 100 Copper.
The original solo file is slot 1. Numbered saves use `starfall_market_N.json`.
The host runs the town for up to three guests. Use matching clients on
a trusted private network. Keep the existing `Oracle Inc` profile directory
and visitor key. A previous installation cannot read an upgraded save.
Keep the old checkpoint when moving between releases.

### Verified in Cloud

The [development log](docs/STARFALL_DEV_LOG.md) lists the game and test
commits. A clean import passed all 35 suites. The main route measured
360.08 m. Walking from the notice to Bess took 136.22 seconds under
scripted input. The return test restarted at Quiet Bank and finished
the delivery at reception. The staged game read solo and hosted saves
written by the original 0.13.0 code and preserved their backups.
Four ENet players split across the region. The courier reconnected on the
road and kept the same progress after a host restart and slot change.

### What still needs a human playthrough

Cloud checks used Linux Godot 4.7.2, scripted controls, Mesa software
rendering and actual ENet peers on the same machine. Try the close camera,
fork readability, controller prompts, quiet-bank return and field climb
on the target PC. Compare Manual and Assisted, Low and High, and listen
in rain and at sunset. Check a physical pad and two computers on a
trusted network. Native Windows and macOS packages for 0.14.0 have not
been built or tested.

The 300 × 210 m capital keeps its bounds. The new land runs north in a
66 m strip, with two paths, the village and its exterior mill. The other
six settlements remain planned. The ferry passes under Willow and Market.
Passenger service, new interiors, combat and dungeons stay outside this trip.

## Commands

### Private builds

For Quay Stores (includes Clover Row), start from a clean checkout of
`69e3b83` or a later compatible commit. Use Python 3.11+, Node 22+,
Git, Godot 4.7.2 and the official standard export templates. Put
`godot` on PATH or set `GODOT_BIN` to the executable. Use a fresh folder
outside the checkout.

```sh
python -B tools/starfall/build_playtest.py --trades --templates path/to/templates.tpz --output path/to/quay --party
```

For the first milestone, use a separate checkout of `5ba2186` with
`--homes` in place of `--trades` and a different output folder.
Use that version's runtime and checks. Its original preset still names
0.19.0 in desktop properties. The refreshed comparison copies apply
only the preset stamping and binary checks from `6e75827`. The game
files, profile and tests are the original Clover Row versions.
The 0.22.0 builder checks the version, both save formats and the
protocol before exporting. It refuses an older playtest flag.

Each command stages the 3D runtime and writes private Windows, universal
Mac and source ZIPs. It checks the extracted games. The optional
`--party` step mixes the two desktop data packs on four local peers
and switches the host pack on restart. On Linux this runs the packs
under Godot for Linux. Check the native executables separately.
Keep the ZIPs and disposable profiles out of the repository.

### Existing Windows development launcher

Rebuild the Windows launcher after cloning or moving the project.
It uses the .NET Framework compiler and both Godot 4.7.2 Windows
executables on the desktop. The generated launcher stays local.

```powershell
.\tools\starfall\build_launcher.ps1 -DesktopShortcut
```

For the [Godot MCP tools](tools/astra/README.md), open a fresh Codex chat
in the trusted Starfall folder. Run `codex mcp get oracle_godot` in that
folder to verify the configuration. Run `node tools/astra/verify.mjs` to
check the server, local documentation, a save and a controller playtest.
Use the standalone CLI for the full run. The server has a shorter
timeout than the full controller routes on some machines.

From the project folder on Linux or Windows, see the
[portable checks](tools/astra/README.md#portable-checks) for setup and
the twelve earlier source revisions needed to test upgrades. Check
the Godot import first. The 71 suites use disposable profiles.
Run the multiplayer cases one at a time.

```powershell
node tools/astra/check.mjs journey
node tools/astra/check.mjs suncrest
node tools/astra/check.mjs highroads
node tools/astra/check.mjs combat
node tools/astra/check.mjs wild
node tools/astra/check.mjs habitat
node tools/astra/check.mjs post
node tools/astra/check.mjs cottages
node tools/astra/check.mjs homewalk
node tools/astra/check.mjs terms
node tools/astra/check.mjs wares
node tools/astra/check.mjs quayshift
node tools/astra/check.mjs tradewalk
node tools/astra/check.mjs all
node tools/starfall/measure_living.mjs
node room_3d/party_check.mjs --trades
node room_3d/party_check.mjs --homes
node room_3d/party_check.mjs --depths
node room_3d/party_check.mjs --branches
node room_3d/party_check.mjs --guild
node room_3d/party_check.mjs --living
node room_3d/party_check.mjs --relay
node room_3d/party_check.mjs --keeper
node room_3d/party_check.mjs --suncrest
node room_3d/party_check.mjs --combat
node room_3d/party_check.mjs --wild
node room_3d/party_check.mjs
python -B tools/starfall/test_source_upgrade.py
```

## Desktop packages

The original public desktop workflow below refers to 0.17.0. For
the private South Quay checkpoints use [Private builds](#private-builds).

Each regular ZIP includes a matching Word guide from `docs/players`.
Keep each guide in sync with its Markdown copy. Share the complete ZIP
for the player's platform. The Mac app is ad hoc signed without Apple
notarisation. The Windows executable is unsigned.

Use Python 3.11 or later and the Godot 4.7.2 console
executable on the Desktop. These paths work on the development PC. If
the temporary download is cleared, download the [official 4.7.2 templates](https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz)
again and point `$templates` to the archive. The builder checks its SHA-256
and extracts the required templates in a disposable profile.

```powershell
$python = Join-Path $HOME ".cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe"
$templates = Join-Path $HOME "AppData/Local/Temp/StarfallExports-4.7.2/Godot_v4.7.2-stable_export_templates.tpz"
& $python -B tools/starfall/build_desktop.py --templates $templates
& $python -B tools/starfall/test_desktop.py build/Starfall-0.17.0-Windows-x64.zip build/Starfall-0.17.0-macOS-Universal.zip --party
```

The optional `--party` flag requires Node. It connects four Windows Godot
instances on loopback using both exported data packs, switches the host
to the other pack on restart and verifies each guest's restored progress.
Omit the flag to check launch, an on-foot controller route and upgrades.

See [the Starfall file map and tests](room_3d/README.md#development-notes)
and the [controller routes](tools/astra/README.md) for focused checks.

The desktop checker tests 0.16.1, 0.16.0, 0.15.1, 0.13.0 and 0.12.0 Windows archives when
available in `build/`. Pass `--previous` explicitly for 0.11.1. It checks
each digest and uses the matching game to make solo and hosted saves.
It checks wallets, retained items, four visitors, backups and a second
load with both new packs. Mac game data runs through Windows Godot for
this test. Gatekeeper and the native Mac
executable need an actual Mac.
