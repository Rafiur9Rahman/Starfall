# Starfall 3D handoff

_Last updated 18 December 2026 · Godot 4.7.2 · 0.12.0_

## Open the current game

Double-click **Starfall** on the desktop or open `Starfall.exe` in the project
root. It runs the current source with Godot. To edit the game, open
`D:\Programs\Starfall\project.godot` in Godot 4.7.2 and press **F5**.
The main scene is `room_3d/room.tscn`. Start with the
[quick guide](README.md) and [current context](STARFALL_CONTEXT.txt).

## Part 1 · A Living Capital

The current Godot game is a Town 1 release candidate. The [four-part plan](docs/STARFALL_RELEASE_PLAN.md)
sets the scope. [Town research](docs/STARFALL_TOWN1_RESEARCH.md) covers
the design choices. The [development log](docs/STARFALL_DEV_LOG.md) records
the changes and checks. The next release starts at the broken bridge.

Use the matching **0.12.0** ZIPs under `build/` and party protocol **22**.
Keep the whole extracted directory together. The standalone game uses
the same profile as the development launcher on this computer. Avoid
opening the same save in two games. The [room guide](room_3d/README.md)
has controls and a script map. Open `build/Town-1-Part1/index.html` locally
for the illustrated walk around town.

### Try this route

1. Start either background in a fresh life. The upper right shows 5 Coin.
   Pick up the key, open the room, walk out and take the stairs. Check the
   leather case at reception. Only booking another stay costs 1 Coin.
2. Walk out to the market. Try circling a tree or running under an awning.
   Take over with the right stick. Select **View / M**, pin a place and
   follow the minimap. Leave the pin active while looking at the board.
3. Read the market papers and the second page of invitations. Check the
   guild note with X / F. Open a shop with A / E and walk over the mat.
   Try lunch at Honey Loaf. During a shower look for Mara by the counter.
4. Head west to borrow a horse. Visit the mill, meet Pella and Kit, or go
   to Festival Green. Ride over Willow Bridge at sunset.
   Find a table with Zella and Lyra after 21:00.
5. Talk to Safi, turn the star wheel and bring a chart to Nico. Return to
   the tablecloth at the lodge with a friend. Compare patches and letters.

### Saves and co-op

The deployed save schemas are story **16** and hosted **15**. The host
keeps each player's key, luggage, wallet, work and personal conversations
along with public changes. The first patch stays visible when its maker
leaves. Dinner orders, borrowed horses and unconfirmed trades expire.
The host runs the town for up to three guests. Use matching clients on
a trusted private network. Keep the existing `Oracle Inc` profile directory
and visitor key. A previous installation cannot read an upgraded save.
Keep the old checkpoint when moving between releases.

### What still needs a human playthrough

Try the routes above with your physical pad. Verify the feel of the
close camera and whether new players can find reception and the map
without help. The automated multiplayer check uses separate profiles
and real ENet connections on one Windows computer. A second physical
computer and native Mac launch are still outstanding. The Mac build is
ad-hoc signed without Apple notarization. Windows is unsigned.

The map remains 300 × 210 m. Public entrances work. Ordinary homes and
the windmill interior stay private. Stairs serve the lodge and museum.
Willow Bridge has a stepped path and a sloping lane for riders. Market
Bridge and the main roads stay level. The capital is peaceful. Suncrest,
combat, dungeons and property ownership belong to later releases.

## Commands

Rebuild the Windows launcher after cloning or moving the project.
It uses the .NET Framework compiler and both Godot 4.7.2 Windows
executables on the desktop. The generated launcher stays local.

```powershell
.\tools\starfall\build_launcher.ps1 -DesktopShortcut
```

From the project folder on the development PC, run the Starfall checks
and the separate four-player test in disposable profiles.

```powershell
node tools/astra/check.mjs all
node room_3d/party_check.mjs
```

For distribution, use Python 3.11 or later and the Godot 4.7.2 console
executable on the Desktop. These paths work on the development PC. If
the temporary download is cleared, download the [official 4.7.2 templates](https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz)
again and point `$templates` to the archive. The builder checks its SHA-256
and extracts the required templates in a disposable profile.

```powershell
$python = Join-Path $HOME ".cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe"
$templates = Join-Path $HOME "AppData/Local/Temp/StarfallExports-4.7.2/Godot_v4.7.2-stable_export_templates.tpz"
& $python -B tools/starfall/build_desktop.py --templates $templates
& $python -B tools/starfall/test_desktop.py build/Starfall-0.12.0-Windows-x64.zip build/Starfall-0.12.0-macOS-Universal.zip --party
```

The optional `--party` flag requires Node. It connects four Windows Godot
instances on loopback using both exported data packs, switches the host
to the other pack on restart and verifies each guest's restored progress.
Omit the flag for a quick launch and upgrade check.

See [the Starfall file map and tests](room_3d/README.md#development-notes)
and the [controller routes](tools/astra/README.md) for focused checks.

When the original 0.11.1 Windows ZIP is available in `build/`, the tester
checks its known digest and uses its real save writers. It compares the
upgraded values in both new packs, verifies the backups and opens both a
second time. Otherwise it reports a skipped upgrade check. Mac game data
runs through Windows Godot for this test. Gatekeeper and the native Mac
executable need an actual Mac.
