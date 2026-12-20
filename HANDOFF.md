# Starfall 3D handoff

_Last updated 20 December 2026 · Godot 4.7.2 · 0.14.0 source playtest · protocol 30_

## Open the Phase 2 checkpoint

The branch [phase2/suncrest-road](https://github.com/Rafiur9Rahman/Starfall/tree/phase2/suncrest-road)
starts at `1c3568fbfd196e545546ffad121ef448c3aa6651`. This is a source
checkpoint. The 0.13.0 ZIPs, desktop shortcut and [illustrated town
guide](docs/reference/Starfall-0.13.0-Town-guide.html) predate this road.

For the private Cloud playtest ZIP, extract `Starfall-Suncrest-source.zip`
into a new folder and read `START-HERE.txt` beside `project.godot`. It
contains the game source and audio credits. Godot is required. The tests,
planning library and Git history are on the branch.

To use the full branch from the existing Git checkout on the PC, fetch it
and put a detached copy alongside it. Use a new folder name if this one
already exists.

```powershell
git fetch --no-tags origin refs/heads/phase2/suncrest-road
git worktree add --detach ..\Starfall-Suncrest FETCH_HEAD
Set-Location ..\Starfall-Suncrest
```

**Protect the original games.** Both checkouts use the same player directory
by default. Close Starfall and back up the whole
`%APPDATA%\Godot\app_userdata\Oracle Inc` directory, including the visitor
key, before opening an old save. Older builds cannot read upgraded saves.
For normal play, import this folder’s `project.godot` into Godot **4.7.2**
and press **F5**. The main scene is `room_3d/room.tscn`. **New Game**
creates another solo slot.

For a first look with an empty profile, run the following in a **new
PowerShell window** in the Suncrest folder. This redirects game data
only for that shell and its children. Reuse the last command in the same
window to test a restart. The throwaway saves stay under the printed
temporary path. Close the shell when finished.

```powershell
$godot = Join-Path $HOME "Desktop/Godot_v4.7.2-stable_win64_console.exe"
$testHome = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ("StarfallChecks-" + [guid]::NewGuid()))
$env:APPDATA = $env:LOCALAPPDATA = $testHome.FullName
$testHome.FullName
& $godot --headless --path . --import
& $godot --path .
```

## First walk to Suncrest

1. Pick either background or decide later. Take the key, go downstairs
   and leave The Sleeping Stag. Follow the teal banners past the guild.
   **North Bridge** is separate from Market and Willow and from Windmill Farm.
2. Press **A / E** at the notice to mark **Suncrest Oven** or just walk.
   Open **View / M**, then **LB / −** once for the whole road. Try **B / Esc**
   to close. The blue lamp still belongs to Nell’s optional job.
3. Walk between the sheep at 70 m. At 155 m take the right-hand cart
   lane. Look for the trough at 250 m. Follow the wheat uphill to the
   striped stalls and the oven at 360 m. The white sails turn above it.
4. Talk to **Bess**, the miller. Take the sack or leave it. The optional
   bread choice is separate. On the way back, take the **west** lane
   from the trough, on the right when facing town. Sit by the pond.
   Stand, quit and continue there to check the hillside save.
5. Walk back across the span and hand the flour to the innkeeper at
   **reception**. Check that you receive **1 Gold** only once. Rooms and the original
   jobs are still available. The journey is free with an empty wallet
   and works with a full Item Box.

See the [controls and scripts](room_3d/README.md), [eight-phase plan](docs/STARFALL_RELEASE_PLAN.md),
[planning library](docs/reference/README.md) and [development log](docs/STARFALL_DEV_LOG.md).

### Capital regression route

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

On this branch the save schemas are story **21** and hosted **20**.
Connect matching protocol **30** clients. A 0.13.0 save (20/19) gains an
unclaimed flour order. The address, bread choice, handoff and pay are
private to that traveller. The host keeps each player's key, luggage,
wallet, work and personal conversations
along with public changes. The first patch stays visible when its maker
leaves. Dinner orders and unconfirmed trades expire. Horse ownership and
Item Box capacity persist. One old Coin converts once to 100 Copper.
The original solo file is slot 1. Numbered saves use `starfall_market_N.json`.
The host runs the town for up to three guests. Use matching clients on
a trusted private network. Keep the existing `Oracle Inc` profile directory
and visitor key. A previous installation cannot read an upgraded save.
Keep the old checkpoint when moving between releases.

### Verified in Cloud

The [development log](docs/STARFALL_DEV_LOG.md) lists the game and test
commits. A clean import passed all 35 suites. The main route measured
360.08 m. Walking from the notice to Bess took 136.22 seconds under
scripted input. The return test restarted at Quiet Bank and finished
the delivery at reception. The staged game read solo and hosted saves
written by the original 0.13.0 code and preserved their backups.
Four ENet players split across the region. The courier reconnected on the
road and kept the same progress after a host restart and slot change.

### What still needs a human playthrough

Cloud checks used Linux Godot 4.7.2, scripted controls, Mesa software
rendering and actual ENet peers on the same machine. Try the close camera,
fork readability, controller prompts, quiet-bank return and field climb
on the target PC. Compare Manual and Assisted, Low and High, and listen
in rain and at sunset. Check a physical pad and two computers on a
trusted network. Native Windows and macOS packages for 0.14.0 have not
been built or tested.

The 300 × 210 m capital keeps its bounds. The new land runs north in a
66 m strip, with two paths, the village and its exterior mill. The other
six settlements remain planned. The ferry passes under Willow and Market.
Passenger service, new interiors, combat and dungeons stay outside this trip.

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
Add `--all` to run all 35 suites through the same server. The CLI
equivalents also work in an older chat without the named tools.

From the project folder on Linux or Windows, use the [portable checks](tools/astra/README.md#portable-checks) in disposable profiles. The source migration needs the base commit locally.

```powershell
node tools/astra/check.mjs journey
node tools/astra/check.mjs suncrest
node tools/astra/check.mjs all
node room_3d/party_check.mjs --suncrest
node room_3d/party_check.mjs
python -B tools/starfall/test_source_upgrade.py
```

For a future desktop build, use Python 3.11 or later and the Godot 4.7.2 console
executable on the Desktop. These paths work on the development PC. If
the temporary download is cleared, download the [official 4.7.2 templates](https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz)
again and point `$templates` to the archive. The builder checks its SHA-256
and extracts the required templates in a disposable profile.

```powershell
$python = Join-Path $HOME ".cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe"
$templates = Join-Path $HOME "AppData/Local/Temp/StarfallExports-4.7.2/Godot_v4.7.2-stable_export_templates.tpz"
& $python -B tools/starfall/build_desktop.py --templates $templates
& $python -B tools/starfall/test_desktop.py build/Starfall-0.14.0-Windows-x64.zip build/Starfall-0.14.0-macOS-Universal.zip --party
```

The optional `--party` flag requires Node. It connects four Windows Godot
instances on loopback using both exported data packs, switches the host
to the other pack on restart and verifies each guest's restored progress.
Omit the flag for a quick launch and upgrade check.

See [the Starfall file map and tests](room_3d/README.md#development-notes)
and the [controller routes](tools/astra/README.md) for focused checks.

The desktop checker tests the 0.13.0 and 0.12.0 Windows archives when
available in `build/`. Pass `--previous` explicitly for 0.11.1. It checks
each digest and uses the matching game to make solo and hosted saves.
It checks wallets, retained items, four visitors, backups and a second
load with both new packs. Mac game data runs through Windows Godot for
this test. Gatekeeper and the native Mac
executable need an actual Mac.
