# The opening · 0.23.1 private playtest

[Oak and Road](STARFALL_OAK.md) keeps the 45-second picture, audio and
welcome from the 0.23.0 preview. The optional-story explanation remains
in the welcome. The film overlay now shows just the title and controls.

**New Game** opens the name and look editor. **Review character**
shows your traveller, 07:00 in Oak, 5 Gold and the whistle. **B / Esc**
returns to the editor with the draft intact. Only **Confirm & start**
enters a fresh Adventurer slot. **Continue Game** still requires selecting
an existing slot. The HUD retains Coin throughout play. Older saves
and hosted characters retain their register, appearance and possessions.

In the world, **Esc**, **F2** and **Start** open the menu. Back closes
one layer. When editing a name or address, cancelling leaves the field
first. Resuming a host keeps friends connected. Leaving is deliberate.
The film and historical Welcome export instructions below refer to the
0.23.0 branch. Use the [private 0.23.1 procedure](STARFALL_OAK.md#private-build)
on this branch.


The project opens `room_3d/opening.tscn`. Its native Control takes input
before loading media. It reads local options and the slot index. It has
no town, session, world clock or avatar. A fresh confirm opens the menu.
The game consumes that gesture through release. Focus loss pauses the media.

The title uses an in-game still on Low, with reduced motion or if video
is unavailable. Closing the film frees its player. Music and ambience stay
on their own buses in the menus and fade before the room opens. The menu
uses the character, review, settings and save validation pages.
Confirming a game sends a one-use choice through the scene tree to Party,
which owns admission, slot validation and actual play. Returning skips
the film. F6 on the room and developer shortcuts remain available.

## Rebuild the picture and sound

Use a clean imported checkout, Godot 4.7.2 standard and a graphical display.
The Linux Cloud shoot used Mesa software GL and a private X11 display.
Use Python 3, NumPy and an FFmpeg with libtheora, libvorbis and libx264.
The editing tools are separate from the game and its exports. Run from
the repo root. Point `GODOT_BIN` to the engine if needed.

```sh
python3 tools/starfall/build_title.py proof  ../opening-proof
python3 tools/starfall/build_title.py record ../opening-takes
python3 tools/starfall/build_title.py edit   ../opening-takes --movie ../Starfall-Welcome.mp4
```

Each capture needs a new directory outside the repo. It writes a log and
lossless frames there and uses a temporary StarfallChecks profile on
Linux or Windows. Inspect the half-second samples before a full shoot.
The edit replaces the files in `room_3d/opening/`. Re-import in Godot, check
the title and the fallback, and commit the runtime media and import files.
Keep the raw takes and H.264 review copy outside the repo. Credits live in
`room_3d/audio/SOURCES.md`.

`title_route.gd` runs the actual room at 60 fixed ticks per second, with
one readback every other tick. It stages cuts, weather and starting marks.
The regular rigs, world simulation and player movement supply the action.
It suppresses UI and floating labels. The camera makes no network calls.
Some shader motion and background activity can vary on a new take.

| Output time | Take |
| --- | --- |
| 0–6 s | Sunrise over Lantern Market. Only the sky accelerates. |
| 6–12 s | Walk to Mara at Honey Loaf. |
| 12–18 s | Walk over the bridge while the clock-driven ferry passes under it. |
| 18–24 s | Ride the final bend through the Suncrest fields. |
| 24–30 s | Approach the open Orchard Mine, then cast in the first gallery. The entrance unlock and gallery starting mark are staged. |
| 30–36 s | Four dressed traveller rigs use the inn's real chairs, dishes and dining poses. This is a staged supper. |
| 36–42 s | Evening umbrellas, windows and rain. |
| 42–45 s | A single continuous stars-to-dawn take runs across the loop boundary. |

There are 1,510 captured frames including 10 frames at each end of each
take for dissolves. The edit delivers 1,350 frames at 30 fps and two
stereo loops of 2,160,000 samples per channel. The two JPEGs come from
the same take, one matched to the first video frame and the other for
the still and the menu.

## Check the real opening

`node tools/astra/check.mjs opening` runs the headless title, skip, preferences,
play, return, slot preview, Continue and process restart in disposable data.
For the cinema run, set HOME and the XDG data, cache, state and config
paths to fresh, private directories under a StarfallChecks- temporary root.
Use a fresh profile for every separate graphical test. These drivers change
the temporary options.

```sh
godot --path . --windowed --resolution 1280x720 --audio-driver Dummy \
  --fixed-fps 60 --disable-render-loop --script res://tools/starfall/opening_check.gd -- --film
```

On Linux the same driver can run outside either extracted pack. Replace
`--path .` with `--main-pack /path/to/Starfall.pck` and use the absolute
path to `opening_check.gd`. The driver samples the real renderer at marked
frames, including matching frames a loop apart. The test checks video
decoding, input and scene lifetime. It cannot establish native frame
pacing, physical hotplug behaviour or how the mix sounds on speakers.

## The welcome and co-op

The menu starts with **New Game** on a fresh device or **Continue Game**
when the solo index contains a file. Opening a slot still uses the old
validation, backups and locked-save page. **Host a game** changes to
**Continue hosting** for a hosted save. **Rejoin last host** and
**Other host** appear after a successful connection.

The first panel states that the main story is entirely optional and still
in development. The compact panel moves the creator's note to its own
button. Press Right from a game choice, or choose **About Starfall** at
home or in the F2 / Start menu. **Playing together** explains setup,
rejoining and privacy. Back returns to the control that opened the page.
**Don’t show this again** is reversible and only writes to the device's
`settings.cfg` alongside accessibility options. It doesn't select an
origin, track a job, enter a save, name a traveller or start a host.

One player hosts on a trusted network. Share the displayed address only
with the group. If the host has several addresses, use LB and RB,
Page Up and Page Down or the arrows to find the one on the shared network.
Everyone needs the same build and LAN or a private network they already share. There is no public matchmaking. The host keeps the
shared checkpoint, and the town pauses when closed. Keep all four profiles
to rejoin. Each person's solo files stay separate.

`node tools/astra/check.mjs welcome` checks the production flow over two
processes. Use the same isolated graphical setup as above with
`--script res://tools/starfall/welcome_check.gd -- --pictures` for
before-play layout samples. The menu driver avoids capturing addresses.
`node room_3d/party_check.mjs --welcome` starts four real loopback peers
through the production main scene, then runs four more on the same
temporary profiles. It uses a reserved port and loopback instead of
announcing a game on a LAN. It exercises the keypad, F2 and Start, separate
device preferences, origin choices, shutdown, rejoin and changed guest
order. For the private builds use `--welcome-packs WINDOWS_PCK MAC_PCK`.

## C3 in play

**Settings → Interface** changes the size of menus, field information
and conversations, with four steps from 80% to 150% and a high contrast
switch. These use the existing device settings. Maps and other complete
sheets still fit their own content to the window. **Reduce motion** is
under **Settings**. The co-op look remains separate from solo characters.

* The gold heading at the lower left shows where you are. The line below
  follows the existing journal, local task or map pin. Its mint distance
  and the compass change as you turn or walk. On a marked route the
  arrow points to the next turn while the metres count down to the
  destination. The outdoor map or the
  current underground chart sits just above this corner.
* Read the weather, 24-hour clock, day and full purse at the lower right.
  The bowl shows fullness. The moon shows rest. Hunger can replace the
  bowl label with its countdown. In a group the nearby tag shows your
  seat, host or guest status and player count.
* A brief greeting belongs to a visible resident. Press A or E to talk.
  Use the stick, D-pad, arrows, number keys or mouse to choose. A green
  badge marks the focused controller answer. B or Esc leaves or backs
  out of a quote. Y or I opens the shop when offered. Prices and
  confirmations still come from the shop, lodging and guild code.
* A long conversation has separate controls for reading and answering.
  LB and RB, Page Up and Page Down, the page arrows or the mouse wheel
  over the text turn the page. A new page does not select a reply. The
  current passage stays in view after a resize. When a list scrolls,
  unavailable choices are skipped.
* Normal notices expire. The save warning has a separate layer and stays
  across pages until the game can save again. If it appears, keep playing
  only if you can afford to lose unsaved progress. Check storage space
  and write access before leaving. The host controls a shared save.

### How the composition works

Every frame during a conversation, the game projects the actual speaker
and player through the current lens. It reflows the cards when the speaker,
camera, scale, corners or page changes. The ordinary camera leaves room
above the speaker. When that space is narrow, the bubble can point in from
the side. A table uses a small speech mark to identify the speaker, and a
document has no tail. A gold mark follows the speaker’s job, including an envelope for Rue,
a spool for Tess and a bell for Fenn. The tab’s accessible name also
includes the written role. The speaker tab, lower panels and party tag reserve
their own space. No image of the interface is embedded in a scene.

The 1280 × 720 reception reference uses logical canvas coordinates.
The route measures the actual controls in a fresh Adventurer visit.
Only this comparison test stores the reference rectangles. Play uses
font metrics, the available view and the two projected faces.

| Element | Reference x, y | Reference width × height | Measured x, y | Measured width × height |
| --- | --- | --- | --- | --- |
| Directions | 20, 636 | 296 × 62 | 20, 636 | 296 × 62 |
| Purse and needs | 1012, 628 | 248 × 70 | 1012, 628 | 248 × 70 |
| Innkeeper speech | 262, 62 | 636 × 82 | 258, 64 | 636 × 82 |
| Reply sheet | 431, 440 | 298 × 153 | 425, 440 | 298 × 153 |

The three rows measure 47 each. The greeting is 46 high plus its 12-unit
pointer, and the interaction prompt is 51 high. The few units of horizontal
difference come from centring over the keeper in the game camera.

### Repeat the checks

Run the suites from the project root with Godot 4.7.2. Each CLI run uses
a disposable profile. Never point a capture or a test at everyday saves.

```sh
node tools/astra/check.mjs interface
node tools/astra/check.mjs dialogue
node tools/astra/check.mjs hearth
node tools/astra/check.mjs all
node room_3d/party_check.mjs --welcome
```

The interface driver enters through the production title, settings, New
Game, character and solo review. It stages the camera, places the player at
the marks and sets a few clock and balance extremes. It uses the actual
input routes for the conversation, quotes, payment and shop. With the
isolated graphical setup above, pass
`--script res://tools/starfall/interface_check.gd -- --pictures`
for the bedroom, reception and market frames. The dialogue suite adds
a deliberately long letter and a list of nineteen options. The hearth
suite checks world obstructions separately from the on-screen controls.

The four-process welcome route also places everyone at reception. Each
player sees their own room, balance and reply focus. They leave the
same conversation independently at different interface sizes. The host
checks that all four conversations opened and closed. These are loopback
sessions on the test machine. A real network and physical controllers
remain part of the owner review.

### Private desktop check

With the official matching standard templates and a graphical display,
run the following from the project root. Choose a fresh output directory
outside the checkout. The pack checks use the matching editor executable
on the build machine.

```sh
python3 -B tools/starfall/test_metadata.py
python3 -B tools/starfall/build_playtest.py --welcome --film --party \
  --templates /path/to/templates.tpz --output ../welcome-review
```

`--welcome` checks 0.23.0, protocol 41, Story 30 and hosted 29 before
staging **Starfall Welcome playtest** with its own data folder. It includes
neither the capture suite nor profiles in the game. `--film` adds a real
decoder check to source and both extracted packs. `--party` alternates
packs across peers and swaps them on restart. The ZIPs are for private
review. No signing keys, public services or release uploads are involved.
