# The first morning in Oak

**0.23.1 · private Windows x64 playtest · 28 December 2026**

Start in the Sleeping Stag and choose where to spend the day. You can
leave with the key, stay for a roll, walk to the lighthouse or visit a
mine. There is no new chapter quest. The [Welcome film](STARFALL_OPENING.md)
loops as before. The explanation about the optional story is in the welcome.
[Living World](STARFALL_LIVING_WORLD.md) residents keep their own plans.

## A short playtest

1. Extract the whole ZIP to a new folder. Read **START HERE.txt** and
   run **Starfall.exe** beside **Starfall.pck**. This build saves in
   `%APPDATA%\Godot\app_userdata\Starfall Oak and Road playtest`.
   Keep that folder for Continue. Leave other Starfall profiles in place.
2. Try **New Game → Review character → Back**. Your draft should still
   be there. Choose **Confirm & start** to make the slot. Check for
   **07:00**, **5 Gold**, Manual orbit and a key already in your pocket.
   Try **Esc**, **F2** and **Start**. Back should resume the same visit.
3. **A / E** opens your door. Go downstairs, say hello, choose
   **Return key**, try Back and confirm at reception. The bedroom locks.
   Luggage stays accessible. Sit at the table and use **X / F**. Order
   the roll between 07:00 and 11:00. Watch three bites, wait another
   ten seconds and order again or press **A / E** to stand.
4. **Y / I → Whistle → Mark Orchard Stables**. Go out through the
   market door, head west past Windmill Farm and approach any of the four
   horses. Preview, back out, compare, confirm. This free choice belongs to
   the new solo slot. The bond is permanent. You can do this before meeting
   Nell or checking out. Try a second whistle call after Continue.
5. **A / E** mounts and dismounts. **B / Shift** gallops. Your horse
   follows on foot. Use **D-pad Left / H** to summon or send it back.
   **View / M** opens the map. Zoom out twice with LB or the wheel.
   Mark Tideglass with **A / Enter** and follow the road east.
6. Dismount at Lighthouse Square. Keep a long route pinned. Open the map
   and press **R3 / F** to compare food and fruit. Inspect a price,
   then press Back. Only choosing a destination changes the route.
   Try again, mark Food and look for a striped canopy, bowl and lamp
   west of the tower. Corin still sells bags at the adjoining counter.
7. On a second trip mark **Bellhorn Glade**. Follow the road on foot,
   enter the habitat and check the sword in **Item Box**. **D-pad Up / 1**
   draws or toggles the shield, **left stick press / C** stows. The existing
   training kit remains available. Clear three field encounters to open
   Orchard Mine. Try leaving to the main menu underground and continuing.

## Food on the road

One Silver is ten Copper. These meals are available in rain, without
a room, a Guild membership or an active delivery. Fullness gains are
percentage points, capped at 100. The regional counter serves the night
parcel immediately. To carry food instead, pack the catalogue fruit loaf
at any of the eight stops for 2 Silver 6 Copper (+46). At the Stag use
the serving end of the table to pack a loaf.

| Town | Look for | 06:00–20:00 | 20:00–06:00 | 1 Silver adds |
| --- | --- | --- | --- | ---: |
| Starfall | Sleeping Stag table | Barley & leek soup | Barley & leek soup | 48 |
| Suncrest | Existing village oven | Golden oatcake | Seeded roll | 38 |
| Mossbell | Bell Landing | Mushroom broth | Hazelnut pasty | 40 |
| Cinderstep | Forge Kitchen | Hearth beans | Pepper pasty | 42 |
| Cairnwatch | Beacon Hearth | High pass stew | Barley parcel | 44 |
| Crownmere | Arch Kitchen | Leek tart | Herb pie | 40 |
| Tideglass | Lighthouse Kitchen | Harbour chowder | Smoked fish bun | 44 |
| Driftlight | Star Pier | Citrus rice | Lime rice wrap | 40 |

**With no Coin**, Food looks for a reachable harvest first. Try Pier
Orchard. A traveller with a full Item Box can eat from a laden tree.
If a harvest is on cooldown, try another or use a carried snack. The
honey biscuit restores 27. Guild supper keeps its own serving conditions.

