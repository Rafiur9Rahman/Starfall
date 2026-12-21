# Four views of the Living World

## Method

The [raw measurements](2026-12-21-living-world.jsonl) record the CPU,
Godot version, source revisions and all twelve trials. Highroads
`e5b1da9` and Living World `9ee74ea` ran in separate Git archives on
the same Linux Cloud computer using Godot 4.7.2 headless. This first run
predates two changes. A disconnected visitor keeps an invitation until
another visit. An autosave between clock and street updates now settles
the same frame before writing. This fixture has no invitations or disk
autosaves.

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

The runner rotates the four conditions across three rounds. Medians
below use the three separately computed per-run metrics unless marked
as the worst single frame. They are CPU timings, independent of graphics
frame rate. No other Starfall tests or rendering jobs ran concurrently.

## Host scene

All times in milliseconds. The range in parentheses gives the lowest
and highest trial median. Bodies count every collision-enabled
CharacterBody3D at both ends of each sample, including players and
existing systems. Active and drawn columns count only regional
travellers. They exclude static scenery, parked vehicles and town
residents who already had schedules in Highroads.

| Conditions | Bodies at start / end | Active peak | Host drawn mean | Mean | Median (range) | p95 | p99 | Worst frame |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Highroads | 19 / 19 | — | — | 4.331 | 3.896 (3.286–4.141) | 7.931 | 10.853 | 167.657 |
| Living World, 17 | 22 / 22 | 4 | 1 | 3.974 | 3.693 (2.448–4.189) | 6.786 | 9.542 | 146.688 |
| 17 + 512 | 22 / 22 | 4 | 1 | 5.139 | 4.722 (2.843–4.852) | 8.713 | 13.554 | 183.146 |
| 17 + 1,024 | 22 / 22 | 4 | 1 | 4.534 | 3.962 (2.580–4.812) | 9.072 | 14.042 | 134.875 |

Trial ranges overlap. The 512-extra run had a slower median than the
1,024-extra run. There is no evidence here of a speedup over Highroads.
Long frames occurred in every condition. A physical PC run with a
renderer, streaming in motion, autosaving and real guests is still needed
to judge stutter. The more useful result is that adding distant clocks
did not increase the active body count.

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

| Records | Pops | Transitions | Mean µs | Median µs | p95 µs | p99 µs | Worst µs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 17 | 16 | 1 | 15.6 | 6 | 22 | 98 | 4,245 |
| 529 | 1,274 | 56 | 31.2 | 7 | 81 | 445 | 4,113 |
| 1,041 | 2,540 | 102 | 45.2 | 10 | 134 | 439 | 4,171 |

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
