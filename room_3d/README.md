# Starfall 3D • Town 1

Double-click **Play FULL 3D Room.cmd** in the project folder. Alternatively, open `room_3d/room.tscn` in Godot 4.7.2 and press **F6**. The room builds at runtime. Use the separate game window for unrestricted mouse movement and fullscreen. F5 and Project Manager Run still open the 2D game.

## Town 1 through the day

Fresh worlds start at 17:00. Take the bridge just south of Central Square, look west along the river and tilt the camera up a little. Sunset comes about a minute after starting. Wait for the lanterns, then head back towards the bakery. The first shower builds from 20:00 and clears after 22:00. Further forecasts vary by world. A whole day lasts 24 real minutes. The clock beside your Coin shows the current day, local town time and weather.

The host sets the time for everyone, even from inside Market House. The sky, river, lights, wet paving, shop windows and mantel clock follow it. Reduced Motion stops moving rain and water while retaining the lighting changes. Each player still chooses their own view distance.

## Phase 8 · Backpack and trading

Press **Y** on a controller or **I** on a keyboard while standing to open your bag. Near Mara or Toma the same button opens their counter. **LB / RB** switches tabs. Use the D-pad or arrow keys to browse, then **A / Enter** to select an item and again on the action to confirm. You can also click the item and action. **B / Esc** closes the panel or cancels a trade.

For your first sale, leave Market House, walk to the sparkling apple basket just east of the door and press **A / E**. Go to Mara under the striped awning, open her counter and choose **Sell**. Both traders buy all seven goods. You can gather before the permit quest and with an empty wallet.

| Item | Where to get it | Sell for |
| --- | --- | --- |
| Orchard apple | East of the shop door or Windmill Farm | 1 Coin |
| Lavender | West flower stall or Festival Green | 2 Coin |
| Sea shell | Riverside Walk or Starfall Harbour | 2 Coin |
| Honey biscuit | Mara, 2 Coin | 1 Coin |
| Pocket journal | Toma, 4 Coin | 2 Coin |
| Sunflower pin | Mara, 5 Coin | 3 Coin |
| Courier bag | Toma, 8 Coin | 5 Coin |

- Each player can gather one of each kind every 20 seconds. A sparkle marks a ready basket. Each stack holds 99. The delivery slot reserves Toma’s honey roll for his quest.
- Choose **My bag → Sunflower pin** or **Courier bag → Equip accessory** to wear one with any free outfit. The worn copy is protected until you take it off. Accessories are cosmetic. The biscuit and journal are trade goods.
- In co-op, stand within 4 m of a friend on the same side of the door. Choose **Friends**, select them and wait for them to accept. Each side can offer one stack, Coin or both. Use left and right on each row to change it. Gifts also require both confirmations. An edit clears both approvals. Either player can cancel. Invitations expire after 30 seconds and open trades after two minutes of inactivity.
- **Solo** keeps your bag and worn item in the same checkpoint as Coin. Older saves retain their wallet, permit, deliveries and location. **Co-op** keeps each player's goods and Coin in the host's world, including the results of confirmed trades. Unfinished offers cancel on disconnect. All players need the same build with party protocol 4.

## Phase 7 · Choose a character

Open **Character** just above **Play solo**. On a controller, press **Up** then **A**. Choose Wayfarer, Tidekeeper, Ember, Briar, Skylark or Nightfall and select **Save character**. Nightfall is the starting look if you have no profile.

- **Customise** lets you mix all eight outfits, including the hoodie and plate armour, with eight hair or hood choices, ten hair colours, eight skin tones and ten fabric dyes. The hood covers your face and hair. Clothing is cosmetic and keeps the same collision shape, speed and seating.
- Use the D-pad or arrow keys to move. Press **A** or **Enter** to choose and left or right to cycle a row. Click **Name** to type or use the controller letter pad. A chosen name stays in place when you change presets.
- Drag the model or use the right stick to turn. **LB** and **RB** turn in steps. Click **Pose** or press **X** to see idle, walk and run. **B** or **Esc** goes back one screen. Backing out of Starting looks discards the draft.
- One character lives in `user://starfall_character.cfg` per local user profile. Save before choosing solo, host or join. Return to the main menu to change it again. All windows under the same Windows account share that file. Solo saves, view distance, wallets and character choices are separate.

