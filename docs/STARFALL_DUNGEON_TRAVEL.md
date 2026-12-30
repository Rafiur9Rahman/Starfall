# Dungeon travel and Trials

The private Starfall 0.24.1 build combines Oak and Road, Halls and Watch, the Armoury, Keeper Arena and Whistle Pier. Normal solo and co-op games use the **Starfall 0.24.1 playtest** profile. Protocol 44 requires matching clients. The source project retains its existing profile.

## Quick test

1. Choose **Trials → Dungeon travel** on the title screen. The Windows test shortcut opens this page directly. Use D-pad or arrow keys to move up and down, and left or right to change a value. Confirm with A or Enter.
2. Choose a dungeon, floor 1, 2, 3, 5, 10 or 25, starting point, weapon and damage mode. **No defeat** leaves one point of poise or health. Choose **Normal** to test a retreat or defeat.
3. **Entrance** starts with both bells unlit. **Vault fight** puts you in front of the guardian. **Cleared vault** lets you explore a cleared room and descend. In six locations, **Duel** goes directly to the named Keeper.
4. In the dungeon, press Start or Esc. **Equip & resume** applies just the weapon and damage choices in place. **Teleport & reset** creates a fresh dungeon and clears unclaimed test finds. **Back** discards edits. **End test** returns to the title.
5. In a Keeper duel, use the fight's pause menu to return to the vault. You can also retry, practise a move or return after a win or loss. Use the centre star again for a rematch.

The tour has no file path or network session. It does not save progression. World hunger is suspended in the tour. Its surface lifts return to the selector. Use the normal menu for a saved adventure.

## Where to find each fight

| Town | Vault | Optional Keeper |
| --- | --- | --- |
| Starfall | Orchard Mine | Introductory dungeon |
| Suncrest | The Copper Works | Introductory dungeon |
| Mossbell | Root Archive | Vellum |
| Cinderstep | The Coal Choir | Basso |
| Cairnwatch | Winterglass | Sivra |
| Crownmere | The Split Crown | Solvane |
| Tideglass | Salt Lanterns | Porter |
| Driftlight | The Drowned Stage | Wickveil |

In an ordinary solo adventure, first defeat the vault guardian. Approach the star at the centre of the cleared room and press A or E. That Keeper borrows your character and selected weapon for a separate, full-size encounter. The room waits for your return. Chest rewards and descent still depend on the ordinary guardian. Replaying an optional duel does not create another drop. Co-op keeps the ordinary shared vault rules.

## Controls and scope

Read the [Armoury guide](STARFALL_ARMOURY.md) for the nine new designs and their 27 moves. The three original weapons are in the same rotations. Grozabrand is an additional Keeper weapon. Switch to it with LB + D-pad Left or 7 in a Keeper battle. Keeper jump, dodge and roll currently belong to those battles.

**Trials** is also on solo pause. **Keeper Arena** opens the full roster with practice and attack drills. **Whistle Pier** offers free swimming and mounted hunts for Reefjaw, Stormfin and Ironclaw. Select a mount with left or right, choose prey with up or down and hunt with X or Ctrl. Only bows and staffs work from the saddle. These activities are local practice, with no overworld sea spawns, transferred loot or online boss fights.

## Developer checks

The title handoff in `game_entry.gd` is consumed once. The private combined export enables `starfall/playtest/dungeons` in its staged project only. Source runs support the selector in the editor. To launch the exported game in the selector, use `Starfall.exe -- --dungeon-tour`.

The field scripts are `deep_world.gd`, `deep_view.gd` and `deep_chart.gd` in `room_3d`. The menu and temporary room use `room_3d/expeditions/tour_page.gd` and `dungeon_tour.gd`. The Keeper links are in `keeper_sites.gd`. The world pauses while `trial_visit.gd` owns a separate 3D viewport. It restores audio, input and the adventure on return.

Use an isolated StarfallChecks- profile for all controller tests. `tools/starfall/build_playtest.py --combined` runs both controller scripts twice on each extracted pack. Run `tools/starfall/controller_tour.gd` with `-- --dungeon-tour --matrix` for all sites, every field weapon and six return paths. With an existing disposable save include `--existing` to compare its file hash before and after. The standalone rig checks are in `tools/starfall/trials`.
