# Starfall first visits · 21 December 2026

[Development log](../STARFALL_DEV_LOG.md) · [All six launches](2026-12-21-peaks.csv) · [Paced routes](2026-12-21-paced.csv) · [How to repeat the measurements](../../tools/astra/README.md#first-visit-frame-timings)

The first trip through the capital could hitch even when the rest of a
session felt smooth. On this PC the old first yard visit took about
128 ms at its worst. The second visit in the same process took about
15 ms. That difference fits the report that the recording looked
smoother than the initial playthrough.

## Frame times in milliseconds

Each cell is the median of the highest frame time in the named part of
the first lap across three fresh launches. The second yard entry uses
lap two. Lower is better.

| Part of the route | 0.15.0 | 0.15.1 |
| --- | ---: | ---: |
| Leave the Sleeping Stag | 43.1 | 28.0 |
| Market, roads and harbour | 33.9 | 11.6 |
| Change to rain at the quay | 66.3 | 8.4 |
| Enter North Bridge training | 127.8 | 12.9 |
| Hold the staff trigger | 33.7 | 9.6 |
| Equip the Item Box bow | 30.3 | 12.9 |
| Equip the sword | 16.6 | 13.1 |
| Return to the yard on lap two | 14.7 | 11.3 |

For the 6,297 movement and weapon frames per launch, the typical frame
took 4.4 ms before and 4.5 ms after. The 99th percentile was 7.6 and
7.4 ms. Across the 18,891 frames per version, 23 old and one new frame
exceeded the 16.67 ms budget. That one bow frame took 20.6 ms. These
counts exclude the transitions, which have their own rows above. One
rain change cost 30.2 ms. A short pause on the first doorway remains.

## Playing at a 60 fps cap

For the morning trip, the count above 25 ms dropped from 13 to 2
in 2,699 gameplay frames. The door cost 39.6 ms and a frame during
the staff release cost 25.9 ms. The old first door frame took 104.3 ms.

For the direct shortcut from the lodge, the count dropped from 11 to 2
in 1,020 gameplay frames. The yard entrance took 32.7 ms and equipping
the staff took 37.4 ms. The old first visit took 127.8 ms.

These are single launches of each route and version with a 60 fps cap.
The times include pacing waits. Title and new-game setup are excluded.
They help locate interruptions under normal frame pacing.

## What changed

- Prepare the six shared animation tracks and fit the sparring partner
  before the player reaches the yard. Keep the partner hidden and the
  yard idle until needed. Each active fighter reuses visual effects and
  audio players across weapon changes, clearing old trails and sounds.
- Prepare the walking grid after the town colliders exist. Exercise
  rain, umbrella, spell, glint, water and minimap materials on the small
  loading viewport. Split expensive road and stable details into smaller
  jobs. Reuse bridge stones and planters in repeated groups.
- Bake the six fixed starting cards from the current Godot models.
  Keep the large rotating character live. In a separate controller
  replay, opening the creator took 112.6 ms with seven live models
  and 28.9 ms with one live model and the six saved cards. This is
  a single comparison, separate from the table.

The tradeoff is a longer load. Median scene setup rose from 3.12 s to
3.84 s and the first draw rose from 0.42 s to 0.60 s. That places about
0.9 s of extra work at startup. A quiet first walk was the priority.

## Test conditions

Godot 4.7.2 on Windows, GeForce RTX 4080 SUPER, driver 610.88,
OpenGL Compatibility, High view distance, Manual camera. The measured
window was 1920 × 1061. The same script ran on the previous version
(d044fb6) and this update (f749d69) in separate processes with new profiles.
VSync was disabled and audio used the dummy driver. The OS and driver
caches were left intact. The fixed simulation step advances time at
60 ticks per second while rendering as fast as possible. The CSV records
wall time between consecutive completed draws, including CPU work and
the rendering submission interval.

The script walks out with an input action, moves through repeatable
street positions, switches weather, visits the yard and uses all three
weapon types. A separate test sends controller events through the menu
and combat inputs. These runs cannot measure a particular controller,
display presentation, speaker quality or an internet connection.
The optional local frame log can help identify a different hitch on a
real playthrough. Exit normally to flush its bounded in-memory history.
