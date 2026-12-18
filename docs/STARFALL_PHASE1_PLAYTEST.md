# Town 1 • What the first walk taught us

18 December 2026 · Phase 1 · Starfall in Godot 4.7.2

**Design goal.** A new guest should be able to leave their room, get breakfast, find the guild and get back before dark without reading a manual. The trip should still make sense if a friend joins halfway through.

**In 0.11.1** the lodge camera guides turns, the first register explains the starting wallet, and Coin stays visible during exploration and conversations. Character speed, job pay, booking rules, dialogue styling, outdoor roads and saves retain their existing behaviour. The suggestions below are for review.

- [Play the 30-second solo route](../build/Town-1-Review/Lodge-to-Square.mp4) or [see four frames](../build/Town-1-Review/Camera.jpg). This is a Godot gameplay capture with scripted controller inputs.
- [Try the dialogue and street studies](../build/Town-1-Review/Town-1-Review.html). The viewer runs locally. Choose a reply to see what it would do to a sample balance, or switch to Streets and compare Day, Dusk and On foot. The booking example assumes 1 Coin for either paid option. It cannot read or write game saves.
- For static views see [dialogue](../build/Town-1-Review/Dialogue.jpg), [daylight](../build/Town-1-Review/Streets.jpg), [dusk](../build/Town-1-Review/Dusk.jpg) and [street level](../build/Town-1-Review/Doorsteps.jpg). These local review files live outside the playable exports.

## What the player saw

These times refer to the supplied 8 min 59 s playtest, 20261218-1201-11.1798509.mp4. The walkthrough and live commentary were reviewed together using sampled video frames. The early town walk resumes solo. The later lodge sequence shows P1 hosting with one of four slots filled. Preserve both sets of progress.

| Time | Finding | Response |
| --- | --- | --- |
| 0:12–0:45 | The street is inviting. A canopy fills the foreground on a turn. | Keep the manual outdoor orbit and solid trees. Check sightlines at the junction itself. |
| 1:03–1:42 | Grass ends in angular wedges, greenery reaches paving, a lamp occupies a narrow fork, two cottage doors have no paths and a maple masks the blue one. | Use the same pair of cottages to compare three street designs. |
| 1:48–2:03 | The low view behind the character makes the next turn easier to judge. The bag already closes with B. | Use a rear view for lodge cues. Preserve B and the manual controls. |
| 2:36–3:24 | The same 4 Coin line beneath two starts reads like a fee or a starting allowance. | State the lodge and 5 Coin once. Show each activity and pack separately. Put the completion reward in the journal. |
| 3:27–3:48 | A wall, then the opposite door, fills the frame. The player turns to reveal Reception and looks down the stairs, then faces a wall at the bottom. | Reproduce those camera turns when the route changes. Leave the player in charge between turns. |
| 3:54–4:27, 4:48–5:09 | The wallet disappears while talking. Returning the key prompts a chest message and the next stay sounds like collecting an object. | Keep Coin on screen. Preview a short welcome and two room offers, with a free way out. |
| 4:33–4:42, 5:15–5:24 | The umbrella and rain work. The traveller vibrates while running inside. | Keep the weather. Match the camera and body to the same displayed moment. |
| 5:33–6:33 | Breakfast is already on many tables. Honey Loaf skips the door. A seat offers no meal. Mara stays outside in a shower. | Preserve a breakfast spread at the lodge. Give the bakery clear tables, a welcome, seated service and a sheltered shift. |
| 6:45–7:21 | Notices use the same dialogue shape as people. Ink & Quill crosses instantly, while the lodge waits for a step. | Browse individual papers. Apply the lodge crossing rule to the bakery first and then other doors. |
| 7:39–8:18 | The guild note and entry compete. Nell charges 1 Coin. The request feels like another chat. | Put X on the readable note, keep A for doors, show the balance and give requests their own board. |
| 8:24–8:54 | The map table and fountain provide useful landmarks. The desired destination is hard to mark freely. | Expand the minimap on demand and allow a private pin with hints at turns. |

## Camera decisions and evidence

