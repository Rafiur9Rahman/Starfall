# Starfall 3D camera and street design

16 December 2026 · Lantern Market and Riverside Walk

**18 December follow-up.** See [A Living Capital](STARFALL_PHASE1_PLAYTEST.md) for the Sleeping Stag camera, measured vibration, a map of cottage approaches and three alternative street treatments. The outdoor orbit still uses manual controls.

## Decision for Phase 3

Keep the [manual camera](../room_3d/README.md#playing), solid outdoor scenery and indoor wall cutaway. Leave the current map alone while improving the character’s movement. For future streets, reserve space for the camera to turn around corners before placing stalls, trees and lamps.

Briefly losing sight of the character behind a tree is acceptable. Losing the whole street makes it hard to tell which way to turn. Judge the camera by whether the player can follow the route and recover the view with the right stick.

## What the player saw

Controller recording `20261216-1931-18.2174927.mp4`

| Elapsed time | Observation |
| --- | --- |
| 5–9 s | A stall, awning and wall fill the foreground as the camera passes through the market. |
| 14–19 s | A tree briefly hides the character. During the turn at the riverside corner, a wall fills the screen and the canopy blocks the view from above. |
| 22–26 s | A higher angle makes the promenade and the lane back to the market easy to follow. |
| Around 27 s | A roof catches the camera again as the character leaves the lane. |
| 30–45 s | The open space around the fountain and bench makes it easier to see the path ahead. |

## Riverside corner estimate

At one point beside the western planter, opening the west end cleared **98 more directions** than the current layout. Raising the camera alone cleared 17. These are geometric estimates for one location. They do not measure how often the view was blocked during play.

| Modelled scenario | Directions blocked by a building |
| --- | ---: |
| Current layout, 25° | 238 of 360 (66%) |
| Current layout, 40° | 221 of 360 (61%) |
| Omit only the west house at (x, z) = (−23, 14), 25° | 140 of 360 (39%) |

To reproduce the estimate, use the [house placements](../room_3d/town.gd), [building dimensions](../room_3d/frontage.gd) and [camera orbit](../room_3d/orbit.gd). Fix the pivot at (−18.6, 0.87, 13.5) metres in world (x, y, z). Place the camera 13 m from the pivot at the listed arm pitch and sample headings from 0° through 359° in 1° steps. Count a direction once if the segment from pivot to lens intersects any house box. Each box uses the rotated 7.8 × 6 m footprint from ground to 5.91 m eaves. Exclude roofs, trees, other props and people.

## Relevant design references

- [Guild Wars 2 camera design](https://www.guildwars2.com/en/news/get-ready-camera-changes-are-coming/) lets players adjust how much scenery must obstruct the view before the camera moves closer. This addresses abrupt zooms from passing small trees.
- [Palia patch 0.174](https://palia.com/news/patch-174) introduced optional controller assistance that turns the camera gradually during sideways movement.
- [Final Fantasy XIV controls](https://na.finalfantasyxiv.com/game_manual/operation/) include saving and recalling a preferred camera position.
- [Game Developer’s analysis of The Witcher 3](https://www.gamedeveloper.com/design/third-person-camera-view-in-games-a-record-of-the-most-common-problems-in-modern-games-solutions-taken-from-new-and-retro-games) describes fading nearby foliage. Our player found the grainy transitions distracting.
- [GDC 2018 level design roundtable](https://www.gamedeveloper.com/design/gdc-2018-level-design-workshop-an-expert-roundtable-q-a) recommends leaving space for third-person cameras and testing sightlines in a simple layout.

## After the animation pass

Replay the stall, west corner, lane and fountain route with the same controller and zoom. Ask where the player still loses their bearings. If the west corner remains a problem, compare it with a temporary open overlook there before changing camera behaviour. Keep that layout experiment separate from any future test of camera collision against large walls.
