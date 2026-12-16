# Starfall

## A town to share with friends

Starfall is a cooperative roleplaying game. A player can run a café, meet
the neighbours, explore a ruin with friends or spend an evening fishing.
Players develop skills through what they do and can change direction
without starting a new character. Fortune-telling is retired from the new
game direction. The existing solo prototype and the separate 2D campaign
remain available while we build the new game.

Town 1 is the capital and the place to come home to. The current shop
can become the first property players furnish and turn into a business.
Build around the twelve moving residents, Mara and Toma. Give them their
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
| On hold | Neighbours | Meet all fourteen residents, build individual relationships and see them make plans with one another. Start with Toma's lunch and the florist's bench. |
| 10 | Property and businesses | Furnish the shop, choose a trade and serve real customers. |
| 11 | Beyond the capital | Add one connected region with a reason to go there and a reason to return. |
| 12 | First dungeon | Explore an abandoned mine, uncover hidden passages, solve cooperative environmental puzzles and bring discoveries home. Include solo solutions. |
| 13 | Professions | Grow produce, fish, cook, mine, craft, trade and care for animals. Let professions supply one another. |
| 14 | Persistent worlds | Test dedicated hosting, persistent characters, shared neighbourhoods and multiple groups. Aim for up to twenty players per world after measuring performance and save reliability. |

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
  reopen the world for guests. Keep solo and 2D saves separate.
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
