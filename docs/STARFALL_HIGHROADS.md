# Highroads · Phase 4

**0.16.1 · Godot 4.7.2 · 1–4 players**

Start in Starfall. **Stone is safe from combat.** A narrow dirt path with a
danger sign leads to a defended clearing. You can reach every settlement
without crossing one. Pack food for a long trip. Hunger still affects your
sprint and time keeps passing in town.

## Find the road

Press **View / M**. From town, one **LB / −** shows the Suncrest route.
A second opens the whole kingdom. **Up / Down** selects a row. **Right**
moves from the eight towns to the eight danger trails, then to the eight
rest stops. **Left** pages back. **Y** finds you and returns the list to
Towns. Press **A / Enter** or click the map to mark your destination.
Choose again to change your mind, then close with **B / Esc**.
Pins draw a course and never move the player. Green
bench marks are places to rest. The two high passes have mountain lookouts.
Pick fruit with **A / E** at the other six roadside stops.

For a short trip, go west through Willowbank to **Mossbell**. Try the bell
landing at dusk. For a coastal loop, head south through **Larkspur Gardens**
to **South Quay**, take the lamp-lit crossing to **Driftlight**, walk the
islands to **Tideglass**, then head west towards the capital. Stay on the
causeways above the water.

Starfall has working shops and lodgings. **Suncrest** has Bess, an orchard,
a market and a working flour delivery. Mossbell, Cinderstep, Cairnwatch,
Crownmere, Tideglass and Driftlight have walkable streets, housing, markets,
landmarks and seats. Their shop interiors, services and resident routines
are still to come. You can keep walking through them.

## North Bridge to Suncrest

Head past the guild and follow the teal banners. The blue lamp at North
Bridge marks the start. Read the notice to pin **Suncrest Oven**, or simply
walk across. Distances follow the stone through Cart Lane and include hills.

| Distance | What you will see |
| ---: | --- |
| 70 m | Sheep Gate. The left dirt path beyond the gate leads to Bellhorn Glade. |
| 155 m | Stay on stone at the fork. Quiet Bank goes left by the pond. Cart Lane goes right. |
| 174 m | A parked wagon on Cart Lane. The dirt turn beyond it heads east to Ember Camp. |
| 250 m | The two paved lanes rejoin at the watering trough. |
| 427 m | Pine Rest. The valley opens into the foothills. |
| 593 m | Bluebell Hollow, low between the ridges. |
| 800 m | Beacon Rise. Look ahead for the junction. |
| 972 m | Three Ways. West for Cinderstep, east for Crownmere, straight ahead for Suncrest. |
| 1,080 m | Bess at the village oven. Continue north to see the mill. |

Bess can give you a sack of flour. It takes no Item Box space. Bring it
to reception at The Sleeping Stag for **1 Gold** once per character.

## The other ten roads

Lengths are measured along each stone road and rounded to the nearest
metre. In Starfall and the Suncrest valley the measurements start or end
at the district boundary. Allow extra time to reach the centre. In the six
outlying settlements the roads run right to the square.

| Road | Between | Length | Stop | Signed dirt trail |
| --- | --- | ---: | --- | --- |
| Bellwood Way | Starfall west ↔ Mossbell | 667 m | Bellwood Rest | Fern Hollow |
| Forest Pass | Mossbell ↔ Cinderstep | 1,387 m | Foxglove Bend | Coal Stockade |
| Copper Ascent | Cinderstep ↔ Cairnwatch | 1,271 m | Copper Lookout | Rimebell Ring |
| The High Pass | Cairnwatch ↔ Crownmere | 1,054 m | Snowcap Rest | Red Flint Hold |
| The Old Road | Crownmere ↔ Tideglass | 1,198 m | Reedwater | Sunreed Hollow |
| Pier Walk | Tideglass ↔ Starfall east | 764 m | Pier Orchard | Ashwood Camp |
| Foundry Trail | Cinderstep ↔ Suncrest west | 810 m | Copperbend | — |
| Kingsway | Suncrest east ↔ Crownmere | 765 m | Kingsway Grove | — |
| Lantern Causeway | South Quay ↔ Driftlight | 674 m | — | — |
| Island Steps | Driftlight ↔ Tideglass | 637 m | — | — |

