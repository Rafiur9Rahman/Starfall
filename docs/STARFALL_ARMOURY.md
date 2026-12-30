# Starfall Armoury

Combined Godot 4.7.2 playtest 0.24.1. Use the same version for everyone in co-op. The network protocol is 44. Solo story format 32 and hosted format 31 match Halls and Watch.

## First fight

1. In Starfall, enter a game and open the pause menu. Choose **Visit North Bridge training yard**. If you are still checked into the inn, the menu offers to check you out as part of the trip.
2. Choose a weapon family. Hold **LB** and press **D-pad Right** once for the first new design. Hold **LB** to read its moves. Use **LB + A**, **LB + X** or **LB + Y**. The diamond means ready. A timer shows the remaining recovery.
3. Press **LB + Right** again for the next design or **LB + Down** to go back. The original weapon is also in each rotation. The last choice in one family stays available when switching families in a fight. Leaving a combat area returns the equipment.
4. From **Trials**, try a full fight in **Keeper Arena** or take a ranged design out on a mount at **Whistle Pier**. Regular and no-defeat encounters show the creature's actions and the resulting hazards. Attack drills offer coaching with hints on. A target marker identifies your target.

| Action | Starfall | Keeper Arena | Aquatic Workshop | Keyboard |
| --- | --- | --- | --- | --- |
| Sword | D-pad Up | D-pad Left | D-pad Left at Whistle Pier | 1 |
| Bow | D-pad Right | D-pad Up | D-pad Up | 2 |
| Staff | D-pad Down | D-pad Right | D-pad Right | 3 |
| Next or previous | LB + Right or Down | LB + Right or Down | LB + Right or Down | ] or [ |
| Read moves | Hold LB | Hold LB | Hold LB | Hold backslash |
| Special 1 / 2 / 3 | LB + A / X / Y | LB + A / X / Y | LB + A / X / Y | 8 / 9 / 0 |
| Grozabrand | — | LB + Left | — | 7 in Keeper, then 4 / 5 / 6 |

Press LB first. Keep it held until the other button is down. On a mounted hunt, X alone still uses the mount skill, Y uses a tonic and a tap of LB changes aim assistance. In free swim, RB remains the whistle and boost button. Surface before casting. You can try the sword designs at the pier. Sea fights use bows and staves.

## Nine weapons, 27 moves

| Weapon | First move | Second move | Third move |
| --- | --- | --- | --- |
| Sawtide | Undertow pulls a light enemy or draws you toward a heavy one. | Slipstream sidesteps and cuts twice. | High water spends lit teeth to widen a wave. |
| Forgefall | Temper stores heat on a well-timed block. | Rivet driver spends heat to open a gap in armour. | Kiln door erupts three times along a seam. |
| Daybreak | First light stores a missile for the next ordinary hit. | Wing step intercepts for an ally or sidesteps alone. | Dawn chorus guards the front and returns a fan of light. |
| Rosebriar | Trellis catches creatures crossing a thorn line. | Borrowed bloom marks a foe for follow-up hits. | Wild garden folds the briars in around grounded enemies. |
| Windkite | Crosswind sidesteps and fires. Airborne casts gain power in the workshops. | Skipping shot bounces off land or water. | Red horizon carries you sideways while firing three times. |
| Forklight | Twin pins places live wire. | Return stroke spends a spark for a charged arrow. | Split sky strikes each pin, then discharges the wire. An enemy can leave the wire. |
| Pearlsong | Catch a wave turns a hit into pearls. | Pearl stitch heals a nearby ally or yourself. | Ebb tide covers a lane against projectiles and waves. A bite still hurts. |
| Apiary | Honey trail slows a pursuer. | Errand bee fetches a visible wild drop or returns with nectar. | Royal jelly spends cells to absorb blows. |
| Northstar | Star chart marks your position for twelve seconds. | Homeward returns along a clear path and consumes the star. | Conjunction deals a stronger, narrower hit during the eclipse. |

## Where the equipment lives

The equipment is free to borrow at North Bridge, in the wilderness combat areas and on dungeon floors. It uses the existing combat controls, outfits and Item Box effects. It occupies no bag slots. The nine designs have no permanent purchase, crafting requirement or quest reward in this playtest. The six Keeper duels and three sea hunts pause the adventure. Return with your original inventory and position. Solo players can also enter a matching duel at the star in a cleared vault. See [Dungeon travel and trials](STARFALL_DUNGEON_TRAVEL.md).

A host resolves contact, target, motion, pickup and damage. Ordinary villagers, shopkeepers, escorted residents, travelling companions, other players and decorative fish stay outside the enemy list. A live training guard is a practice target. A death, menu or area change cancels pending weapon actions. Changing designs does not refill cooldowns.

## Reproduce the checks

Run from the Starfall checkout with Godot 4.7.2 and Node installed. The runner creates disposable profiles.

```text
node tools/astra/check.mjs armoury
node tools/astra/check.mjs armoury_field
node tools/astra/check.mjs all
node room_3d/party_check.mjs --combat
node room_3d/party_check.mjs --wild
node room_3d/party_check.mjs --keeper
node room_3d/party_check.mjs --depths
```

In the Keeper project run the scene `res://qa/armoury.tscn`. For Aquatic use `--headless --fixed-fps 60 --script res://qa/armoury.gd -- --qa --keys`. Both projects include a separate `qa/armoury_stills.tscn` capture scene for a rendered run with `-- --capture`.

Tune timings, power, ranges and names in `room_3d/armoury/catalogue.gd`. The combat rules live in `arts.gd`. The host adapter is `road.gd`. Each workshop uses `duel.gd` instead. Share technique changes between projects while preserving the different mount fittings. The desktop packager stages the nine baked scenes, shaders and runtime scripts. It leaves the modelling recipes in the source project.