Walking uses 5 points per real minute. Sprinting costs 6.25 until the
25% limit. Riding uses 2.5 even while galloping. The zero-fullness grace
period still counts elapsed seconds. Brief suggestions at 30%, 25% and
15% can appear with a route active. The map checks road distance on request.
A reminder can point to a nearby counter by straight-line distance. Use
the map for the route and exact location.

## Persistence and interruptions

* A fresh solo save is an Adventurer from the confirmation screen. Your
  appearance and camera choice belong to the slot. The starting sword,
  whistle and key use no Item Box space. Cinderbell cannot be sold or
  passed to a friend. Normal safe areas still prevent attacks.
* The hosted register and older saves keep their existing choices.
  Older and hosted characters still pay 8 Gold for a horse and retain
  their paid bonds. A room key left on a bedroom desk in those saves is
  still picked up there.
* Returning a key preserves the included breakfast for that morning.
  The last roll day and checkout day are independent. Joining the queue
  during breakfast reserves the day, even if the server arrives just after
  11. Rebooking and reloading do not reset a finished roll.
* At a chair the server brings a plate. The same 2.5-second clock drives
  the gesture, diminishing portion and progress bar. Standing or leaving
  before the last bite cancels the order. The host rechecks the seat,
  serving right, fullness and purse before applying a single receipt.
  Interrupted orders do not persist. A finished meal persists. Sit as
  long as you like, then explicitly stand or order again. Carried snacks
  and street portions are immediate.
* Use matching protocol 42 builds for co-op. Keep each player’s private
  key and the host’s save to rejoin. Time stops when the world closes.
  A hosted pause menu leaves others playing. The solo pause stops time.
  Story 31 and hosted 30 can upgrade earlier saves. Keep original backups
  as older builds cannot understand the newer records.

## Verification

Run the [portable checks](../tools/astra/README.md#oak-and-road-checks)
in a Godot 4.7.2 checkout. They use temporary profiles. The controller
drivers inject Godot events. To repeat the extra approaches on Linux, run
this from the imported project root, with a new directory for each route.

```sh
for mode in --walk --sprint; do
    dir=$(mktemp -d "/tmp/StarfallChecks-road-XXXXXX") || exit 1
    HOME="$dir" XDG_DATA_HOME="$dir/data" XDG_CONFIG_HOME="$dir/config" \
        XDG_CACHE_HOME="$dir/cache" godot --headless --path . --fixed-fps 60 \
        --script res://tools/starfall/controller_oak.gd --quit-after 48000 -- "$mode" || exit 1
done
```

Expect `CONTROLLER START failures: 0` and no script or engine errors.
For a longer walk try `node tools/astra/check.mjs outing`. It checks both low-food prompts and compares fruit and chowder on the map while keeping the Sleeping Stag pinned. For the meal and ride, use `node tools/astra/check.mjs breakfast` and
`node tools/astra/check.mjs oak` so a second launch verifies the save.
For an extra sword pass, use `--script res://tools/starfall/controller_bellhorn.gd`
in place of the Oak driver. Start once, then use `-- --resume` in the
same temporary profile for the return hoist. This visit draws and stows
the sword in Bellhorn Glade before switching to the staff. The regular
mine test takes the staff directly. The optional `--pictures` switch
also captures the sword, the gallery and the second landing.
Graphical checks require a display. Use `--pictures` on the opening,
breakfast and ride drivers for the menu, plate and road captures.
Do not point them at a regular profile.

## Private build

Use a clean checkout, the matching 4.7.2 template archive, Python 3,
Node 22+ and a graphical display for the film. Give the tool a fresh
directory outside the checkout. Keep its unsigned output private.

```sh
python3 -B tools/starfall/build_playtest.py --oak --film --party \
  --godot /path/to/godot --templates /path/to/templates.tpz --output ../oak-review
```

This checks the extracted game data, including four local ENet peers.
On Linux the Windows PE is inspected and its PCK is exercised by Linux
Godot. Native Windows startup, controller feel, sound, performance and
real network play still need PC review.