## Phase 6 · Play with friends

Use the same version of the game on each computer. The game uses direct IPv4 on a trusted private network. Anyone who can reach the game port can join an available place with a new profile. The player key protects returning saves. There is no guest list, password or built-in traffic encryption. Keep the game port off the public internet.

1. Choose **Host a game** or **Continue hosting** on the same PC. You are P1. The town has room for three guests.
2. Press **F2** or the controller **Start** button to see your address. Share the IPv4 address of your Wi-Fi or wired connection with your friends. More than one address can appear if you have several network adapters. The game uses UDP port 24736.
3. Friends choose **Join a game**, enter that address and select **Connect**. Use the D-pad and A for the number pad. To try it on one computer, launch the game again and use `127.0.0.1` in the second window.
4. Press **F2** or **Start** to resume or leave. The world keeps moving while the menu is open. **Save and stop hosting** closes the visit for everyone and pauses the clock.
5. The next time the owner hosts, choose **Rejoin last host**. Use **Other host** to edit the address if it changed. The game remembers the last successful address. There is no automatic host migration or always-on server.

For friends in different homes, an optional private network such as [Tailscale](https://tailscale.com/docs/features/sharing) must already be set up on each PC. Restrict invited access to the game port. Share the host's Tailscale IPv4 address with the group. F2 lists it when Godot detects a Tailscale adapter. Starfall does not install or configure network software.

Friends keep their chosen clothes. Name tags and minimap markers identify P1 in gold, P2 in mint, P3 in berry and P4 in blue. Players can pass one another in doorways. One person at a time can claim a chair or bench. You can split up between Market House and the street or explore together. The host keeps the twelve residents moving while anyone is outdoors.

The group helps Mara replace a washed-out permit. One person can start it, another can gather evidence or pay for a copy, and anyone can return to open the stall. Coin, the free-help discount and honey-roll deliveries are personal. New arrivals inherit the town's progress.

**Where progress lives.** The host keeps one co-op world in `user://starfall_coop.json` with a previous `.bak` checkpoint. It saves every 15 seconds, shortly after in-game changes, on disconnect and when hosting ends. It includes the clock, forecast, shared permit and each player's progress, inventory, equipment, Coin, gather cooldowns and safe return position. A seated player returns standing. Doors, seats, conversations and resident animations reset when the world reopens. Pre-update co-op sessions had no saved data to recover.

Each guest's local `user://starfall_visitor.key` identifies them across visits and name changes. Keep this private and back it up securely before moving PCs. Losing the key creates a new visitor. Two guests using the same key cannot join together. Starting a world on another PC gives it its own separate save. **Play solo** and the 2D campaign use separate saves.

## Playing

Open **Settings → View distance** at the main menu or press **F2** or controller **Start** during play. Choose Low (64 m), Medium (104 m, default) or High (220 m). Each player can choose independently. The device remembers the choice in `user://starfall_view.cfg` across solo and multiplayer visits. When you raise the distance outdoors, the previous view stays in place until the outer scenery is ready.

Follow the compass to the shop door behind the starting rug. Press **A** on a controller or **E** on the keyboard to open it. The view turns towards the door. Push the left stick forward or press **W** to walk through. You can also press interact again or step away to close it. A short fade covers the change of scale between the shop and street. Your chosen zoom and tilt carry across.

When you step outside, the view opens down the street. Keep holding forward to walk straight out. Let go and push forward again to follow the new view. Buildings, trees and stalls stay solid even when they hide you. Move the **right stick** or mouse to look around them. Click **R3** to face along your character's heading or press **Home** to restore the street view.

Talk to Mara under the red bakery awning and follow the compass to the next errand. Toma works by the fountain in Central Square. The notice board stands between the bakery and his green shop. The promenade runs behind the inn. To come home, approach the purple storefront (Market House in co-op, Oracle Inc. in solo), open the door and walk through.

## Exploring Town 1

The bottom-left minimap covers 20 m in each direction and keeps north at the top. The mint arrow is your heading, the translucent cone is the camera view, the house is Oracle Inc. and the gold diamond is the current errand. Distant markers stay on the rim. The map hides inside the shop and during conversations.

* For a round trip, walk straight out of the shop to the river. Turn left along the promenade and cross Market Bridge. Take the road to the right at Festival Green, then return on Willow Bridge. Follow the market street back to the purple shop.
* Turn west from the shop to reach Willow Lane and Windmill Farm. Walk north through the gap beside the notice board for the Observatory. Past Central Square, the road east leads to Artisan Row.
* Across the river, Willowbank lies to the west. The road east from Market Bridge follows the waterfront to Starfall Harbour.

The town covers 300 × 210 m, including the river. Phase 5B adds nine usable benches. Approach from the open side and press **A** or **E** to sit or stand.

* At Festival Green, follow the flags around the big top to the pony carousel and prize booth. Two benches face the tent. Reduced Motion stops the carousel.
* On Artisan Row, the painters and potters have stalls across from the gramophone and star mosaic. Two benches face the music circle.
* At Windmill Farm, the orchard lies south of the lane. Find the bench among the fruit trees and head west for the pumpkins and wheat. In Willowbank, follow the picket fences to the willow grove.
* At Starfall Harbour, look for the sailboat sign at Tide & Tea. There are two terrace seats and a third bench looking over the boats toward the opposite bank.

The new buildings are exteriors. The café, stalls and carousel are scenery. The original six walkers still use the central routes. The piers and sailing boats are beyond the harbour rail. Mara, Toma and the bread stall still handle the playable permit and trade interactions.

## Meeting the district residents

Phase 5C adds six named residents. Look for their names when you get close. Each has a different loop, with 22 activity stops between them.

| Resident | Where to look | What to watch for |
| --- | --- | --- |
| Juno | Tide & Tea at Starfall Harbour | Carries a mint teapot between the counter and parasols and pours a cup |
| Kit | Artisan Row | Walks between the paintings, pottery and music circle, mixing colours on a palette |
| Bram | Windmill Farm | Takes a basket from the orchard to the fruit stall and checks an apple |
| Zella | Festival Green | Circles the tent, stopping to play the drum near the entrances, stalls and carousel |
| Otis | Willowbank | Walks a duck from the cottages to the river, stopping to give it a cuddle |
| Lyra | Observatory | Scans the sky with a brass telescope from four places around the dome |

Their routines run while anyone is outside. They pause when everyone is in the shop and start fresh when you relaunch. The world clock continues indoors. The six new neighbours have visual activities only, with no dialogue or purchases yet. Reduced Motion keeps the work poses still.

## Controls

| Control | What it does |
| --- | --- |
| Left stick, WASD or arrows | Move relative to the camera |
| Hold B or Shift while moving | Run at 7.35 m/s. Release to walk at 2.65 m/s |
| Right stick or mouse | Turn and tilt the camera |
| LB / RB | Zoom out / in. Tap for one step or hold for continuous zoom |
| R3 (click the right stick) | Centre behind the character and restore the usual tilt. Keep the selected zoom |
| Wheel or + and − | Zoom from a close view (2.4 m) to an overview (22 m) |
| A, E, Enter or Space | Use the door, talk, inspect a stall or board, sit down or stand up |
| Click, 1–3, or arrows and Enter | Pick a dialogue option |
| Esc during dialogue | Leave without choosing |
| Esc and click | Release the cursor, then click in the room to resume mouse look |
| Q and R, Page Up and Page Down | Turn and tilt without a mouse |
| 0, Home or middle click | Restore the starting angle and distance (13 m) |
| F1 | Show or hide controls |
| F2 or controller Start | Game menu and host address |
| F11 or Alt+Enter | Toggle fullscreen |

The two lounge chairs, both desk chairs and the blue window bench are usable. Approach the street benches from the front. Mouse look and zoom work while seated. Stand up onto the nearest clear floor in front of the seat or beside it.

## The baker’s permit in solo

The wallet starts at 5 Coin. A reading earns 1 Coin. Offer it for free and Mara will remember you when setting the price of her honey rolls. Toma can certify a copy for 2 Coin. The witness list on the board lets him file for free, even if the original was turned down. Return to Mara to open the stall across the street. Buy a roll there or from Mara and take it to Toma for 3 Coin. Only one roll can be carried at a time.

In solo play, Mara and Toma have authored conversations and the other shops are exteriors. Twelve neighbours walk the town. They can step aside when you approach or overtake, or wait for you to cross. If both sides are blocked, leave them space to move again.

The 2D campaign stays separate. The demo autosaves after choices and door crossings to `user://starfall_market.json` with the previous checkpoint in `.bak`. It resumes at the entrance on the last side visited. On Windows the files live under `%APPDATA%\Godot\app_userdata\Oracle Inc`. For a fresh playthrough with the previous one preserved, close the game and move both files to a separate backup folder.

## Development notes

- `character_look.gd` holds the indexed catalogue, defaults, validation and local save. The orders are part of the save format and the network protocol. Append new options or migrate existing indices. `character_creator.gd` owns the draft. `character_stage.gd` renders six static portraits and a rotating model with the same `character_head.gd` and `character_outfit.gd` as gameplay. Only the visual model changes when saving.
- Party protocol 4 validates the name and catalogue indices on entry. `visitor_key.gd` signs a fresh challenge on the guest PC. `party_progress.gd` matches the public key fingerprint to a record. `party_save.gd` validates and writes one checkpoint for all players. Only the host reads the co-op file. The 30 Hz movement packets carry no outfit or weather data.

- `traveller.gd` sets acceleration, braking, turn rate and the player's collision radius. `TURN_LEAD_SECONDS` controls how far ahead the character looks along a turn. Seat approaches use short waypoints. Standing up checks the floor around the seat with the player's collision shape.
- `passage.gd` handles the two door panels, blocked opening and crossing. On exit, `room.gd` sets `EXIT_YAW` once during the transition. The previous movement direction carries across until you release the stick, steer or turn the camera.
- `orbit.gd` handles stick response, mouse sensitivity, tilt and zoom. Beyond `START_DISTANCE` the camera tilts down gradually to reveal more floor. Indoor walls and attached shelves cut away while their physical boundaries remain active. Dialogue uses a separate close-up.
- Outdoor scenery uses the original opaque materials and normal depth testing. The orbit never changes materials, distance or tilt to clear an obstacle. Names appear by distance from the player so zooming out keeps nearby labels visible.
- `oracle_model.gd` times the boots by distance travelled. At full stick, steps per second equal speed × stance ÷ reach. The walk uses `WALK_STANCE` above half a cycle so one foot always supports the character. The run uses a shorter contact and lifts both feet between steps. Adjust the swing poses beside `WALK_KICK` and `KICK`. The head, arms and cape follow the turn without moving the collider. `furniture.gd` owns cushion height and seat sizes.
- Each side of the Oracle's coat opens around its own thigh so a raised knee leaves the other side level. Tune the opening angle with `COAT_OPEN`, its range with `COAT_KNEE_START` and `COAT_KNEE_FULL`, and the cape with `RUN_CLOAK_LIFT` and `RUN_CLOAK_WAVE`.
- `architecture.gd`, `fixtures.gd` and `kit.gd` build the room from meshes. `lighting.gd` controls ambient fill, shadows and lamp intensities. The rainy skyline beyond the windows is a shader.
- `town.gd` places the streets, collision and residents. `frontage.gd`, `plaza_props.gd` and `resident.gd` build the models. Indoor and outdoor bodies use different collision layers so the camera and character survive each crossing.
- `town_layout.gd` holds the road centre lines, riverbanks, district boundaries, bridge widths, plazas and destination points in metres. X is east and Z is south. The player moves on a flat plane, with solid railings between land and water. `town_ground.gd` builds both banks, bridge decks and railings and bakes the road mask once at startup. Moving a bridge moves the opening in both banks.
- `minimap.gd` draws the same layout, including the building footprints collected during construction. Only the moving overlay and map position need to update during play.
- `town_scenery.gd` places the seeded trees and cottages. `scenery_stream.gd` groups them with crops, willows, stalls, benches and lamps in 32 m squares. Use `stream.prepare()` for repeated models and `stream.detail()` for one-off fixtures. The latter takes a builder that receives a fresh root at the town origin. Keep its owner alive and put only disposable visuals under the root. Register seats, map footprints, collision and reflected lights once when surveying the town.
- The stream loads the nearest squares and details first. Each frame starts up to two jobs, checks the 850 µs budget between jobs and retires at most three squares. The 8 m prefetch and 12 m retention margins reduce churn at boundaries. After two seconds indoors the town starts releasing outdoor batches. The ground, bridges, market façades, interactive props, colliders, NPC simulation and minimap stay available.
- `kit.gd` combines matte colours into vertex colours while preserving separate luminous and metallic materials. Mark moving children with `animated` before merging their parent. `town.gd` limits local point lights to 50 m and animates the fountain, boats, sails and carousel within 54 m. Resident pose updates drop to about 12 per second beyond that distance. Host movement and activity checks continue for other players.
- `oracle_model.gd` holds `BASE_RUN` and `RUN_MULTIPLIER`. The faster run uses a longer airborne stride to retain the original four steps per second. `pedestrian.gd` anticipates overtakes. A sprint into a walker already stepping aside eases briefly if the gap is too tight.
- `gardens.gd`, `fair.gd` and `quayside.gd` place the planted areas, festival and craft displays, and café. Call `town.reserve_plot()` for tree clearance. Use `town._footprint()` for structures that also belong on the map. Outdoor seats share `town._bench()`, with local +Z pointing toward the sitter's view.
- Tune the pace and forecast in `world_time.gd`, the sky and lighting in `town_weather.gd`, and `PATH_LIGHTS` in `town.gd`. The host sends a snapshot on join and corrections every two seconds. Lamps register their positions before `town_ground.gd` bakes a light map at startup. `river.gdshader` projects it across the ripples using the viewing angle.
- `pedestrian.gd` moves each neighbour on physics ticks. The original six use `Town.WAYPOINTS`. A 0.45 m radius and the player's 0.47 m radius give 0.92 m between centres at contact. `PERSONAL_SPACE` adds preferred clearance. `LOOK_AHEAD` sets how early a walker predicts a close pass. Animation follows the distance actually moved.
- `routines.gd` sets the district routes. Each `Stop` holds a position, an optional point to face and seconds to spend working there. `district_walk.gd` starts a gesture after arrival and turning. If you cross during an activity, the resident can step aside and pick it up again. After `MAX_WAIT_FOR_SPOT` seconds away from an interrupted stop, they move on. They wait if you are already standing on their next destination.
- `district_resident.gd` reuses the original joint and stride calculations. Costumes and prop motions live in `harbour_artist.gd`, `grower_keeper.gd` and `drummer_astronomer.gd`.
- `market_story.gd` holds Coin tuning, permit choices, memories and the checkpoint format. `market_hud.gd` draws the compass and wallet and passes player actions back to the story for validation.
- `traveller.gd` holds the shared player body, walking physics and seat logic. `room.gd` owns the local camera and input. `party.gd` sets up ENet, assigns party slots and separates reliable actions from 30 Hz motion frames. `party_menu.gd` owns the local menu, port and player cap.
- `party_play.gd` runs all party bodies, the shared doorway and seat reservations on the host. Guests send direction and button presses and display interpolated poses from the host. `party_market.gd` separates the common permit from individual balances. It never writes a save.

- `goods.gd` defines item IDs, prices and transaction limits. `market_story.gd` owns personal items and the version 2 checkpoint. `party_market.gd` keeps inventories out of shared permit progress. `forage.gd` holds placement, reach and personal gather times. `accessories.gd` attaches worn models without replacing the moving rig.
- `bag.gd`, `bag_panel.gd`, `goods_icon.gd` and `trade_view.gd` render local menus. `party_trade.gd` keeps both parties’ offers and confirmations on the host. A trade ID and revision identify exactly which offer each person saw. The host validates distance, membership, amounts and final capacity before applying both transfers together.

For the Phase 8 checks use the temporary profile block below with `bag_check.tscn` in place of `character_check.tscn`. Run the same command again in that profile with `-- --resume` to verify loading in a second process. In a separate fresh profile, use `--windowed --resolution 1280x720` instead of `--headless` and append `-- --capture` for the visual review. The four-player test also checks offer changes, stale approvals, equipment, wallet privacy and a disconnect before settlement.

Run the wardrobe checks with a fresh temporary profile. For a rendered review replace `--headless` with `--windowed` and append `-- --capture`. The rendered review prints its image folder and skips the separate movement trials.

```powershell
$originalAppData = $env:APPDATA
try {
    $env:APPDATA = Join-Path $env:TEMP ("StarfallChecks-" + [guid]::NewGuid())
    New-Item -ItemType Directory -Path $env:APPDATA | Out-Null
    & "$HOME/Desktop/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --fixed-fps 60 --scene res://room_3d/character_check.tscn
} finally {
    $env:APPDATA = $originalAppData
}
```

Run `node room_3d/party_check.mjs` from the project root for the multiplayer test on Windows. It uses isolated profiles and a temporary loopback port. The test launches a host and three guests, verifies custom looks, name tags, invalid profile rejection, seat ownership and independent shop crossings, shares the market errand, attempts a fifth connection, replaces a departing guest and checks host shutdown. The test places players near the shop furniture and market counters to isolate the interactions. The main 3D scene also accepts `-- --solo`, `-- --host` and `-- --join 127.0.0.1` after the Godot arguments.

The party test also restarts all four processes with the same profiles and changed join order. It checks clock correction, rain, a renamed guest, duplicate profile rejection and post-trade balances. For focused tests run `party_save_check.tscn` and `world_time_check.tscn` using the fresh temporary profile above. For a weather review use a fresh folder named `StarfallWeather-<guid>` under TEMP for APPDATA and launch `world_time_check.tscn` with `--windowed --resolution 1280x720` and `-- --capture --hud`. Seven images go in `user://weather/`.

Run the checks in PowerShell from the project root. The capture commands open a real game window and save images to Godot's user data directory. The town check creates its own temporary save.

For streaming checks and the optional rendering benchmark, run the following commands. The graphical route holds NPC poses still for repeatable views. Compare frame time, GPU time, draw calls, primitives and active instances at the same point and camera angle. The buffer counter measures rendering buffers only. Measure total memory separately when adding terrain or larger districts.

```powershell
$godot = "$HOME/Desktop/Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path . --fixed-fps 60 --scene res://room_3d/scenery_bench.tscn
& $godot --path . --windowed --resolution 1280x720 --disable-vsync --max-fps 0 --scene res://room_3d/scenery_bench.tscn -- --all
```

### Door crossings and startup, 16 December 2026

The local door prepares the closest 32 m of cells while the hinge swings. The full distance takes over at the threshold. A small, one-frame offscreen sample in `scenery_stream.gd` prepares the outdoor materials at launch. The benchmark walks through the door three times in each direction with active residents. See [timings, memory and limitations](../docs/performance/2026-12-16-loading.md).

```powershell
& $godot --path . --windowed --resolution 1280x720 --disable-vsync --fixed-fps 60 --max-fps 0 --scene res://room_3d/scenery_bench.tscn -- --crossings
```

If you edit the road survey, regenerate `room_3d/road_mask.res` and commit it with the layout. The game recalculates missing or outdated masks at runtime. Increment `MASK_VERSION` in `town_ground.gd` if the paint formula changes. The second command checks every byte of the baked road surface against the survey.

```powershell
& $godot --headless --path . --scene res://room_3d/scenery_bench.tscn -- --bake-roads
& $godot --headless --path . --fixed-fps 60 --scene res://room_3d/scenery_bench.tscn
```

### District benchmark, 16 December 2026

The second pass covers 1,013 repeated placements and 34 one-off groups. At the shop exit the three settings load 202, 429 and 1,013 placements respectively. Group counts there are 16, 30 and 34. A short walk can change those counts at a boundary.

On Medium, median frame time at Lantern Market went from 4.72 to 2.95 ms and Festival Green from 4.98 to 2.83 ms. The table below records the earlier pass with a smaller set of objects. See the [ten-view comparison and method](../docs/performance/2026-12-16-town.md) and [development log](../docs/STARFALL_DEV_LOG.md) for the latest results.

### Market benchmark, 16 December 2026

Godot 4.7.2, Compatibility renderer, RTX 4080 SUPER, 1280 × 720. Each number is the median of three runs at the opening market viewpoint, with 90 warm-up and 60 sample frames per run. Counts vary with position and the recent route. High can cover all of today's map from the centre.

| View | Loaded trees and cottages | Median frame | 95th percentile | GPU time | Draw calls |
| --- | ---: | ---: | ---: | ---: | ---: |
| Before streaming | 455 | 4.69 ms | 5.64 ms | 1.72 ms | 3,189 |
| Low | 142 | 3.71 ms | 4.21 ms | 1.23 ms | 2,563 |
| Medium | 249 | 4.24 ms | 4.80 ms | 1.48 ms | 2,900 |
| High | 455 | 4.42 ms | 5.00 ms | 1.61 ms | 3,031 |

The biggest gains were at the market and Willowbank. Orchard timing was close to the original. The rendering buffer reading stayed around 40–42 MiB across the runs. These tests do not establish a reduction in total RAM.

The regular town check sweeps the player's capsule along the centre and two passing lines on every road and checks the six routes from the shop and six resident circuits. It checks the district approaches, lamp clearances and sitting and standing at every bench. Use `--expedition` for a continuous simulated controller run from the shop to Festival Green and back via both bridges with all twelve walkers active. Use `--routines` to run past Kit, occupy the gallery stop and check that every resident completes a circuit and performs at every activity stop.

The optional `--visibility` run needs a graphical window. It colours the test character green and hides pedestrians. It checks that the board, tree, fountain and shop can block the view, then confirms that a camera turn reveals the player again. Use `--capture` to review the doorway, streets and dialogue.

```powershell
$godot = "$HOME/Desktop/Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path . --fixed-fps 60 --scene res://room_3d/check.tscn
& $godot --path . --fixed-fps 60 --scene res://room_3d/check.tscn -- --capture
& $godot --headless --path . --fixed-fps 60 --scene res://room_3d/town_check.tscn
& $godot --headless --path . --fixed-fps 60 --scene res://room_3d/town_check.tscn -- --expedition
& $godot --headless --path . --fixed-fps 60 --scene res://room_3d/town_check.tscn -- --routines
& $godot --path . --fixed-fps 60 --scene res://room_3d/town_check.tscn -- --capture
& $godot --path . --fixed-fps 60 --disable-vsync --scene res://room_3d/town_check.tscn -- --visibility
```