## When you leave the road

The green-edged paths lead to Bellhorn herds. Stand clear of the ring of
gold flowers to watch them graze. Orange trails lead to goblin camps.
Each area has three inhabitants who can patrol, eat or rest without a
quest. Approach on foot. A warning and a safe stretch of trail give you
time to [equip a weapon](STARFALL_COMBAT_PLAYTEST.md). Field gear is
borrowed and returns when you leave.

Use **X / F** to take a Moonbell or an Ember badge. The first player to
take a find owns it. If your Item Box is full, it stays on the ground.
A market counter pays **19 Copper** per flower and **34 Copper** per badge.
Losing all Poise returns you to the verge with your belongings. Leaving
a site alone gives depleted groups time to recover.

## Play with friends

Use the same build on every machine. **Protocol 34** supports a host and
three guests. Each player can follow a different road. One visitor keeps
a clearing active. The host tracks faraway groups by elapsed world time
and owns the results of hits, drops and recovery.

Both desktop builds and the project use the regular Starfall profile.
[Back up the complete profile](../HANDOFF.md#saves-and-multiplayer)
before switching versions. Version 24 solo and version 23 hosted saves
keep existing gear, balances and progress. An old save near the mill
moves with the village. Earlier herds and camps keep their health, patrol
progress and finds. A player saved in danger resumes on a safe approach.

## Repeat the checks

Use a fresh checkout with Godot 4.7.2 and a temporary profile for every
manual run. The [Astra commands](../tools/astra/README.md) provide their
own isolation. Close a test session before starting another network test.

```sh
node tools/astra/check.mjs highroads
node tools/astra/check.mjs suncrest
node tools/astra/check.mjs wild
node room_3d/party_check.mjs --suncrest
node room_3d/party_check.mjs --wild
```

Run the longer checks from a fresh PowerShell window in the project root.
The example uses the desktop Godot console binary. The temporary path is
printed so that captures and logs can be found afterwards.

```powershell
$engine = Join-Path $HOME 'Desktop/Godot_v4.7.2-stable_win64_console.exe'
$test = Join-Path ([IO.Path]::GetTempPath()) ('StarfallChecks-' + [guid]::NewGuid().ToString('N'))
$env:APPDATA = $env:LOCALAPPDATA = (New-Item -ItemType Directory -Path $test).FullName
Write-Output $test
& $engine --headless --import
& $engine --headless --fixed-fps 60 --scene res://room_3d/highroad_check.tscn -- --stress
& $engine --headless --fixed-fps 60 --scene res://room_3d/highroad_check.tscn -- --tour
& $engine --headless --fixed-fps 60 --scene res://room_3d/highroad_check.tscn -- --ride
```

- `--stress` routes 900 random wilderness positions to Three Ways. The
  normal sweep also checks the centre and both shoulders of each road.
- `--tour` follows the roads with left-stick and sprint inputs. It starts
  two separate trips, replenishes food between legs and checks the height
  of the player's feet and whether a fight starts during travel.
- `--ride` follows the same itineraries with a bonded horse and checks
  summoning, mounting, rider clearance, dismounting and recall.
- For a continuous rendered sprint, use the same disposable environment
  with `--scene res://room_3d/highroad_reel_check.tscn --fixed-fps 60 --resolution 1280x720 --write-movie "$test/run.avi" -- --capture --suncrest`.
  Omit `--suncrest` for a tour with staged starting positions, time and
  weather. Keep movie outputs outside the project.
- Terrain, paving and the paper atlas are baked. If the shared survey or
  grove placements change, run `--headless --scene res://tools/starfall/bake_kingdom.tscn`
  from the checkout and check the changed resources together. See the
  [file map](../room_3d/README.md) and [timings](performance/2026-12-21-highroads.md).
