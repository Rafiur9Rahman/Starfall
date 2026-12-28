# Starfall • A life in the kingdom

Agreed direction, 20 December 2026. Build on the existing Godot 4.7.2
game, its town and its saves. One region first. Eight places appear on
the [working atlas](../ideas.txt). [Highroads](STARFALL_HIGHROADS.md) connects all eight places on foot in
0.16.1. [Living World](STARFALL_LIVING_WORLD.md) is version 0.17.0
on `master`. Residents travel between all eight towns.
The capital keeps its services, Bess her mill and flour delivery. Three
regional counters now depend on carriers. Most outlying buildings remain
exteriors. North Bridge has a voluntary training yard. Eight optional
[Phase 4 habitats](../room_3d/README.md#wildlife-on-the-northern-road)
sit beyond the stone roads.
The previous four-release outline is preserved below as design history.

**Current private review · 28 December 2026.** On
`chapter1/halls-and-watch`, [Halls and Watch](STARFALL_HALLS.md)
0.24.0 follows [Oak and Road](STARFALL_OAK.md) 0.23.1. Ride from
Starfall to Tideglass, visit the staffed watch, eat at a table and
walk into the local Guild. The same services now have distinct rooms
in all seven regional towns. The 27 road posts leave the eleven roads
open. Paved roads remain safe. Keep the private builds separate.
The earlier holds below belong to those reviews. The eight broad
phases and the optional story direction still apply.

**Earlier review · 0.23.0 technical preview.** On `phase10/welcome-and-interface`,
[Welcome](STARFALL_OPENING.md) covers **10A** (a skippable in-game film),
**10B** (a welcome and co-op guide before play) and **10C** (main menu,
two field panels and the C3 conversation layout). The main story is
entirely optional and still in development. Everything available in the
previous review stays open. Stop here for review.

**South Quay · 27 December 2026.** On `phase8-9/homes-and-trades`,
[South Quay](STARFALL_HOMES_AND_TRADES.md) splits part of **A world of
your own** into two playable checkpoints. **8 · A home of your own**
adds four cottages in 0.21.0. **9 · Make a living** includes the cottages,
one trade and a general store in 0.22.0. These working labels leave the
eight broad phases below intact. Wider customisation, travel, optional
stories and polish remain ahead.

**Earlier review · 0.20.0.** [The Underways](STARFALL_UNDERWAYS.md)
on `phase7/growing-dungeons` connects a generated dungeon to each
existing habitat. It continues [the Guild](STARFALL_GUILD.md) in 0.19.1,
which works across all eight towns. The linked offices, personal receipts,
walking and mounted escorts, Fern Hollow watch, monster desk and standing
are playable on `phase6/guild-network`. The six gathering slips can mark
an actual pickup point and the correct return desk. The regular release remains
0.17.0. Test the preview with friends before merging.

## Eight phases

1. **The player.** Spend a week living in Starfall. Start or continue a
   character, choose the camera, sleep, eat, gather, trade and make rent.
   A permanent Item Box can grow. Horses belong to their owners. Make
   every shop legible and give residents somewhere appropriate to be.
   A friend can join, keep their own possessions and return tomorrow.
   Finish and playtest the capital before expanding it.
2. **The kingdom.** Map Starfall, Suncrest, Mossbell, Cinderstep,
   Cairnwatch, Crownmere, Tideglass and Driftlight as one connected region.
   Make the first journey to Suncrest work both ways, with roads, places
   to stop, streaming, an arrival and a return on foot. Test players
   splitting up. Extend the roads, water routes and coach network one
   practical destination at a time. Leave room for later regions.
3. **Combat and survival.** Give the player tools to deal with real
   danger outside the safe town. Develop equipment, melee and ranged
   attacks, spells, enemies, injury, food, rescue and recovery. The
   [approved v3 weapons](../tools/attack_studio_v3/README.md) are playable
   in the [North Bridge yard](../room_3d/README.md#free-practice-at-north-bridge).
   The owner requested a controller test run before starting Phase 4.
   The capital and both routes to Suncrest remain safe.
4. **Monster habitats.** Creatures forage, travel and defend their
   territory independently of quest acceptance. Some are peaceful until
   disturbed. Let population and local danger respond to the players.
   In 0.16.0 the Bellhorn herd protects its nest and Ember goblins defend
   a camp. Both use the world clock when nobody is nearby. Kills thin a
   group, alert survivors and delay returns. Highroads (0.16.1) extends
   this to four herds and four camps off the paved network. All eight
   settlements are reachable. See the [road guide](STARFALL_HIGHROADS.md).
   The owner authorised Phase 5 after the automated run. Personal
   controller review of the longer roads and encounters is still due.
5. **Living world.** Add personal goals, jobs, homes, money, memory,
   travel and mortality. People can take a coach or walk. A real closure
   or threat can change a journey. Guards only know what was witnessed
   or reported. Test face, name and restitution rules before penalties.
   The review build includes a resident coach, the western supply chain,
   overnight weaving trip, island fitting, kitchen and market counters,
   bell keeper and red tin. There are no fines. Keep passenger services,
   full outlying interiors and wider justice rules for a later decision.
6. **Adventurers’ Guild.** Offer optional direction through a guild card,
   conversations, local requests and escorts. A job points at a need that
   already exists. The guild can buy whole monsters or quote a fee to
   separate meat, hides and other parts. Check space for retained goods
   before accepting. Keep a receipt for anything left for collection.
   - **6A · Two offices and one job.** Bess’s tin can travel with a
     player, pass to a friend or follow the ordinary morning post. Its
     arrival changes the next bake at Suncrest.
   - **6B · Regional work.** Eight supply orders, three shortages and
     eight enquiries appear where needed. The two ends of an order
     share a single outcome. A restocked shop stops looking for help.
   - **6C · Escorts.** Walk with eight scheduled residents, ride beside
     Paz’s coach or go to Fern Hollow and back with Fenn. A rescue or a
     timely retreat can save the keeper. Settle against actual travel.
   - **6D · Guild counter.** Sell a whole Bellhorn or compare seven
     butcher’s quotes. Pay once. Take the rest from any branch later.
   - **6E · Standing.** Service from the town and road counts towards
     ranks F to SS. Promotions lower the fee by 2 Copper at all offices.
     A personal record shows the work behind a promotion.
7. **Growing dungeons.** [The Underways](STARFALL_UNDERWAYS.md) is the
   local 0.20.0 preview. Three monster defeats in the same clearing open
   a shaft. Lighting two bells opens the vault. Defeating its keeper
   extends the shaft. Three companies take turns exploring, selling
   finds or retreating. Guild signs, reports and local supper reflect
   their progress. The Way Home and its nine floors remain optional.
8. **A world of your own.** Homes, professions, businesses, customisation,
   broader travel, optional stories and polish. Profile four people spread
   across the map before considering a twenty-player service.

These phases describe dependencies. A small feature such as a shopkeeper
clearing a table belongs in the capital now. Simulating a merchant's
income, stock, memories and trips across the region starts in Phase 5. No
mandatory story campaign or next region is required to enjoy the town.

## How a distant traveller gets home

Keep the route in the atlas. The host records the traveller ID, route ID,
departure on the world's clock, time needed to walk it and any planned
delay. Most journeys are uneventful. A future incident is resolved once
by the host, with its outcome saved. Never roll the dice again when a
camera turns, someone reconnects or a region is reloaded.

While a player is nearby, use real movement and collisions. When the
last player leaves, record actual distance along the road and remaining
delay. Outside active areas, schedule the next relevant event, such as
entering another district or arriving. No per-character physics or
frame tick is necessary. Look up the current point by distance along the
road when an observer gets close. Start the actor beyond viewing range
and use a wider boundary for putting the actor away. Each client draws
its own view. The host simulates a single shared encounter if any player
is there. An escort stays active as long as a member of the party stays
close. Closing the world pauses the clock for everybody.

The [route clock](../room_3d/route_clock.gd) and its
[test](../room_3d/journey_check.gd) exercise the time and distance maths,
a late observer, a saved delay and a handover. In the example Ilias
leaves at 17:00, walks 900 m in ten real minutes and arrives at 03:00
the following day. This uses the current 24-minute day. It is a timing
fixture. The same clock now carries residents on distant walks to supper,
the community garden and their front doors. Physical movement takes over
when any player comes within 55 metres and hands back to the timer at 72.
Local capital shifts still use the hour and weather. Phase 5 saves the
regional routes themselves. Turn a bend, rejoin in another seat or reopen
the host to find the same load, rest, appointment or injury. The host
uses a queue of timed events and a spatial index. Only nearby walkers
need motion sweeps. See [how the clock works](STARFALL_LIVING_WORLD.md#one-host-clock)
and [the four-observer measurements](performance/2026-12-21-living-world.md).
The first dangerous visit is tied to Fern Hollow. Phase 6 lets a player
join that same visit through Mossbell’s bell watch. Protecting the keeper
does not summon an attack or turn the stone road into a combat zone.
The Underways builds on those same habitat counters. The Guild reports
when each trail has an open dungeon and how far anyone has gone.

See [the development log](STARFALL_DEV_LOG.md) for built and tested work.

---

# Historical four-release outline • 18 December 2026

Agreed 18 December 2026 · Godot 4.7.2 · Solo or one host and up to three friends

Starfall is a place where four friends can lead different lives and come home
to the same town. A cook can pack supper, a merchant can arrange a delivery
and two explorers can bring back a story. A player who stays home should
have as much to tell at supper as the person who went underground.

This was the earlier release order. The [earlier roadmap](STARFALL_ROADMAP.md) and
[design book](../ideas.txt) retain their original numbering for reference.
Earlier phases 11–20 describe features, not the four releases below.
Look in [the development log](STARFALL_DEV_LOG.md) for what actually shipped
in source and [the handoff](../HANDOFF.md) for what still needs checking.

## Original starting point

The Godot game already has a 300 × 210 m capital, The Sleeping Stag with
four private rooms, the guild's apple order, shops, the harbour and Artisan
Row. It has six starting looks, inventory and trading, Toma's first friendship,
resident routines, music, a shared clock and weather, local scenery streaming
and separate solo and hosted saves. The Northern Road ends at a broken bridge.
The older desktop downloads predate much of this work.

## 1 · A Living Capital — Alpha

**18 December 2026 · 0.12.0 candidate.** The playable town now runs from
choosing a background through four stories on the lodge tablecloth.
Explore the routes in the [player guide](../room_3d/README.md). The current
scope includes table service, public doors, map pins, personal and group
jobs, a stable, gardens, the hospital and the Observatory Museum. Before
opening the Northern Road, review the controller route with a player and
check a visit on two separate computers. The remaining release order
stands.

**The first evening.** Choose an Adventurer or Citizen background. Find your
room, meet somebody, earn Coin and come back to a person who remembers you.
The choice changes how you begin. A Citizen can join the guild later and an
Adventurer can earn a living without fighting. Keep returning lives intact.

- Make both openings playable with a controller, keyboard and mouse. Give
  each a clear first lead, a useful payoff and room to ignore the suggestion.
- Refine locomotion, animations, doors, seating, collision, camera, legible
  dialogue and inventory. Preserve manual zoom and the town's soundscape.
- Extend the cast beyond Toma. Try Pella and Kit, then Juno's third chair.
  Add jobs, guild contracts, quiet discoveries and small shared events.
  Let friends see public changes while keeping personal conversations private.
- Settle the town's visual style, improve joining and reconnecting, and test
  the same activities at different times of day and in rain.

**Ready when** a new player can find their way unaided and four friends can
spend an evening doing different things, meet up, quit and return to the
right rooms, friendships, possessions and job progress.

## 2 · The Adventure Begins — Adventure Alpha

**The first journey.** Repair the bridge. Walk the Northern Road to Suncrest
past Kip's sheep gate, a safe lane and a stalled cart. Meet Bess by the oven.
A delivery can bring breakfast back to the lodge the following morning.

- Build the countryside in streamed sections. Check the roughly 360 m route
  on foot, at a sprint, in rain and at night. Keep a peaceful route open.
- Introduce creatures and goblins, melee weapons, ranged attacks, spells,
  dodging, blocking, health, stamina, equipment, armour and skill growth.
- Give gatherers, farmers, merchants and escorts useful parts in the same
  job. Remember each contribution and pay it once. Keep the town safe.

**Ready when** a solo player and a split party can make the round trip, choose
different routes and find the same result at breakfast after a host restart.

## 3 · The Way Home — Beta

**The first expedition.** Prove one complete trip to the first Mine floor and
back by cart before building the remaining eight. Open the connecting roads
and settlements as the story needs them.

| Dungeon | Floors | The adventure |
| --- | --- | --- |
| Orchard Mine | 1–3 | Settle Cradleback's runaway carts, conduct a moth choir and cross a flooded town. |
| Root Library | 4–6 | Follow a living road through the forest archive and find a programme that ends at sea. |
| Rain Theatre | 7–9 | Turn the tide wheel, rescue a mechanical show and bring it to Festival Green. |

- Build distinct bosses, puzzles, shortcuts, loot, recipes and collectibles.
  Support revivals, checkpoints, late arrivals and a solo solution to every
  required challenge. Let clues enrich a visit without locking friends out.
- Introduce independent NPC adventuring parties and bring their discoveries
  back to the market. Grow towards level 15 through exploration, professions,
  repeat challenges or a mixture. Let people change jobs freely.

**Ready when** the campaign can be completed solo or in co-op, the final show
changes the capital, and people have reasons to revisit after the finale.

## 4 · A World of Your Own — Starfall 1.0

**A life after the story.** Finish the connected atlas one inhabited route at
a time. Give every place a workplace, people to visit and a reason to return.

| Settlement | Role |
| --- | --- |
| Starfall | Home capital and social centre |
| Suncrest | Farms, grain and food production |
| Mossbell | Woodland settlement |
| Cinderstep | Mining and industry |
| Cairnwatch | Mountain stronghold |
| Crownmere | Restoration and development |
| Tideglass | Coastal trade |
| Driftlight | Island exploration |

- Progress from renting to furnishing and owning homes. Run shops, farms,
  taverns and workshops. Support shared ownership, ledgers, staff and
  permissions that protect other players' rooms, stock and belongings.
- Add Merchant, Farmhand, Scholar, Artisan and Wanderer starts when their
  work is playable. Develop regional supply and demand, mounts, transport,
  festivals, local reputation and lasting relationships.
- Finish balance, accessibility, performance and matching Windows and Mac
  builds. Test real controllers, separate computers and native Mac launch.

**Ready when** the world supports a continuing peaceful life and repeatable
expeditions after the story, with a stable install, upgrade and rejoin path.

## At every release

1. Preserve the previous playable source and local changes before editing.
   Keep private saves and guest identities out of Git and distributed builds.
2. Work in small playable steps. Record decisions, benchmarks and failures.
   Check the game in motion as well as running automated tests.
3. Keep solo and hosted worlds separate. Test old saves, four players, full
   rooms, reconnects, a host restart and private progress in disposable profiles.
4. Review movement and text on a controller and keyboard. Measure streamed
   routes on Low, Medium and High before making the world larger.
5. Give players matching, versioned builds and document the remaining gaps.

Twenty-player communities are a post-launch goal. Prove the four-player
experience on separate machines first. The original story, stylised 3D look
and player-hosted town remain the focus.

### Design references

- [Friendships](STARFALL_NPC_LIVES_AND_FRIENDSHIPS.txt) · [Everyday stories](STARFALL_EVERYDAY_TOWN_STORIES.txt) · [Town secrets](STARFALL_TOWN_SECRETS.txt)
- [Other parties and loot](STARFALL_ADVENTURING_PARTIES_AND_LOOT.txt) · [The Way Home](STARFALL_DUNGEONS/00_START_HERE.txt) · [Levels and skills](STARFALL_DUNGEONS/04_LEVELS_AND_SKILLS.txt)
