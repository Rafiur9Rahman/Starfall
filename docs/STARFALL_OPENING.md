# The opening · 0.23.0 technical preview

The project opens `room_3d/opening.tscn`. Its native Control takes input
before loading media. It reads local options and the slot index. It has
no town, session, world clock or avatar. A fresh confirm opens the menu.
The game consumes that gesture through release. Focus loss pauses the media.

The title uses an in-game still on Low, with reduced motion or if video
is unavailable. Closing the film frees its player. Music and ambience stay
on their own buses in the menus and fade before the room opens. The menu
uses the existing character, register, settings and save validation pages.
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
with the group. Everyone needs the same build and LAN or a private network
they already share. There is no public matchmaking. The host keeps the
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