[The Last of Us Part II’s camera assist](https://www.playstation.com/en-us/games/the-last-of-us-part-ii/accessibility/) can align the view with movement and assist either axis. That matters when a player wants to steer with one stick. [Epic's guide to third-person cameras](https://www.unrealengine.com/tech-blog/six-ingredients-for-a-dynamic-third-person-camera) uses local volumes and timed transitions, with immediate manual control. Both ideas transfer to the existing Godot camera.

At The Sleeping Stag, frame the bedroom from 5.4 m back. Opening the latch cues the door. Once the body clears the frame, turn along the corridor. Use the landing to reveal the lower stair, and turn toward reception once the feet clear the last step. Reverse the cues on the climb. A held forward stick can carry the guest along that route. Zero input never moves the guest. A manual look cancels a turn and suppresses nearby cues for 1.35 s without replaying missed turns. A deliberate new door action requests a fresh view. Reduced motion skips the pan. The market entrance keeps its short covered transition, the open street stays manual and the zoom remains the player's choice.

The game advances collision at 60 Hz. Previously the lens was chasing individual physics positions while the display could draw the same body twice. [Godot’s 3D interpolation guidance](https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/advanced_physics_interpolation.html) supports following the displayed transform with a manually controlled camera. The fix interpolates the local actor, samples its displayed position for camera follow, and resets after a relocation. The surrounding town and camera rig keep their own timing. Movement authority, sprint speed and packet format stay unchanged.

On a straight 7.35 m/s sprint, with the renderer set to 120 Hz, a frame should travel 61.25 mm. Over 137 steps the old lens alternated around 111 and 11 mm. The body held the previous position 68 times. After the change there were no held body frames, and the lens step standard deviation fell from 49.955 mm to below 0.001 mm. The largest measured step error rounded to 0.001 mm. Separate fixed-rate 60, 90 and 144 Hz runs and an indoor host run also tracked the body. These are controlled movement measurements. They do not measure dropped display frames, client network jitter or a person's comfort.

The [earlier street and camera notes](STARFALL_CAMERA_RESEARCH.md) still apply outside. Keep a physical controller review of tight turns, slow walking, rain, a crowded entrance and windowed vs fullscreen on the list.

## Streets, from the public square to a private doorstep

[Nintendo's Animal Crossing island guide](https://www.nintendo.com/jp/ichikara/acbaa/03_en.html) recommends linking homes and public facilities with paths so a first visitor can navigate. [CD Projekt Red's account of building Beauclair](https://blog.playstation.com/archive/2016/05/10/how-the-witcher-3-team-built-the-land-of-toussaint-for-upcoming-expansion-blood-wine/) explains how distinct neighbourhoods and visible landmarks orient players. In Starfall a player leaving the lodge should be able to follow paving to the fountain, spot the guild's banner from that junction and see the actual threshold at the end of each branch.

| Study | Where it belongs | What to keep | What to watch |
| --- | --- | --- | --- |
| 1 · Lantern cobbles | Market, guild and public forecourts | A continuous light pavement around darker carriage stones. Repeat the brass star at key public turns. | A star at every cottage would imply a quest at every door. Keep most home thresholds plain. |
| 2 · Garden walk | Homes, Willowbank and side streets | A short curved stone walk, lit lintel, low flowers and a gap in the fence aligned to the door. | Check the camera from both directions. Make the inside of the bend wide enough for a friend. |
| 3 · Orchard lane | Farm, orchard and outer gardens | Warm earth, shallow stones, soft grass along the outside of the bend. | Keep the trail readable in rain and retain a smooth collision surface under decorative stones. |

**Recommendation.** Combine all three. Begin with the two houses from the recording. Build a short route from the market past their front steps to Artisan Row. Keep the existing map footprint and rhythm of the windows. Vary the thresholds and street surfaces by purpose.

### What the map measurement means

[Survey map and game views](../build/Town-1-Review/Cottage-survey.jpg) · [64-row data file](../build/Town-1-Review/Cottage-survey.csv)

The survey reads the generated cottage transforms, including their real facing, and matches them against the collision footprints. It samples from each front boundary in 20 cm increments for up to 10 m. A road sample with weight at least 0.5 or a point inside the central paved rectangle counts as reaching paving. It compares each segment with 368 generated trunk cylinders and a 0.47 m player radius. The crown estimate uses the broadleaf model spread. Six candidate sites were also inspected in Godot from the ground and above.

60 of the 64 rays reached paving within the search distance. This is a measurement of alignment only. A path might cross furniture, a hedge or a fence. Sideways paths, special garden trees and public entrances need separate checks. The map's dotted lines are probes, not finished roads. The buildings are exterior models and the survey does not imply that the cottages can be entered.

| Map pin | Cottage centre in X, Z metres | Finding | Suggested repair |
| --- | --- | --- | --- |
| 1 | 126, −60 | The trunk near 125.82, −53.74 is only 0.18 m off the centre line. | Shift the tree and its physical body to a flank. Protect a clear walk before planting. |
| 2 | 63, −15 | In the recorded pair, the tree is 2.26 m to the left of the blue door line. A diagonal view from the street loses the door behind the canopy. | Frame the pair from the left, open both front walks and add a warm lamp beside each door. This is the scene used in all three road studies. |
| 3 and 5 | −91, −30 and −92, 57 | The existing garden gates end short of a direct road connection in this search. | Make the planted garden walks bend toward the nearest street. Check the sightline through the existing trees. |
| 4 and 6 | −82, −1 and −48, 71 | Each front faces a neighbouring cottage across 1.75 m of physical clearance. Two 0.94 m player footprints consume 1.88 m before a margin. | Try a shared side lane and at least 2.4 m of clear width. Move the building footprint with the visible house if the pair needs more room. |

### How to build this safely after review

1. Record each doorway's actual position, outward direction and closest usable street connection in the town plan. Mark a small landing and a walk before scattering trees, benches and lamps. Preserve seeded random draws when rejecting a tree so this change doesn't reshuffle other districts.
2. Make the ground, planting, minimap and footstep checks use the same walk geometry. The game currently uses a 5-texel-per-metre road mask plus a separate 2-texel-per-metre clearing mask. The paving shader also fills the centre rectangle. Grass uses a separate edge threshold. The differing edges and the angular layout are both worth checking. Inspect the tiny grass wedge at the fork before replacing a texture pack.
3. At forks round the two path joins. Where there is no space for a planted island with a clear route around it, pave the tip continuously. Move the lamp onto the wider verge. Keep a small buffer for wind-blown blades so their tips stay off the walking line.
4. Keep road colour and wear in the ground material. Add actual geometry only where a silhouette matters, such as a step, kerb or low fence. A [modular medieval scene breakdown](https://80.lv/articles/building-a-cozy-sunny-medieval-town-scene-using-custom-modular-assets) uses material variation to avoid placing individual stones. Prototype a small stylised variation in Godot before considering displacement. Compare [Patterned Cobblestone](https://polyhaven.com/a/patterned_cobblestone), [Stone Pathway](https://polyhaven.com/a/stone_pathway) and [stylised paving](https://3dtexel.com/product/stylized-ground-tiling-pavement-pbr-material/) for scale and joints. No third-party pack was added to the game or studies.
5. Move the collision, streamed render instance, leaf source and bird perch together. Update the road cache key and rebake the mask as described in the [Godot file map](../room_3d/README.md). Preserve shared collisions at all view distances. The previews move visuals only in a disposable scene, so their scripts must not be installed as a playable level.
6. Walk and sprint the repaired fork, both cottages, the garden links and the guild at close and wide zoom, with rain and at night. Check passage in both directions, two guests together, save reload, sign readability, footsteps and near/far stream changes. Compare draw calls and frame time before extending the treatment across the city.

## People, places and the next decisions

**Dialogue.** [Xbox guidance on speakers](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/104) and [contrast](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/102) supports a clear name, directional clues and a background that stays legible as the scene changes. The three previews use one actual Godot reception view with alternate interface mockups. The sample booking can be tried with the mouse, arrows and Enter. A standard gamepad can switch tabs with a shoulder button and navigate with the D-pad in supported browsers.

| Layout | Use it for | Limit |
| --- | --- | --- |
| A · Hearthside | Quick exchanges, one or two lines, a few replies. The little name tab and tail connect the voice to a person. | Keep the bubble inside the frame. If the speaker stands on the left, put the bubble on the right. Avoid covering an open shop or another speaker. |
| B · Cinema | Story scenes with a fixed camera and a short set of replies. | Long options need a vertical fallback. Keep the shaded strip for pale backgrounds. |
| C · Guest book | Booking, registering, buying or selling where cost matters. | A page is too much interruption for a casual welcome. |

My pick is **A for people and C for a transaction**. Let a resident greet the player once without trapping the camera or waiting for a response. Give priced choices a visible cost, a confirmation state, the resulting balance and a clear way back. Check the smallest supported window, 150% scale, focus shape as well as colour, long names, different lengths of text, 0 Coin, a full bag, two guests and keyboard/controller changes. The playable dialogue still uses the previous layout.

**Booking.** In [Breath of the Wild, different beds carry explicit prices and effects](https://www.zeldadungeon.net/wiki/Soft_Bed). Follow the clarity of the offer. A returning guest gets “Welcome back, Skylark. Would you like Oak again?” with options to stay, ask for another room, or leave. The preview assumes both stays cost 1 Coin. Decide the alternate price and duration before implementing it. Never charge for checking availability or returning an existing key. Keep a safe free place to rest at zero Coin. With four guests and four rooms, another room can be unavailable. The host must reserve a free room before charging, restore a booking after a disconnect and protect personal storage if rooms change. Stop prompting about the chest at checkout.

**Notice boards.** [Stardew Valley's Help Wanted board and journal](https://stardewvalleywiki.com/Special_Orders) distinguish discovering a task from following it, and the [Guild Wars 2 bounty board](https://wiki.guildwars2.com/wiki/Bounty_Board) groups choices by location. Use a board of selectable paper notices. Show the sender, destination, reward and whether the work is shared. Open a page for details before accepting. Keep one tracked errand personal. A friend joining an existing order sees its actual progress. Keep the exterior guild note readable separately from the entrance.

**Map.** [Ghost of Tsushima’s guide](https://www.playstation.com/en-us/editorial/ghost-of-tsushima-beginners-guide/) describes choosing a map point and calling for a directional cue. Give each guest their own full-town map and pin. Briefly repeat the star motif at upcoming turns when asked. Keep the street readable after it fades. Route across real bridge mouths and usable entrances. The guild table's preset pins are useful starting data.

**Weather and hunger.** A [Stardew Valley resident's schedule](https://stardewvalleywiki.com/Alex) illustrates how rain can change a routine. Start with Mara actually moving under cover at Honey Loaf. Move her marker, apple delivery and conversation target with her. A nearby guest sees the same person in the same place. Then try a seated bakery order. Leave a flower on an empty table, greet the guest, walk a server over and let the guest choose. Reserve a seat and order together, settle only once, return ingredients or money on interruption, and clear the place once the meal is finished. Keep a free lodge breakfast. Introduce hunger only when earning money and feeding yourself are easy to understand.

## Suggested review order inside Phase 1

1. Try the new camera slowly and at a run. Check the room, both stair directions, opening from the side, cancelling with the right stick and emerging into rain. Compare the three designs before replacing any dialogue.
2. Repair the short street example, the obstructed door and the narrow pair. Verify front paths and sign visibility before adding more foliage. Use the same open-then-walk behaviour at Honey Loaf and the guild, with X reserved for a separate note where appropriate.
3. Put the chosen people and transaction layouts to work at the inn. Give the board its own papers. Build a large map with a private waypoint and a way back to the lodge.
4. Add Mara's sheltered shift and one full table-service loop before introducing hunger. Revisit Pella, Kit and Juno once the daily routine works in solo and after a friend reconnects.

This order stays within [A Living Capital](STARFALL_RELEASE_PLAN.md). Review the player-facing choices first. The bridge, combat and larger world remain later work.
