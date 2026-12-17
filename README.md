# Starfall

A 3D fantasy RPG for one to four players. Wake up at The Sleeping Stag,
join the Adventurers’ Guild or spend the afternoon making gifts for friends.

## Play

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

On your first visit, collect the key beside the book, leave your bedroom
and take the stairs down to reception. Ask the innkeeper for directions.

| Destination | What to try |
| --- | --- |
| Lantern Market | Help Mara, take lunch to Toma or visit The Starling. |
| Adventurers’ Guild | Register and take the five-apple contract with friends. |
| Artisan Row | Go east past Central Square. Make a flower print or weave a courier bag. |
| Starfall Harbour | Order tea from Juno and watch the boats from the window. |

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

- [Current status and desktop packaging](HANDOFF.md)
- [Scene and script guide](room_3d/README.md#development-notes)
- [Controller and regression checks](tools/astra/README.md)
- [Design notebook](ideas.txt), [roadmap](docs/STARFALL_ROADMAP.md) and [development log](docs/STARFALL_DEV_LOG.md)
- [Sound and music credits](room_3d/audio/SOURCES.md)

The source uses party protocol **10**. Rebuild desktop releases before
sharing with friends. Early Phase 9 downloads use an older protocol.
The existing Windows save directory remains
`%APPDATA%\Godot\app_userdata\Oracle Inc` so returning players keep their
characters, saves and guest identities.

The [historical checkpoint](https://github.com/Rafiur9Rahman/oracle-inc/tree/4cf2cc29463e2574bcc00a795a0129b2297d2197)
preserves the retired 2D campaign and 2.5D prototype.
