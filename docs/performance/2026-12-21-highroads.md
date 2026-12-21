# Highroads · 21 December 2026

The question was whether the longer road could cross into open country
without losing the traveller, triggering an encounter or repeatedly loading
the entire region. These are local measurements on the development PC.
The [route guide](../STARFALL_HIGHROADS.md) lists distances and controls.

## Traversal

| Test | Result |
| --- | --- |
| Road survey | 12,435 capsule sweeps along road centres and both shoulders |
| Foot travel | 10,618.3 m over 86,711 physics ticks in two controller trips |
| Riding | 10,643.8 m over 43,555 ticks, including both summon and dismount checks |
| Ground alignment | Worst vertical difference rounded to 0.0000 m for both routes |
| Uninterrupted run to Bess | 1,077.65 m of movement in 146.32 s. The surveyed centre line measures 1,079.92 m. Maximum offset 0.55 m. No encounter. |
| Wilderness routing | 900 seeded, walkable positions to Three Ways. Mean 1.64 ms, maximum 17.74 ms in the last trial. A separate run reached 21.40 ms. |

The long tests drive the left stick and sprint. There is a fresh start
between itineraries, with supplies replenished between roads to isolate
movement. A jam, unexpected equipment or height discontinuity fails the
route. Route lengths include bends and repeat one road. They do not measure
unique road length. The ten additional stone roads measure 9,226.99 m
between their survey endpoints. A route from the inn also includes the
streets to the gate.

## Moving frames

The rendered survey used Windows, Godot 4.7.2, OpenGL Compatibility, an
RTX 4080 SUPER and a 1,920 × 1,061 drawable window. High view distance,
manual camera, no VSync, muted audio. Each pass recorded 7,320 frames.
The table covers 6,120 moving frames in each pass, nearest lower rank
on the sorted wall times. The two passes follow the same points. One
advances a fixed 60 Hz simulation as fast as the renderer can go. The
other uses real time capped at 60 fps and includes the frame limiter.

| Run | Median | 95th | 99th | Slowest | Above 25 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Fixed step, uncapped | 4.51 ms | 5.75 ms | 6.56 ms | 11.30 ms | 0 |
| Real time, 60 fps | 16.67 ms | 17.75 ms | 18.58 ms | 22.64 ms | 0 |

| Approach | Frames | Uncapped 99th | Real-time 99th | Real-time peak |
| --- | ---: | ---: | ---: | ---: |
| Northern valley | 874 | 6.73 ms | 19.01 ms | 22.24 ms |
| Bellwood forest | 939 | 6.08 ms | 18.62 ms | 22.64 ms |
| Ashwood trail | 1,148 | 6.39 ms | 18.09 ms | 18.89 ms |
| South Quay | 981 | 5.92 ms | 18.39 ms | 19.59 ms |
| Suncrest | 997 | 7.40 ms | 18.46 ms | 19.79 ms |
| Approach to Cairnwatch | 1,181 | 6.51 ms | 18.65 ms | 19.69 ms |

The main scene took 4.41 s and 4.05 s to initialise respectively. The
first title frame took up to 671 ms. Starting the character took up to
44 ms on an individual frame. There are 180 stationary frames after an
artificial reposition to each distant start. The worst such frame took
31.91 ms uncapped and 41.27 ms capped. These loading, title and new-game
samples are separate from travel. A manual waypoint search can still
take longer than one 60 Hz frame.

The first forest tests identified a spike when constructing orchids,
stones and a nest. The fixed-step forest pass spent 10.56 ms in the
orchid job alone. A separate capped run peaked at 30.74 ms on the same
stretch. The game now reuses the static flower and clearing meshes.
In the later fixed-step and capped passes the largest moving scenery
jobs were 2.97 ms and 4.40 ms. The median was 1,193 draw calls and the
maximum 1,396 across the two passes. These comparisons include other
layout changes. They are a useful check on the affected stretch and give
no guarantee for another GPU, laptop or a busy host.

## Reproduce

Use the temporary environment in [Repeat the checks](../STARFALL_HIGHROADS.md#repeat-the-checks).
Run each command in a separate disposable profile or copy `frames.csv`
from the profile between passes. It is written under
`Godot/app_userdata/Oracle Inc` within that profile on Windows.

```powershell
& $engine --windowed --resolution 1920x1080 --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://tools/starfall/frame_route.gd -- --highroads
& $engine --windowed --resolution 1920x1080 --disable-vsync --audio-driver Dummy --max-fps 60 --script res://tools/starfall/frame_route.gd -- --highroads --realtime
```

This rendering test moves the camera and player through predetermined
samples for repeatable sight lines. Use the independent `--tour` and
`--ride` checks for collision and actual controller movement. The
`--stress` check routes the 900 wilderness pins. A player should still
test the pacing on a physical controller.
