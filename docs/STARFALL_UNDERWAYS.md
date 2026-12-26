# The Underways

**Starfall 0.20.0 · Phase 7 local preview · Godot 4.7.2**

Leave the capital, open Orchard Mine and come back with something you
can sell. This trip is available to a Citizen or an Adventurer, alone
or with up to three friends. You can still travel on the stone roads
and work for the Guild without ever going underground.

## Start a trip

On the development PC, open `build/Underways-0.20.0/Windows/Starfall.exe`.
The offline **Underways guide.html** in the parent folder has an 89-second
tour, the 4-minute 31-second controller run, photos of the eight entrances
and a guide to each keeper attack. The films contain gameplay audio.
The short version trims repeated attacks and travel. The full run joins
two launches of the same saved character.

Friends need the Windows x64 or macOS Universal ZIP, extracted in full.
Open **START HERE.txt**. The player packages use **Starfall Underways
playtest**. Leave your earlier profiles in place. F5 on the development
branch still uses normal saves. Before testing an upgrade from source,
back up the entire profile, including the co-op guest identity.

1. At the Sleeping Stag take the brass key, open the door, walk down and
   check out. Open the road map with **View / M**. Pin **Bellhorn Glade**,
   close the map and follow the dots north. Leave the stone road to the west.
2. Pick your free field kit at the verge. Use D-pad down or **3** for the
   staff. Step into the flower ring and face a Bellhorn. Hold **RT / left
   mouse** and release. The third local monster defeat opens the arch. You
   can leave between fights. Deaths in a different clearing count there.
3. Near the trail, walk up to the new arch on foot and use **A / E**.
   Check the floor plan. The lift directly behind you is your way home.
   Two side passages leave the main hall. Pick either one, defeat its
   sentry and ring the bell. A friend can do the other wing.
4. Meet at the north gate. Each friend should be **standing in the vault
   when the keeper falls** to earn a personal find. Keeping your distance
   works with the bow or staff. With a shield, face the keeper and hold
   **LT / right mouse**. If you fall, you recover at the landing.
5. Open the chest to the left for your share. Take the centre arch down
   to the new floor or the right lift back to daylight. On a deeper
   landing, the short lift to your left returns to the previous floor.
   The arch outside always takes you to the deepest unlocked floor.

### Read each attack

| First seen | Warning | Safe move |
| --- | --- | --- |
| Floor 1 | A circle on the floor | Leave the striped disc. |
| Floor 2 | Two intersecting lanes | Sidestep diagonally clear of both lanes. |
| Floor 3 | A ring with a clear eye | Stay in the centre or move past the outer edge. |

The cycle repeats every three floors. The stripes and the hit test use
the same dimensions. Reduced motion retains the shape and timing.
An early win from range can finish a fight before the first warning.

## Eight local histories

| Guild branch | Clearing | Entrance | Landmark |
| --- | --- | --- | --- |
| Starfall | Bellhorn Glade | Orchard Mine | Crystal carts |
| Suncrest | Ember Camp | The Copper Works | Copper pumps |
| Mossbell | Fern Hollow | Root Archive | Shelves of books |
| Cinderstep | Coal Stockade | The Coal Choir | Organ pipes |
| Cairnwatch | Rimebell Ring | Winterglass | Snowflakes |
| Crownmere | Red Flint Hold | The Split Crown | Twin towers |
| Tideglass | Sunreed Hollow | Salt Lanterns | Hanging lights |
| Driftlight | Ashwood Camp | The Drowned Stage | A keyboard and musical note |

The signs outside each Guild show local activity. At the capital board,
**Y / G** opens the regional desk. From Requests go left once with
**LB / Page Up** for Underways. The first report normally covers this
town. A waiting claim takes priority. Select a report and use **X / M**
to mark its trail or entrance. A clue describes the landmark before the
shaft opens. Later reports identify the remaining sentry, unlit bell or
open gate.

### Make room later

You can recover an unclaimed find at a cleared vault chest or **any**
Guild counter without membership. Take what fits. If the Item Box is
full, make space and return. Other players cannot take your share.
Membership lets you sell the finds at the Monster desk.

| Find | Sale |
| --- | ---: |
| Glowcap | 29 Copper |
| Bell brass | 42 Copper |
| Moth silk | 53 Copper |

The Guild card, regional deliveries, escorts, gathering trails, butcher
and ranks from [the Guild preview](STARFALL_GUILD.md) still work.

### Crews that travel without you

Senna leads Second Bell, Isha leads the Brass Ducks and Nessa leads
Low Tide. They rotate through one expedition at a time. The first party
sets out three minutes after the first opening on the running world
clock. The next starts five minutes after the previous party reports.
Sleeping can advance the clock. Closing the host stops it.

A crew targets one gallery or the vault. If a player is on that floor
at the encounter, the crew stands watch. Look on the map for the
captain and talk to them. If the floor is empty, the crew can clear
a room, light a bell or retreat. A successful fight lets them sell
their loot. They keep their proceeds and fund one bowl of stew per
Guild member at the local branch until midnight. Look under Requests.

## Host a world

Use the same 0.20.0 package on each device. One person hosts and up to
three join at the host's reachable address. Keep using the original
host and guest identities. The host owns the world and each character
keeps their own share. You can explore different shafts, stay in town
or split the two bells. Leaving the party does not transfer your items
to a new player in that seat.

When you exit underground, Continue or Rejoin puts you on that floor's
safe landing. The host remembers cleared galleries and defeated keepers.
Leaving a shaft for daylight and entering it again takes you to the
current deepest floor, which another party may have opened.

## Simulation and limits

The map has **eight persistent shafts**, each capped at **4,096 floors**.
Each uses a common two-gallery structure. A world seed and an address
determine its layout, facing, details and reward. The 32,768 addresses
use those rules repeatedly. Health scales through floor nine so the
free kits stay viable deeper down.
The optional nine-floor Way Home story and Phase 8 remain outside this pass.

Only the deepest unfinished floor of each site needs a persistent set
of enemy health and bell bits. Earlier floors are rebuilt as cleared.
The host runs combat where players are present. The three crews advance
by deadlines when nobody is watching. This keeps the save and simulation
cost independent of the number of completed floors. Each machine builds
the scenery for its own camera.

Story 28, hosted 27 and protocol 39 travel together. Legacy saves reuse
their local habitat tolls. The save reader rejects malformed worlds and
impossible personal claims. Use matching builds and preserve backups.
The Windows player is unsigned. The Mac application is ad hoc signed
without notarization. Native macOS and independent computers with real
network delay still need player testing.

[Implementation map](../room_3d/README.md#underways-file-map) ·
[Repeatable checks](../tools/astra/README.md#underways-checks) ·
[Development log](STARFALL_DEV_LOG.md) ·
[Release plan](STARFALL_RELEASE_PLAN.md)
