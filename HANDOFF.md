# Starfall 3D handoff

_Last updated 20 December 2026 · Godot 4.7.2 · 0.13.0_

## Open the current game

Double-click **Starfall** on the desktop or open `Starfall.exe` in the project
root. It runs the current source with Godot. To edit the game, open
`D:\Programs\Starfall\project.godot` in Godot 4.7.2 and press **F5**.
The main scene is `room_3d/room.tscn`. Start with the
[quick guide](README.md) and [current context](STARFALL_CONTEXT.txt).
The 14-page offline tour is in `build/Starfall-0.13.0-Town-guide.html`
on the development PC. The images are included in the HTML file.

## Part 1 · A Living Capital

The current Godot game is a Town 1 release candidate. The [eight-phase plan](docs/STARFALL_RELEASE_PLAN.md)
sets the scope. [Town research](docs/STARFALL_TOWN1_RESEARCH.md) covers
the design choices. The [development log](docs/STARFALL_DEV_LOG.md) records
the changes and checks. The next release starts at the broken bridge.

Use the matching **0.13.0** ZIPs under `build/` and party protocol **29**.
Keep the whole extracted directory together. The standalone game uses
the same profile as the development launcher on this computer. Avoid
opening the same save in two games. The [room guide](room_3d/README.md)
has controls and a script map. The older tour in `build/Town-1-Part1/` depicts version 0.12.0.

### Try this route

1. Choose **New Game**. A new character starts with 5 Gold. Take the
   key, go downstairs and check reception. Use **Continue Saved Game**
   on the title screen to see the original journey and new save side by side.
2. Walk behind a tree. Compare **Assisted** and **Manual** in Settings.
   Disable door guidance separately if desired. Open **View / M**, change
   your pin twice, then return to the street using **B / Esc**.
3. Visit Dain at Cinderbell Forge. Check the goods on the wall and the
   Item Box at his counter. At Honey Loaf, watch for Mara when it rains.
4. Eat from your Item Box, sit at Tide & Tea, and order with X / F.
   Sleep at the lodge. Collect breakfast with your room key from 07:00
   until 11:00. Check out to choose a new stay at 7 Silver or 1 Gold.
5. Use the market to earn 8 Gold for a horse. After dismounting, walk
   a little way. Use **H / D-pad Left** to recall the horse and call it
   back. Watch the ferry from the crest of either bridge at sunset.
6. Offer Nico a chart from the museum. Ask Lyra about the late shift
   after the other walkers go home. Visit the lodge tablecloth again.

### Saves and co-op

The deployed save schemas are story **20** and hosted **19**. The host
keeps each player's key, luggage, wallet, work and personal conversations
along with public changes. The first patch stays visible when its maker
leaves. Dinner orders and unconfirmed trades expire. Horse ownership and
Item Box capacity persist. One old Coin converts once to 100 Copper.
The original solo file is slot 1. Numbered saves use `starfall_market_N.json`.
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
Willow and Market bridges have steps and sloping lanes for riders.
The ferry runs under both arches. Passenger routes come later. The capital is peaceful. Suncrest,
combat, dungeons and property ownership belong to later releases.

## Commands

Rebuild the Windows launcher after cloning or moving the project.
It uses the .NET Framework compiler and both Godot 4.7.2 Windows
executables on the desktop. The generated launcher stays local.

```powershell
.\tools\starfall\build_launcher.ps1 -DesktopShortcut
```

For the [Godot MCP tools](tools/astra/README.md), open a fresh Codex chat
in the trusted Starfall folder. Run `codex mcp get oracle_godot` in that
folder to verify the configuration. Run `node tools/astra/verify.mjs` to
check the server, local documentation, a save and a controller playtest.
Add `--all` to run all 34 suites through the same server. The CLI
equivalents also work in an older chat without the named tools.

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
& $python -B tools/starfall/test_desktop.py build/Starfall-0.13.0-Windows-x64.zip build/Starfall-0.13.0-macOS-Universal.zip --party
```

The optional `--party` flag requires Node. It connects four Windows Godot
instances on loopback using both exported data packs, switches the host
to the other pack on restart and verifies each guest's restored progress.
Omit the flag for a quick launch and upgrade check.

See [the Starfall file map and tests](room_3d/README.md#development-notes)
and the [controller routes](tools/astra/README.md) for focused checks.

The builder tests the previous 0.12.0 and 0.11.1 Windows archives when
available in `build/`. It verifies each digest and uses the matching game
to make solo and hosted saves. It checks converted wallets and retained
items, four visitors, backups and a second load with both new packs. Mac game data
runs through Windows Godot for this test. Gatekeeper and the native Mac
executable need an actual Mac.
