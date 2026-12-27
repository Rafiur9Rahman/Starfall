# South Quay and the travelling population

_27 December 2026 · Godot 4.7.2 · Linux · INTEL(R) XEON(R) PLATINUM 8573C_

**Use the westbound walk to check scenery and the long indoor stay
to check door crossings with a save.** The last two tests follow
four separated players and a shop sale with nobody on the quay.
Read each series against its own baseline.

The most useful follow-up on a PC is the first return after waiting
inside. The revised street had 28 slow steps after crossing in 54
exits, down from 82. Save crossings still took up to 60.87 ms.
A separate return walk peaked at 108.67 ms. The traffic tests kept
four travellers active as the timetable grew from 17 to 1,041
records. The event counts agreed across the games.

## Reproduce the samples

Use separate clean archives of the Underways handoff `c375a7f`, Clover Row
`5ba2186` and Quay Stores `69e3b83`. Each sample starts a new process in a
fresh disposable profile. Import first and run the
[quay benchmark](../../tools/astra/README.md#clover-row-checks) or
[traveller check](../../room_3d/life_scale_check.gd) headless with
`--fixed-fps 60`. Alternate which build goes first for each setting and
rotate which setting starts the round. Run six rounds. This gives
36 launches per waterfront comparison and 24 for the traveller check,
96 in the main series. A further 36 launches exercise door inputs and
saves. All three checkouts use the same quay driver from `69e3b83`.
Its Git blob ID and the individual trials are recorded in the
linked files. The two sets of Clover Row measurements provide a check on how much
this computer varies from one series to another.

All table timings are elapsed milliseconds unless labelled in seconds.
Each percentile is the median of that statistic across six trials.
Worst is the largest individual interval across all six. Counts over
16.67 ms are totals across six runs. Other game checks and rendering
were idle during the measurements. The shared Cloud CPU can still pause
a process. These numbers exclude GPU, display, audio and network costs.
Software renders were collected separately for visual review.

## Following the waterfront

The [driver](../../tools/starfall/quay_bench.gd) stages a solo game at
14:00 with seed 84231. The first sample starts at (22, 101) after 120
warm-up steps. Scripted feet and camera move at 6.5 m/s. Go east along
the promenade to Clover (692 ticks), west to the store (456), back
north and east again (1,393). Stage the player outside each available
door, settle for another 120 steps and sample 100 steps starting
at the call to place the player inside. On Quay Stores use
`--shop-first` after the argument separator in rounds 2, 3 and 6.
The earlier games skip any room they lack. This measures changing
the visible scene, the camera and initial frames. It omits the ordinary
latch walk and the save normally made at a crossing. Regular timed
autosaves during the outdoor walk remain enabled. In a separate trace the
return leg saved near tick 533. Scene ready measures switching to the
game scene after launching Godot, before the requested distance is set.
The detail label identifies the trial it came from. Builds count
completed detail jobs. Peak cells count the local stream’s active cells.

| Comparison | Build | Detail | Scene ready, seconds | First cottage tick, ms | First shop tick, ms |
| --- | --- | --- | ---: | ---: | ---: |
| Housing | `c375a7f` | Low | 7.76 | — | — |
| Housing | `5ba2186` | Low | 8.64 | 10.26 | — |
| Housing | `c375a7f` | Medium | 8.21 | — | — |
| Housing | `5ba2186` | Medium | 8.86 | 16.74 | — |
| Housing | `c375a7f` | High | 8.08 | — | — |
| Housing | `5ba2186` | High | 8.58 | 13.93 | — |
| Trade | `5ba2186` | Low | 8.71 | 15.46 | — |
| Trade | `69e3b83` | Low | 8.66 | 9.32 | 10.64 |
| Trade | `5ba2186` | Medium | 8.56 | 9.36 | — |
| Trade | `69e3b83` | Medium | 8.74 | 11.73 | 10.10 |
| Trade | `5ba2186` | High | 7.89 | 9.49 | — |
| Trade | `69e3b83` | High | 8.75 | 10.31 | 8.85 |

### Housing

[Raw runs](2026-12-27-clover-row.jsonl) · `c375a7f` compared with `5ba2186`

| Detail | Trip | Revision | p50 | p95 | p99 | Worst | >16.67 ms | Peak cells | Builds |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Low | First east | `c375a7f` | 1.788 | 3.666 | 4.869 | 24.057 | 6 | 30 | 7 |
| Low | First east | `5ba2186` | 1.896 | 3.468 | 4.746 | 32.560 | 4 | 30 | 7 |
| Low | First west | `c375a7f` | 1.965 | 3.572 | 4.978 | 23.091 | 1 | 28 | 0 |
| Low | First west | `5ba2186` | 1.816 | 3.683 | 5.031 | 49.064 | 2 | 28 | 0 |
| Low | Return | `c375a7f` | 1.925 | 3.779 | 5.449 | 31.464 | 5 | 31 | 16 |
| Low | Return | `5ba2186` | 1.899 | 3.762 | 5.274 | 80.000 | 3 | 31 | 16 |
| Low | Clover threshold | `5ba2186` | 0.741 | 1.716 | 2.723 | 25.365 | 2 | 28 | 0 |
| Medium | First east | `c375a7f` | 1.631 | 2.859 | 4.652 | 63.602 | 1 | 54 | 1 |
| Medium | First east | `5ba2186` | 1.637 | 3.445 | 5.094 | 14.662 | 0 | 54 | 1 |
| Medium | First west | `c375a7f` | 1.867 | 3.788 | 6.614 | 60.220 | 12 | 49 | 2 |
| Medium | First west | `5ba2186` | 1.911 | 4.159 | 6.356 | 37.459 | 7 | 49 | 2 |
| Medium | Return | `c375a7f` | 1.863 | 3.792 | 5.587 | 19.858 | 1 | 55 | 8 |
| Medium | Return | `5ba2186` | 1.754 | 4.564 | 6.207 | 83.582 | 11 | 55 | 8 |
| Medium | Clover threshold | `5ba2186` | 0.664 | 1.750 | 2.646 | 27.476 | 3 | 46 | 0 |
| High | First east | `c375a7f` | 1.583 | 3.295 | 4.813 | 26.743 | 3 | 140 | 0 |
| High | First east | `5ba2186` | 1.861 | 3.638 | 5.490 | 14.314 | 0 | 140 | 0 |
| High | First west | `c375a7f` | 1.632 | 3.329 | 4.672 | 8.447 | 0 | 126 | 2 |
| High | First west | `5ba2186` | 2.057 | 4.662 | 6.332 | 33.251 | 2 | 126 | 2 |
| High | Return | `c375a7f` | 1.673 | 3.520 | 5.168 | 12.644 | 0 | 140 | 2 |
| High | Return | `5ba2186` | 2.019 | 4.620 | 6.022 | 71.356 | 6 | 140 | 2 |
| High | Clover threshold | `5ba2186` | 0.744 | 2.332 | 3.462 | 93.286 | 2 | 125 | 0 |

### Trade

[Raw runs](2026-12-27-quay-stores.jsonl) · `5ba2186` compared with `69e3b83`

| Detail | Trip | Revision | p50 | p95 | p99 | Worst | >16.67 ms | Peak cells | Builds |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Low | First east | `5ba2186` | 1.772 | 4.303 | 6.132 | 30.268 | 7 | 30 | 7 |
| Low | First east | `69e3b83` | 1.635 | 3.439 | 4.892 | 13.825 | 0 | 30 | 6 |
| Low | First west | `5ba2186` | 1.880 | 3.891 | 5.047 | 13.867 | 0 | 28 | 0 |
| Low | First west | `69e3b83` | 1.654 | 3.152 | 4.429 | 11.597 | 0 | 28 | 0 |
| Low | Return | `5ba2186` | 1.944 | 4.279 | 5.976 | 95.411 | 4 | 31 | 16 |
| Low | Return | `69e3b83` | 1.670 | 3.305 | 4.893 | 35.121 | 2 | 31 | 16 |
| Low | Clover threshold | `5ba2186` | 0.783 | 1.851 | 3.371 | 31.212 | 2 | 28 | 0 |
| Low | Clover threshold | `69e3b83` | 0.653 | 1.411 | 2.197 | 24.476 | 1 | 28 | 0 |
| Low | Quay threshold | `69e3b83` | 0.640 | 1.469 | 2.797 | 16.682 | 1 | 27 | 0 |
| Medium | First east | `5ba2186` | 1.524 | 3.454 | 4.541 | 106.761 | 3 | 54 | 1 |
| Medium | First east | `69e3b83` | 1.958 | 3.931 | 5.241 | 15.516 | 0 | 54 | 1 |
| Medium | First west | `5ba2186` | 1.617 | 3.673 | 5.848 | 60.599 | 6 | 49 | 2 |
| Medium | First west | `69e3b83` | 2.474 | 5.495 | 7.892 | 26.736 | 2 | 49 | 0 |
| Medium | Return | `5ba2186` | 1.915 | 3.867 | 5.499 | 24.517 | 2 | 55 | 8 |
| Medium | Return | `69e3b83` | 2.351 | 5.474 | 8.018 | 108.668 | 5 | 55 | 8 |
| Medium | Clover threshold | `5ba2186` | 0.855 | 1.881 | 3.501 | 45.279 | 2 | 46 | 0 |
| Medium | Clover threshold | `69e3b83` | 0.921 | 2.056 | 3.877 | 36.172 | 1 | 47 | 0 |
| Medium | Quay threshold | `69e3b83` | 0.863 | 2.067 | 3.533 | 21.926 | 2 | 50 | 0 |
| High | First east | `5ba2186` | 1.598 | 3.322 | 4.761 | 7.612 | 0 | 140 | 0 |
| High | First east | `69e3b83` | 1.776 | 4.073 | 5.274 | 10.841 | 0 | 140 | 0 |
| High | First west | `5ba2186` | 1.656 | 3.095 | 4.894 | 7.547 | 0 | 126 | 2 |
| High | First west | `69e3b83` | 1.916 | 4.197 | 5.277 | 15.266 | 0 | 126 | 2 |
| High | Return | `5ba2186` | 1.694 | 3.553 | 4.925 | 11.543 | 0 | 140 | 2 |
| High | Return | `69e3b83` | 2.005 | 4.225 | 6.095 | 85.955 | 1 | 140 | 2 |
| High | Clover threshold | `5ba2186` | 0.624 | 1.256 | 2.955 | 20.722 | 1 | 125 | 0 |
| High | Clover threshold | `69e3b83` | 0.716 | 1.947 | 2.720 | 36.950 | 1 | 125 | 0 |
| High | Quay threshold | `69e3b83` | 0.672 | 2.014 | 3.276 | 13.565 | 0 | 128 | 0 |

### What changed on the walk

| Series | Version | Sample | Steps | Over 16.67 ms | Worst, ms | At |
| --- | --- | --- | ---: | ---: | ---: | --- |
| Housing | `c375a7f` | Walk | 45,738 | 29 | 63.60 | Medium · first east · tick 255 |
| Housing | `5ba2186` | Walk | 45,738 | 35 | 83.58 | Medium · return · tick 971 |
| Housing | `5ba2186` | Placed inside | 1,800 | 7 | 93.29 | High · clover threshold · tick 1 |
| Trade | `5ba2186` | Walk | 45,738 | 22 | 106.76 | Medium · first east · tick 435 |
| Trade | `5ba2186` | Placed inside | 1,800 | 5 | 45.28 | Medium · clover threshold · tick 1 |
| Trade | `69e3b83` | Walk | 45,738 | 10 | 108.67 | Medium · return · tick 646 |
| Trade | `69e3b83` | Placed inside | 3,600 | 6 | 36.95 | High · clover threshold · tick 1 |

To make a paired check, take the median of the three outdoor p95s
in each launch. Subtract the earlier game’s result in the same round
and setting. The following table shows all 18 pairs per series. A
positive difference means the later game took more time per step.

| Series | Median change, ms | Pairs faster | Pairs slower | Even |
| --- | ---: | ---: | ---: | ---: |
| Housing | +0.190 | 7 | 11 | 0 |
| Trade | +0.401 | 8 | 10 | 0 |

### Does the first room matter?

Each room came first three times at each setting on the combined game.
Times here are just the first indoor interval in each trial.
The last column counts all late steps in the three 100-step visits.

| Detail | Room | Order | First tick, median ms | First tick, worst ms | Steps over 16.67 ms |
| --- | --- | --- | ---: | ---: | ---: |
| Low | Clover | First | 8.82 | 24.48 | 1 |
| Low | Clover | Second | 9.82 | 10.77 | 0 |
| Low | Quay | First | 13.59 | 16.68 | 1 |
| Low | Quay | Second | 9.85 | 10.36 | 0 |
| Medium | Clover | First | 11.49 | 11.96 | 1 |
| Medium | Clover | Second | 16.00 | 16.24 | 0 |
| Medium | Quay | First | 20.09 | 21.93 | 2 |
| Medium | Quay | Second | 8.75 | 11.39 | 0 |
| High | Clover | First | 11.74 | 36.95 | 1 |
| High | Clover | Second | 8.25 | 12.73 | 0 |
| High | Quay | First | 11.51 | 13.56 | 0 |
| High | Quay | Second | 7.84 | 9.86 | 0 |

The two approaches include the same peak number of active cells in
both games at each setting. Quay Stores had no steps over 16.67 ms
on the first eastbound leg. On the first westbound leg at Medium,
the number of late steps dropped from six to two and detail jobs from
two to zero. The p95 on that same leg rose from 3.67 to 5.50 ms. In
ten of the eighteen trade pairs the later build's median outdoor p95
was higher. The median paired difference was +0.40 ms.

Of ten slow outdoor steps in the combined game, five came on one
Medium return in round three, including the 108.67 ms peak at
(22.0, 106.89). The same Clover Row build recorded 35 slow outdoor
steps in one series and 22 in the other. The trials show variation
on this machine and leave the cause of those individual peaks open.

All six slow indoor steps in the combined game came during the first
room visited. Five were the initial placement interval, in both rooms
across the trials. This is a reason to check the first door after
New Game and Continue on real hardware. Three trials per order give
little information about rare pauses.

## Back to the street after a longer visit

[Raw steps](2026-12-27-quay-exits.jsonl) · Quay Stores before review
`ac14443` compared with `69e3b83`. Each trial includes a real crossing
save. The earlier 100-step indoor samples measure something different.

Each launch begins in solo play with a lease, the clock set to 14:00
and weather seed 84231. Stage the character 1.6 m inside each door.
Set a manual camera at yaw π, pitch 23° and distance 7.85 m. Wait 240
steps with no movement and verify zero active outdoor cells. Save inside.
Time the latch and the walk using the ordinary E input followed by the
forward action. The first step outside is the crossing. Keep measuring
for another 240 steps. Check the new outdoor checkpoint on disk and
ensure all requested scenery has arrived. Compare the backup byte for byte
with the original indoor save.

The 36 launches include six pairs on each setting. Alternate the order
of the builds and rotate through the three starting doors. Every launch
visits all three in turn. Times below cover the whole exit except for
the two crossing columns, which give the median and maximum for the first
step outside. Latch cells count active street cells before walking.
Each raw record includes the intervals in microseconds. The clock keeps
running between doors. The comparison includes all changes from
review. It cannot isolate the cost of the latch alone.

| Door | Detail | Game | Latch cells | Crossing | Worst crossing | Whole exit p50 | p95 | Worst | Steps over 16.67 ms |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Clover | Low | `ac14443` | 0 | 17.86 | 28.32 | 1.40 | 4.85 | 41.00 | 12 |
| Clover | Low | `69e3b83` | 9 | 15.69 | 21.62 | 1.26 | 3.51 | 21.62 | 4 |
| Clover | Medium | `ac14443` | 0 | 12.31 | 21.96 | 1.32 | 4.26 | 21.96 | 4 |
| Clover | Medium | `69e3b83` | 9 | 17.79 | 60.87 | 1.46 | 4.75 | 60.87 | 5 |
| Clover | High | `ac14443` | 0 | 16.90 | 47.30 | 1.74 | 7.69 | 47.30 | 23 |
| Clover | High | `69e3b83` | 9 | 14.30 | 39.83 | 1.42 | 5.65 | 39.83 | 16 |
| Quay | Low | `ac14443` | 0 | 13.00 | 14.54 | 1.44 | 4.73 | 30.20 | 5 |
| Quay | Low | `69e3b83` | 9 | 14.85 | 20.45 | 1.20 | 3.30 | 20.45 | 2 |
| Quay | Medium | `ac14443` | 0 | 10.88 | 19.36 | 1.30 | 4.50 | 45.81 | 18 |
| Quay | Medium | `69e3b83` | 9 | 14.52 | 30.39 | 1.48 | 4.31 | 30.39 | 2 |
| Quay | High | `ac14443` | 0 | 12.06 | 20.86 | 1.41 | 6.08 | 29.91 | 15 |
| Quay | High | `69e3b83` | 9 | 15.52 | 20.94 | 1.38 | 5.53 | 54.02 | 6 |
| Quill | Low | `ac14443` | 0 | 12.24 | 15.37 | 1.69 | 5.68 | 23.52 | 2 |
| Quill | Low | `69e3b83` | 8 | 13.71 | 24.42 | 1.50 | 4.10 | 24.42 | 1 |
| Quill | Medium | `ac14443` | 0 | 11.33 | 22.79 | 1.65 | 5.90 | 22.79 | 6 |
| Quill | Medium | `69e3b83` | 8 | 13.73 | 16.99 | 1.57 | 5.36 | 19.64 | 2 |
| Quill | High | `ac14443` | 0 | 14.18 | 27.13 | 1.98 | 8.58 | 46.77 | 14 |
| Quill | High | `69e3b83` | 8 | 11.98 | 16.33 | 1.67 | 5.72 | 26.11 | 7 |

Across all three doors, Before, Crossing and After give the number of
intervals over 16.67 ms during each stage. The last column gives the
latest step on which the street first finished loading, relative to
the crossing. All requested cells and detail jobs were ready by the
end of every run.

| Game | Steps | Before | Crossing | After | Median crossing | Last settled step at Low / Medium / High |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| `ac14443` | 17,442 | 1 | 16 | 82 | 12.53 ms | 43 / 66 / 153 |
| `69e3b83` | 17,442 | 2 | 15 | 28 | 14.47 ms | 34 / 57 / 143 |

Across the 54 matched pairs, the combined game had a lower p95
on 37 exits and a lower worst step on 32. The median crossing grew
by 1.94 ms. The highest individual step rose from 47.30 ms at
Clover on High to 60.87 ms at Clover on Medium. Both peaks were
on the crossing itself. On High at Quay Stores one step immediately
after the crossing took 54.02 ms.

After crossing, late steps fell from 82 to 28. Of the remaining
28, 26 came during the first exit after launch and 25 were at High.
The first Clover exit at High in round one alone accounted for 14.
That trial is included in all totals. On a gaming PC, try a fresh
Continue at High and stay indoors until the street unloads.

At Clover, seven
late steps three ticks outside and six at five ticks became zero
and one respectively. For the six first exits through the shop,
the median fifth step outside fell from 20.33 to 1.85 ms. These
times include streaming and other scene work. There is no isolated
measurement of save cost in this comparison. Every one of the 108
crossings kept the indoor backup and left a valid outdoor save.

### Two independent solo stories

A different three-launch check uses New Game twice, then Continue
across two title slots on Medium. One player leaves money in the till,
the other leases and furnishes Clover. The first collects and rents on
the next launch. The second buys with credit. Continue restores both
players’ homes and their separate accounts. It also checks the inactive
slot on disk. All three launches passed. The four entries with saves took
12.48–17.57 ms. Returning to the street from Clover took 28.18 ms
and from Quay Stores 29.30 ms. The two outdoor walks had three steps
over 16.67 ms in 4,590 sampled. One occurred while moving at (26.99,
127.27), taking 34.10 ms. The other two were stationary at (13, 140.85).

## Four separate observers

[Raw runs](2026-12-27-quay-traffic.jsonl) · `c375a7f` compared with `69e3b83`

The [existing fixture](2026-12-21-living-world.md#method) runs the host
scene with four actual player bodies in separate districts. The local
viewer is near Rue. Other observers stand near Bryn, Tess and Lark.
No sockets or autosaves run in this sample. First run
`res://room_3d/life_scale_check.tscn` with `-- --population 0`, then
with `-- --population 1024`. The extra journeys are synthetic and use
the same clocks and stops on six links outside all four views. Both
versions have 17 authored records in this timetable. Willa’s short
lunch break runs separately on the shop clock.

Start at 13:30 with seed 713 and warm up for 180 ticks. Sample the next
1,800 host steps, covering 30 town minutes. Then time 1,800 further
scheduler calls alone. Due entries are queue removals. Transitions count
actual changes to the journeys. Searches are new route searches in that
window. The host and scheduler rows cover successive intervals.

| Revision | Records | Scene | p50 | p95 | p99 | Worst | Due entries | Transitions | Searches |
| --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `c375a7f` | 17 | Host | 2.649 | 5.354 | 7.748 | 81.584 | 23 | 5 | 0 |
| `c375a7f` | 17 | Scheduler | 0.006 | 0.022 | 0.081 | 1.663 | 16 | 1 | 0 |
| `69e3b83` | 17 | Host | 2.826 | 5.854 | 8.195 | 100.335 | 23 | 5 | 0 |
| `69e3b83` | 17 | Scheduler | 0.006 | 0.022 | 0.083 | 3.866 | 16 | 1 | 0 |
| `c375a7f` | 1,041 | Host | 2.370 | 4.449 | 6.074 | 63.580 | 2439 | 37 | 0 |
| `c375a7f` | 1,041 | Scheduler | 0.008 | 0.103 | 0.249 | 52.733 | 2540 | 102 | 0 |
| `69e3b83` | 1,041 | Host | 3.116 | 5.991 | 8.405 | 67.718 | 2439 | 37 | 0 |
| `69e3b83` | 1,041 | Scheduler | 0.010 | 0.153 | 0.391 | 2.114 | 2540 | 102 | 0 |

Active and visible columns give means per tick. Scene bodies count all
collision-enabled CharacterBody3Ds, including unrelated town and wild
actors. Travel JSON measures just the timetable, including the temporary
traffic. No synthetic person is written into a player's save.

| Build | Journeys | Active travellers | Visible here | Scene bodies, start / end | Peak due | Probes | Scans | Travel JSON, bytes |
| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: |
| `c375a7f` | 17 | 4.0 | 1.0 | 22 / 22 | 2 | 0 | 163 | 6484 |
| `69e3b83` | 17 | 4.0 | 1.0 | 22 / 22 | 2 | 0 | 163 | 6484 |
| `c375a7f` | 1,041 | 4.0 | 1.0 | 22 / 22 | 11 | 0 | 163 | 441278 |
| `69e3b83` | 1,041 | 4.0 | 1.0 | 22 / 22 | 11 | 0 | 163 | 441278 |

In Quay Stores, adding 1,024 distant journeys kept the same four
active travellers and one visible to the local observer. Scene bodies
numbered 22 at the start and finish. In both samples the host checked
nearby grid buckets 163 times. It had no additional sleeping candidates
to probe there. The due queue grew from 23 removals to 2,439, spread
over 1,800 steps. Its busiest step had eleven removals. The timetable
data grew from 6,484 to 441,278 serialized bytes. These bytes exclude
the rest of the game and do not measure RAM or the size of a packet.

The median host p95 with 17 travellers was 5.35 ms in `c375a7f`
and 5.85 ms in `69e3b83`. With 1,041 it was 4.45 and 5.99 ms.
Five of the six larger pairs were slower in the combined game.
In those six pairs the scheduler alone handled the same 2,540
dispatches and 102 transitions, with zero route searches or
per-frame detail callbacks for distant traffic. Median scheduler
p95 rose from 104 to 153 microseconds. At normal population it
measured 22 microseconds in both.

The travel scheduler source is unchanged. The spread of the host
samples is large. For example, the earlier game measured a lower
median p95 with the extra traffic. The counts establish what work
was requested. The timings leave a possible slowdown to investigate
on a fixed PC, especially with four distant players.

### Repeat with a fixed logical CPU

[Data from 32 launches](2026-12-27-quay-cpu.jsonl)

A second Linux session constrained each fresh Godot process to the
same single logical CPU with `taskset`. This changes how threads
share time. Compare games within this session. The ordinary results
above include all the machine's available CPUs.

Use the same two checkouts, traveller fixture and fixed rate. Start
A and B with 17 journeys in the older and newer game respectively.
Start C and D with 1,041 in that same order. The eight blocks ran
ABCD, BADC, CDAB, DCBA, CDAB, ABCD, DCBA and BADC. Each condition
occupies each position twice. Every block gives a matched pair for
each population. No other game checks or rendering ran alongside.

The outer counters use Linux `/proc/thread-self/schedstat` on the
main thread before and after the host sample. They include counting
and printing. Ready measures time runnable but waiting for a CPU.
The original scene and scheduler percentile measurements are unchanged.
Each column shows the median of eight trials.

| Build | Records | Host p50 ms | Host p95 ms | Host p99 ms | Queue p95 µs | Main CPU s | Ready s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `c375a7f` | 17 | 2.159 | 3.97 | 5.377 | 21.0 | 4.376 | 0.092 |
| `69e3b83` | 17 | 2.248 | 3.963 | 5.436 | 21.0 | 4.445 | 0.086 |
| `c375a7f` | 1,041 | 2.273 | 4.321 | 5.662 | 97.5 | 4.59 | 0.092 |
| `69e3b83` | 1,041 | 2.397 | 4.908 | 6.326 | 96.5 | 5.111 | 0.099 |

For 17 journeys, four of eight pairs had a slower host p95 in
the combined game. The two medians were within 0.01 ms. With
1,041 journeys, five of eight pairs were slower. The median paired
change at the larger setting was +0.76 ms, with a range from
−0.53 to +3.91 ms. The scheduler p95 was within one microsecond
between the two games. There is still a possible whole-scene
slowdown at the larger setting. Look for it on the target PC.

An earlier trial using the same eight blocks added the test scene
one frame later. It gave 4.38 and 4.23 ms at the larger setting,
but dispatched 2,538 queue entries instead of 2,540. The figures
in the table above use the original scene start. All four local
callback counts, event totals and active bodies then matched the
normal session. Keep the two timings separate. The supplemental
JSON header identifies the timing script. The launcher added the
host during initialization, before the first process frame.

## An open counter without a nearby player

The [shop check](../../room_3d/quay_scale_check.gd) uses the same
four observers with additional traffic. Stage a lease, a mantel print, one
real bag and the honesty bell. The closest pair of observers
stood 770.1 m apart in the scene. On the map the nearest starting
point, (730, 452), is 783.5 m from the shop centre at (13, 136).

In the full suite with 529 journeys and a separate repeat with
1,041, the trip took 2,606 steps and four changes each time. The
host never showed the shop or cottage interior or posed the
customer in those steps. One bag left stock each time. The
honesty bell took 18 Copper from Willa for the keeper's till. The
display and player's wallet stayed as they were. Reopening the
ledger at the same instant made one withdrawal available. The
largest serialized owner view at a stage change was 492 bytes.
This is a state size before network transport.

These checks bound the work in the sampled scenes. A crowd arriving
together, four players in one doorway, first-time shader compilation,
hardware frame pacing and a slow network still need observation. The
separate four-process checks cover real loopback transport. Timings on
this machine give no estimate of latency across separate computers.
