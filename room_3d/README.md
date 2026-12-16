# Starfall 3D • Town 1

Double-click **Play FULL 3D Room.cmd** in the project folder. Alternatively, open `room_3d/room.tscn` in Godot 4.7.2 and press **F6**. The room builds at runtime. Use the separate game window for unrestricted mouse movement and fullscreen. F5 and Project Manager Run still open the 2D game.

## Playing

Follow the compass to the shop door behind the starting rug. Press **A** on a controller or **E** on the keyboard to open it. The view turns towards the door. Push the left stick forward or press **W** to walk through. You can also press interact again or step away to close it. A short fade covers the change of scale between the shop and street. Your chosen zoom and tilt carry across.

When you step outside, the view opens down the street. Keep holding forward to walk straight out. Let go and push forward again to follow the new view. Buildings, trees and stalls stay solid even when they hide you. Move the **right stick** or mouse to look around them. Click **R3** to face along your character's heading or press **Home** to restore the street view.

Talk to Mara under the red bakery awning and follow the compass to the next errand. Toma works by the fountain in Central Square. The notice board stands between the bakery and his green shop. The promenade runs behind the inn. To come home, approach the purple Oracle Inc. storefront, open the door and walk through.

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

Their routines run while you're outside. They pause while you're in the shop and start fresh when you relaunch. Dusk stays fixed. The six new neighbours have visual activities only, with no dialogue or purchases yet. Reduced Motion keeps the work poses still.

## Controls

| Control | What it does |
| --- | --- |
| Left stick, WASD or arrows | Move relative to the camera |
| Hold B or Shift while moving | Run. Release to return to a walk |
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
| F11 or Alt+Enter | Toggle fullscreen |

The two lounge chairs, both desk chairs and the blue window bench are usable. Approach the street benches from the front. Mouse look and zoom work while seated. Stand up onto the nearest clear floor in front of the seat or beside it.

## The baker’s permit

The wallet starts at 5 Coin. A reading earns 1 Coin. Offer it for free and Mara will remember you when setting the price of her honey rolls. Toma can certify a copy for 2 Coin. The witness list on the board lets him file for free, even if the original was turned down. Return to Mara to open the stall across the street. Buy a roll there or from Mara and take it to Toma for 3 Coin. Only one roll can be carried at a time.

This is a single-player demo. Mara and Toma have authored conversations and the other shops are exteriors. Twelve neighbours walk the town. They can step aside when you approach or overtake, or wait for you to cross. If both sides are blocked, leave them space to move again.

The 2D campaign stays separate. The demo autosaves after choices and door crossings to `user://starfall_market.json` with the previous checkpoint in `.bak`. It resumes at the entrance on the last side visited. On Windows the files live under `%APPDATA%\Godot\app_userdata\Oracle Inc`. For a fresh playthrough with the previous one preserved, close the game and move both files to a separate backup folder.

## Development notes

- `room.gd` sets acceleration, braking, turn rate and the player's collision radius. `TURN_LEAD_SECONDS` controls how far ahead the character looks along a turn. Seat approaches use short waypoints. Standing up checks the floor around the seat with the player's collision shape.
- `passage.gd` handles the two door panels, blocked opening and crossing. On exit, `room.gd` sets `EXIT_YAW` once during the transition. The previous movement direction carries across until you release the stick, steer or turn the camera.
- `orbit.gd` handles stick response, mouse sensitivity, tilt and zoom. Beyond `START_DISTANCE` the camera tilts down gradually to reveal more floor. Indoor walls and attached shelves cut away while their physical boundaries remain active. Dialogue uses a separate close-up.
- Outdoor scenery uses the original opaque materials and normal depth testing. The orbit never changes materials, distance or tilt to clear an obstacle. Names appear by distance from the player so zooming out keeps nearby labels visible.
- `oracle_model.gd` times the boots by distance travelled. At full stick, steps per second equal speed × stance ÷ reach. The walk uses `WALK_STANCE` above half a cycle so one foot always supports the character. The run uses a shorter contact and lifts both feet between steps. Adjust the swing poses beside `WALK_KICK` and `KICK`. The head, arms and cape follow the turn without moving the collider. `furniture.gd` owns cushion height and seat sizes.
- Each side of the Oracle's coat opens around its own thigh so a raised knee leaves the other side level. Tune the opening angle with `COAT_OPEN`, its range with `COAT_KNEE_START` and `COAT_KNEE_FULL`, and the cape with `RUN_CLOAK_LIFT` and `RUN_CLOAK_WAVE`.
- `architecture.gd`, `fixtures.gd` and `kit.gd` build the room from meshes. `lighting.gd` controls ambient fill, shadows and lamp intensities. The rainy skyline beyond the windows is a shader.
- `town.gd` places the streets, collision and residents. `frontage.gd`, `plaza_props.gd` and `resident.gd` build the models. Indoor and outdoor bodies use different collision layers so the camera and character survive each crossing.
- `town_layout.gd` holds the road centre lines, riverbanks, district boundaries, bridge widths, plazas and destination points in metres. X is east and Z is south. The player moves on a flat plane, with solid railings between land and water. `town_ground.gd` builds both banks, bridge decks and railings and bakes the road mask once at startup. Moving a bridge moves the opening in both banks.
- `minimap.gd` draws the same layout, including the building footprints collected during construction. Only the moving overlay and map position need to update during play.
- `town_scenery.gd` places repeated cottage and tree meshes with MultiMesh. `cottage.gd`, `district_forms.gd` and `harbour.gd` provide the outer district models. The camera far plane in `room.tscn` lets you see landmarks across the river. The orbit settings are unchanged.
- `gardens.gd`, `fair.gd` and `quayside.gd` place the planted areas, festival and craft displays, and café. Call `town.reserve_plot()` for tree clearance. Use `town._footprint()` for structures that also belong on the map. Outdoor seats share `town._bench()`, with local +Z pointing toward the sitter's view.
- Tune the evening sky and `PATH_LIGHTS` in `town.gd`. Lamps register their positions before `town_ground.gd` bakes a light map at startup. `river.gdshader` projects it across the ripples using the viewing angle. These are stylised light reflections. The water does not re-render the town.
- `pedestrian.gd` moves each neighbour on physics ticks. The original six use `Town.WAYPOINTS`. A 0.45 m radius and the player's 0.47 m radius give 0.92 m between centres at contact. `PERSONAL_SPACE` adds preferred clearance. `LOOK_AHEAD` sets how early a walker predicts a close pass. Animation follows the distance actually moved.
- `routines.gd` sets the district routes. Each `Stop` holds a position, an optional point to face and seconds to spend working there. `district_walk.gd` starts a gesture after arrival and turning. If you cross during an activity, the resident can step aside and pick it up again. After `MAX_WAIT_FOR_SPOT` seconds away from an interrupted stop, they move on. They wait if you are already standing on their next destination.
- `district_resident.gd` reuses the original joint and stride calculations. Costumes and prop motions live in `harbour_artist.gd`, `grower_keeper.gd` and `drummer_astronomer.gd`.
- `market_story.gd` holds Coin tuning, permit choices, memories and the checkpoint format. `market_hud.gd` draws the compass and wallet and passes player actions back to the story for validation.

Run the checks in PowerShell from the project root. The capture commands open a real game window and save images to Godot's user data directory. The town check creates its own temporary save.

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
