# Starfall

Follow the [eight-phase release plan](STARFALL_RELEASE_PLAN.md) for the
current order of work. This roadmap keeps the original feature numbers
so older notes and test results remain easy to find.

## A town to share with friends

Starfall is a cooperative roleplaying game. Today you can explore Town 1
alone or with up to three friends. Wake at The Sleeping Stag, register
at the guild, help Mara, share tea at the harbour or craft goods on
Artisan Row. The
[earlier checkpoint](https://github.com/Rafiur9Rahman/Starfall/tree/4cf2cc29463e2574bcc00a795a0129b2297d2197)
preserves the retired 2D campaign and 2.5D shop.

Longer term, a player could run a café, explore a ruin with friends or
spend an evening fishing. Let players develop skills through what they do
and change direction without starting a new character. Fortune-telling
is retired from the new game direction.

Town 1 is the capital and the place to come home to. Player-owned
businesses are a future goal. Build around the people in town. Give them their
own work, wants, friendships and reasons to seek players out. Remember
who helped, who saw it and who was told privately. A conversation can
change a future visit, a relationship or a physical detail in town.
A lunch invitation, a flower left on a bench and a supper for the late
shift all work as everyday stories without a reading.

## The adventure beyond town

The inspiration from *Sword Art Online* is the feeling of living in a
shared world with friends. Starfall has its own setting, characters and
rules. Keep the everyday life of the capital as important as the journey
into the dungeons.

A first expedition could begin with a request from a neighbour. Friends
meet in the market, prepare supplies, find a route through a dungeon
floor and open a shortcut home. Discoveries give people in town new work,
recipes or reasons to visit. Someone who prefers to cook, trade or spend
time with residents can contribute without joining the expedition.

Build one complete trip before designing many floors. Decide which rewards
belong to a character, which discoveries open a route for the party and
which changes stay with a world. A returning friend should be able to
help a newcomer. This is a design direction for later phases. The current
game supports four people in one saved town while its owner is hosting.

## Roadmap

| Phase | Goal | First playable result |
| --- | --- | --- |
| 6 | Friends in Town 1 | One host and up to three guests can meet in the shop, split up, reunite in the market, sit down and help the baker. Solo play keeps its own save. |
| 7 | Character creation | Pick a look, clothing and a name friends recognise. |
| 8 | Inventory and trading | Collect items, equip them and trade with residents or a consenting friend. Keep a way to earn Coin with an empty wallet. |
| After 8 | Living world and saved co-op | Share a sunset and rain in Town 1. Reopen the same world and rejoin with personal progress intact. |
| 9 | Desktop playtest | Package standalone Windows and Mac ZIPs. Test the same release on separate computers over a trusted network. Tailscale setup is deferred. |
| 10 | Lodge and capital | Start upstairs at The Sleeping Stag, cross the market and follow the Northern Road to the closed bridge. |
| 11 | Origins | The first two are playable in 0.11.0. Adventurers and Citizens start with different supplies and can both help the watch and the late shift. |
| 12A–C | Guild | Join for 1 Coin and help deliver five apples together. Each participant can claim 5 Coin. |
| NPCs and shops | Town life | Toma remembers lunch. Residents follow weather and work routines. The tavern, market shops, tearoom and four Artisan Row workshops are open. |

### Beyond the current build

See [the design notebook](../ideas.txt) for the agreed atlas and phase details.
Future goals include player-run businesses, travel beyond the capital,
a first dungeon with solo solutions, deeper professions and persistent
hosting. Test the existing four-player game on separate computers before
raising the player limit.

Candidate destinations include Whispering Woods, Ironpeak Mountains,
Suncrest Village, Azure Coast, the Old Kingdom, Northern Highlands and
Uncharted Islands. These are ideas for future regions. Expand as each
place gains activities and connections to the people in town.

## Phase 6 decisions

- Keep Godot 4.7.2 and the existing 3D town. Use direct connections on a
  trusted network. Start with four players total, including the host.
- The host runs movement, collision, chairs, the shop door, resident
  routes and market decisions. Each player controls their view and has
  their own Coin and deliveries. Opening the stall benefits everyone.
- Phase 6 parties were temporary. The living world update saves the
  host's town, clock and personal progress together. The owner must
  reopen the world for guests. Keep solo and co-op saves separate.
- Verify late joins, a full town, leaving, joining again, independent
  shop crossings, seats, resident movement and the shared market. Keep
  solo controller and movement checks passing.
- Matchmaking, relay service, public hosting and twenty concurrent players
  are future work. Reassess the network design under real load before
  increasing the cap.

## Scaling the world

Town 1 stays at 300 × 210 m. Each device loads nearby scenery in 32 m
squares. Trees, houses, planting, lamps, stalls and benches share reusable
models. One-off landmarks and attractions are assembled as needed. Keep
the road surface, collision, resident simulation, shared decisions and
map independent of what each player can see. The [development log](STARFALL_DEV_LOG.md)
records the two streaming passes and their measurements.

Before adding a region, test the busiest routes with four players spread
out, review the slowest frames at the shop door and measure process memory
on a lower-spec machine. A larger world will need terrain and collision
loaded ahead of movement. The host will need to keep the areas around
**all** players active, even when they split up. Store changes to unloaded
areas such as an open stall or a player's home independently of their
scenery. Test repeated crossings at maximum speed.

Walking stays at 2.65 m/s. The original run was 4.9 m/s and the new sprint
is 7.35 m/s. The future mount target is 14.7 m/s, three times the original
run. Check the loading margin, turning room and stopping distance before
introducing mounts.
