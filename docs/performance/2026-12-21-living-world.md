# Four views of the Living World

**Four people watched four different districts.** Increasing the
timetable from 17 to 1,041 records kept four travellers in physics
and one visible to the host. The extra 1,024 journeys required 2,416
additional queue entries and zero new route searches during the
sample. They are test traffic. The game has 17 authored schedules.

## Method

The [review measurements](2026-12-21-living-world-review.jsonl)
record the CPU, Godot version, revisions and all twelve trials.
Highroads `e5b1da9` and Living World `d9bdfac` use separate Git archives
on the same Linux Cloud computer with Godot 4.7.2 headless. The latter
contains the game from private build `24134e8` plus two changes to test
tools. The [earlier series](2026-12-21-living-world.jsonl) on `9ee74ea`
is kept separately for comparison.

The fixture runs the complete host scene, including previous town
residents, creatures, four PartyPlay visitors and normal game systems.
There are no sockets or disk autosaves in this measurement. Network
tests use four separate processes outside this benchmark. The host
stands near Rue, with guests near Bryn, Tess and Lark. Positions in
metres are (45, −648), (−716, −765), (432, −1,353) and (730, 452).
The clock starts at 13:30 with weather seed 713.

Each trial starts a fresh process and profile. Three seconds of warm-up
precede 1,800 fixed 60 Hz simulation steps, equivalent to 30 real seconds
of play and half an hour on Starfall's clock. Read wall times between
process frames, excluding the time spent reading the test counters.
The 17 authored schedules include Rue, who already had a capital body
in Highroads. Extra traffic uses varied phases and walking speeds
(1.68–2.62 m/s) on six links away from all four observers. The extra
records exercise the same queue, route clocks, breaks and arrivals.
They have no rendered cast, network identity or persistent save slots.
This experiment isolates the cost of distant journeys. A guest
standing in a crowd of 1,024 would be a different experiment.

The runner rotates the four conditions across three rounds. The mean,
median and percentile columns give the median of that statistic from
the three trials. Worst is the longest single frame across all trials.
These are elapsed wall times on a shared Cloud CPU. The headless runs
do not measure graphics frame rate. Other Starfall tests and rendering
jobs finished before this series.

## Host scene

All times in milliseconds. The range in parentheses gives the lowest
and highest trial median. Bodies count every collision-enabled
CharacterBody3D at both ends of each sample, including players and
existing systems. The active column counts only regional travellers
with a physical body. Host visible counts those with a model marked
visible in the host's scene tree. This excludes static scenery,
parked vehicles and the other existing residents.

| Conditions | Bodies at start / end | Active peak | Host visible mean | Mean | Median (range) | p95 | p99 | Worst frame |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Highroads | 19 / 19 | — | — | 2.878 | 2.645 (2.262–2.813) | 4.930 | 6.347 | 103.836 |
| Living World, 17 | 22 / 22 | 4 | 1 | 3.161 | 2.892 (2.823–3.369) | 5.247 | 7.043 | 79.804 |
| 17 + 512 | 22 / 22 | 4 | 1 | 3.531 | 3.220 (2.947–3.271) | 5.895 | 7.357 | 90.577 |
| 17 + 1,024 | 22 / 22 | 4 | 1 | 3.152 | 2.830 (2.358–3.152) | 5.303 | 6.337 | 11.375 |

The 17-person game added 0.247 ms to the median and 0.317 ms to p95
in this series. Its longest frame reached 79.804 ms. A run on a
physical PC with a renderer, streaming in motion, autosaves and remote
guests is still needed to judge stutter.

The three Living World ranges overlap. The largest population had
a lower median than 529 and no frame over 16.67 ms in this sample.
In the earlier series its longest frame was 134.875 ms. Even the
unchanged Highroads baseline moved from a 3.896 ms median in the
earlier series to 2.645 ms here. Cloud timing varies too much to
infer a speedup from the extra traffic. All twelve trials matched
their earlier counterparts on body counts, event work and detail
callbacks. These counts are the more reproducible result.

## Event work

Counts were identical across the three repeats. A pop reads a due
queue entry, including spatial refreshes and obsolete entries. A
transition changes a resident's schedule. Bytes measure just the
serialised timetable using full-precision test JSON. Synthetic journeys
are never committed to a player's save.

| Records | Scans | Queue pops | Peak pops in one tick | Transitions | Route searches | Bytes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 17 | 163 | 23 | 2 | 5 | 0 | 6,484 |
| 529 | 163 | 1,234 | 7 | 27 | 0 | 223,052 |
| 1,041 | 163 | 2,439 | 11 | 37 | 0 | 441,278 |

All four nearby actors were already active after warm-up. No new
candidate in their cells needed a proximity test in this window.
There were 1,843,200 possible extra character ticks at the largest
population. The host processed 2,416 more queue entries than at 17.
Work rises with actual distance covered and decisions made.

### Timetable on its own

The same run continues for another 1,800 ticks of the timetable only.
A counter replaces the movement callback. It records every resident
who would get detailed physics. This measures the scheduler without
the town, character movement, rendering, or networking. It covers
a different interval, so its timings should not be subtracted from
the first table.

| Records | Pops | Transitions | Mean µs | Median µs (range) | p95 µs | p99 µs | Worst µs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 17 | 16 | 1 | 10.8 | 6 (6–6) | 21 | 49 | 5,016 |
| 529 | 1,274 | 56 | 24.7 | 7 (7–7) | 59 | 109 | 3,059 |
| 1,041 | 2,540 | 102 | 39.4 | 9 (8–9) | 115 | 236 | 2,762 |

Only Rue (1,464), Bryn (870), Tess (1,800) and Lark (969) received
detail callbacks. Each population made 174 proximity probes and zero
new route searches. The distant test traffic received **zero** detail
callbacks. This is warm-cache travel. Computing the 96 possible trees,
changing routes at a gate, many people arriving together, a dense local
crowd and writing a full save have different costs. This experiment
does not measure those limits or a twenty-player service.

## Reproduce

From a checkout with the Highroads base in Git history, use Godot
4.7.2, Node 22+ and tar. Run on an otherwise idle machine.

```sh
node tools/starfall/measure_living.mjs > living.jsonl
```

See the [runner](../../tools/starfall/measure_living.mjs), [fixture](../../room_3d/life_scale_check.gd),
[controller guide](../STARFALL_LIVING_WORLD.md) and [other tests](../../tools/astra/README.md#living-world-checks).
