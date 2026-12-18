# Starfall · Part 1 · A Living Capital

A 3D fantasy RPG for one to four players. Wake up at The Sleeping Stag,
join the Adventurers’ Guild or spend the afternoon making gifts for friends.

## Play

For **0.12.0** use the matching Windows x64 or universal macOS ZIP in
`build/`. Extract the whole archive and follow **START HERE.txt**. To see
this release in pictures, open `build/Town-1-Part1/index.html` on the
development PC. These are in-game shots from separate test sessions.

On the development PC, double-click **Starfall** on the desktop or open
`D:\Programs\Starfall\Starfall.exe`. This launcher always runs the current
source using Godot 4.7.2 on the desktop. It opens directly into the game.

For a fresh Windows checkout, extract both Godot 4.7.2 Windows executables
to your desktop and run this once in PowerShell from the project folder.

```powershell
.\tools\starfall\build_launcher.ps1 -DesktopShortcut
```

You can also open `project.godot` in Godot **4.7.2** and press **F5**. The main scene is
`room_3d/room.tscn`. Choose **Character** to save a look, then **Play solo**,
**Host a game** or **Join a game**.

## Your first evening

Both backgrounds begin at The Sleeping Stag with **5 Coin** in a new life.
The choice is free. An existing character keeps their balance. Look in the
upper right during a conversation to see what you can afford.

From the title or pause menu, choose **Settings** to switch **Fullscreen**
or **Reduce motion** on or off. These choices stay on this device. **F11**
also toggles fullscreen. **Quit** is on the title screen.

Choose **Adventurer** for the blue beacon on the Northern Road or **Citizen**
to carry supper from Honey Loaf to the lodge. Each pays 4 Coin once. You can do both
in either order. **Decide later** keeps your options open. Use **F2** or
**Start** and choose **Journal** to sign up, switch jobs or stop tracking.

Collect the key beside the book, leave your bedroom and take the stairs down
to reception. Press **A / E** to open the door and push forward when
ready. The view follows the corridor and stairs. Right stick or mouse takes
over, **R3** returns behind you and **LB / RB** adjusts zoom.
You can keep your key. If you check out, another stay costs 1 Coin. Leave
or collect luggage at reception for free. The old room chest contents are
safe there.

**M / View** opens your map. Use the arrows or D-pad and **Enter / A** to
set a waypoint. **X** clears it. At a shop, face the door, open it and
walk through when ready. If a tree fills your view, the camera draws in
and eases back out when you pass it.

| Destination | What to try |
| --- | --- |
| Lantern Market | Look for Mara inside Honey Loaf if it rains. Take a seat and order with F / X. |
| Adventurers’ Guild | Read the note with F / X or open the door with E / A. Try a contract with friends. |
| Artisan Row | Go east past Central Square. Make a flower print or weave a courier bag. |
| Windmill Farm | Borrow a horse at Orchard Stables. Hold Shift / B to gallop. |
| Willow Bridge | Climb the west steps at sunset. Wait by the gold star to watch the ferry. |
| The town gardens | Meet Pella in the market and Kit on Artisan Row. Bring a journal. |
| Observatory Museum | Take a star chart to Nico at Lantern Hospital. |
| Starfall Harbour | Look for Zella and Lyra’s spare chair at Tide & Tea tonight. |
| The Sleeping Stag | Return to the cloth by the fire. Each patch has a letter tucked away. |

Walk with **WASD**, look with the **mouse**, interact with **E**, open
your bag with **I** and open the menu with **F2**. Controller players use
both sticks, **A**, **Y** and **Start**. See the [full guide](room_3d/README.md).

## Play together

Use the same release on a trusted private network. Keep the game port
off the public internet.

1. One player chooses **Host a game**. Press **F2** or controller **Start**
   to see the host's private IPv4 address.
2. Friends choose **Join a game**, enter the address and select **Connect**.
3. To return, the host chooses **Continue hosting** on the same computer.
   Friends choose **Rejoin last host**.

The host keeps the shared save. Closing the host pauses the world.
Solo progress stays separate. See [controls, saves and multiplayer](room_3d/README.md)
for details.

## Development

- [The four releases leading to Starfall 1.0](docs/STARFALL_RELEASE_PLAN.md)
- [Current status and desktop packaging](HANDOFF.md)
- [Scene and script guide](room_3d/README.md#development-notes)
- [Controller and regression checks](tools/astra/README.md)
- [Design notebook](ideas.txt), [roadmap](docs/STARFALL_ROADMAP.md) and [development log](docs/STARFALL_DEV_LOG.md)
- [Sound and music credits](room_3d/audio/SOURCES.md)

The 0.12.0 release uses party protocol **22**. Every player needs the same
release. Earlier downloads use incompatible protocols.
The existing Windows save directory remains
`%APPDATA%\Godot\app_userdata\Oracle Inc` so returning players keep their
characters, saves and guest identities.

The [historical checkpoint](https://github.com/Rafiur9Rahman/Starfall/tree/4cf2cc29463e2574bcc00a795a0129b2297d2197)
preserves the retired 2D campaign and 2.5D prototype.
