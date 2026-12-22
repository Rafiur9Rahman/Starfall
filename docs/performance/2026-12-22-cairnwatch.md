# First arrivals at Cairnwatch and North Bridge

22 December 2026 · Windows · Living World 0.17.0

**Review the local build `5ec27c9` against `30c94a3`.** The earlier
build could pause on Tess, then again on Keir. At North Bridge the
horse and carriage caused a second, distinct pause. An average frame
rate hid these events. Measure the first visible frame and the entire
approach, including the preparation before a traveller appears.

## What changed

- The existing startup viewport draws the three transparent material
  types used in the traveller fade. Keeping one sample of each alive
  avoids a repeat shader compilation after the last walker finishes
  fading. The per-person opacity materials remain independent.
- A viewer approaching a traveller now starts up to 3 m before the
  37, 43 or 49 m draw boundary. The game spreads the head, outfit,
  mesh batching and limbs across four updates while the model is
  hidden. On a late join or sudden distance change it completes the
  model immediately. A collision body can still exist for a distant
  guest without assembling the model for the host.
- A single carriage is built with the dock. Both stops reuse it.
  It remains hidden without pose updates until needed. This trades a
  small amount of setup work and memory for a smoother first approach.
- The six-metre fade, routes, simulation radius, collision, controls,
  view settings, saves and network protocol are unchanged.

Across the six default display runs per build, the median time for
main scene setup plus the first 60 title frames went from 5.79 s to
5.93 s. That is about 0.13 s more at the start, including normal run
variation. It excludes process launch. This work happens before the
player starts moving.

## Matched runs

Three runs per build and route, starting in separate empty profiles.
First appearances below are medians. The slowest frame and count over
25 ms cover **all** moving frames in each set of three. Lower is better.
A 60 Hz frame lasts about 16.67 ms.

| First visible frame | Original | Fixed | Reduction |
|---|---:|---:|---:|
| Cairnwatch · Tess | 68.41 ms | 6.49 ms | 91% |
| Cairnwatch · Keir | 33.77 ms | 7.56 ms | 78% |
| North Bridge · coach | 76.81 ms | 10.71 ms | 86% |
| North Bridge · Paz | 25.54 ms | 11.14 ms | 56% |
| North Bridge · Rue | 12.39 ms | 11.68 ms | 6% |

The slowest frame anywhere in the three Cairnwatch sprints went from
69.05 to 11.68 ms. At North Bridge it went from 77.71 to 16.69 ms.
This includes the first work on each hidden model.

| Six-road test | Tess (ms) | Keir (ms) | Slowest moving frame (ms) | Frames over 25 ms |
|---|---:|---:|---:|---:|
| High at 60 fps · original | 65.01 | 43.52 | 65.11 | 6 |
| High at 60 fps · fixed | 17.28 | 17.01 | 23.35 | 0 |
| High uncapped · original | 50.17 | 25.07 | 62.91 | 5 |
| High uncapped · fixed | 6.05 | 8.01 | 15.41 | 0 |
| Low uncapped · original | 29.18 | 26.74 | 35.65 | 6 |
| Low uncapped · fixed | 4.60 | 5.14 | 11.76 | 0 |

Across the six-road tests, 17 of 55,080 moving frames in the original
build took over 25 ms. No frames crossed that threshold in the same
55,080-frame test of the fixed build. The longest fixed frame took
23.35 ms. This is a reduction in the largest pauses. Typical frame
times varied between runs and some frames still exceeded 16.67 ms.

## How to repeat

Windows, Ryzen 7 7800X3D and GeForce RTX 4080 SUPER. Godot 4.7.2
Compatibility with dummy audio. Each trial used one hidden game
process. Old and fixed packs alternated in the order AB, BA, AB.
The Godot console runner loaded each exported Windows PCK and the
same driver for a given route. This measures the gap between rendered
frames on the PC, including any wait for presentation. It does not
measure physical controller latency or the exact time a screen lit up.

1. Close other tests. Use a disposable `StarfallChecks-` profile per
   run. Follow the [frame route instructions](../../tools/astra/README.md)
   with the absolute path to the driver from `5ec27c9` for both packs.
2. At the default 1280 × 720 display settings pass
   `-- --arrivals --realtime`. Repeat with `--bridge`. Each trip starts
   at 08:54 on High with a manual camera. The virtual left stick and
   B drive the player through normal movement and collision. The driver
   records the first visible frame of each target before drawing and
   writes its index and interval after the sprint.
3. Use `--highroads` for the fixed six-road route. The test requests
   1920 × 1080. Godot reported a 1920 × 1061 client area. Use VSync
   off and either the 60 fps real-time limit on High or fixed 60 Hz
   simulation steps without a render limit on High and Low. The driver
   positions the player along the same paths each time. Include the
   valley, forest, trail, port, mill and summit segments. Exclude the
   title, start and artificial jumps between routes. This gives 6,120
   moving frames per pass. A read-only observer recorded the first
   visible frame of Tess and Keir using the same pre-draw count.
4. The local playtest folder includes `Frame-times.html` and the
   30 CSV traces. In `Measurements/Summary.csv` each data row index
   starts at zero after the header. The approach window covers the
   preceding 0.6 s of play and three subsequent frames. Intervals in
   each trace are in microseconds. The summary uses milliseconds.

## Other checks

- 281 scripts compiled, 656 files passed resource checks and the 3D
  scene check passed. All 51 game suites passed, including 4,768
  counted checks and the lodge check. Traffic covers approach, retreat,
  distance changes and hidden assembly. Coach checks include reuse of
  the same carriage through a full shift.
- All seven local four-player ENet scenarios passed. The exported
  PCK also passed four-player Living World checks including reconnects
  and host restarts. Source and PCK each passed 303 targeted checks
  plus 64 controller start and resume assertions. The native Windows
  build passed menu, solo and resume checks.
- The visual check saved 57 images including coach cutaway and three
  opacity levels. Separately, 12 matched views of Cairnwatch from the
  two packs had at most 0.0025% of pixels above eight levels of
  luminance difference per frame. No screenshot capture ran during
  timing.

## Limits

A separate earlier diagnostic found four groups of delayed frames
near GPU clock changes during a 60 fps run. The scenery queue recorded
no work in those frames. That correlation does not establish a driver
fault. No power plan, GPU setting or global frame cap was changed.
A physical controller, cold driver caches on other machines and
internet multiplayer still need independent playtesting.
