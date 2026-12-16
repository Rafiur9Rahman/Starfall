# Final Town 1 checks · 16 December 2026

[Loading results](2026-12-16-loading.md) · [Run the checks](../../room_3d/README.md)

The first five suites passed 383 checks in isolated profiles. The four
multiplayer instances used loopback. Controller inputs were simulated in
real game windows. The fresh restore used an archive of the staged game
files with no pre-existing Godot cache. The first sandbox import reported
a safe-save error. A repeat import in a separate temporary directory with
its own Windows profile completed with zero warnings or errors. Its tests
are recorded last. The prototype suite runs both in the all-suites check
and separately, so count its 35 checks only once.

## room

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

PASS stance vertical error 0.0000 m
PASS stance horizontal error 0.0000 m
PASS swing clears ground, peak 0.188 m
PASS coat opens independently without tipping up
PASS cadence at 0.66 m/s is 1.83 steps/s
PASS walk always has a supporting foot at 0.66 m/s
PASS cadence at 2.65 m/s is 3.67 steps/s
PASS walk always has a supporting foot at 2.65 m/s
PASS cadence at 7.35 m/s is 4.00 steps/s
PASS both boots clear the ground during a run
PASS elbows flex through the running stride
PASS running corner follows travel within 5.1 degrees
PASS turn finishes on heading
PASS turn settles after stick release
PASS accelerates from rest
PASS Shift runs at full speed
PASS run blends back to walk
PASS brakes before reversing
PASS smooth half turn
PASS feet settle after stopping
PASS no distant interaction
PASS chair stops feet
PASS approach seat 1
PASS sat down 1
PASS coat and cape clear cushion 1
PASS held seat 1
PASS feet clear beside seat 1
PASS no retracing 1
PASS no drift after standing 1
PASS approach seat 0
PASS sat down 0
PASS coat and cape clear cushion 0
PASS held seat 0
PASS feet clear beside seat 0
PASS no retracing 0
PASS no drift after standing 0
PASS approach seat 2
PASS sat down 2
PASS coat and cape clear cushion 2
PASS held seat 2
PASS feet clear beside seat 2
PASS no retracing 2
PASS no drift after standing 2
PASS approach seat 3
PASS sat down 3
PASS coat and cape clear cushion 3
PASS held seat 3
PASS feet clear beside seat 3
PASS no retracing 3
PASS no drift after standing 3
PASS approach seat 4
PASS sat down 4
PASS coat and cape clear cushion 4
PASS held seat 4
PASS feet clear beside seat 4
PASS no retracing 4
PASS no drift after standing 4
PASS camera-relative movement
PASS wall move_up
PASS wall move_down
PASS wall move_right
PASS wall move_left
PASS 360 degree wrap
PASS wider default and overview
PASS wheel zooms in
PASS wheel zooms out
PASS zoom out limit
PASS lens reaches overview
PASS tilt responds at full zoom out
PASS zoom in limit
PASS lens reaches close view
PASS reset lens
PASS LB tap gives one zoom notch
PASS LB release stops zoom
PASS RB tap reverses LB
PASS hold RB reaches close limit
PASS hold LB reaches overview
PASS stick drift ignored
PASS small stick tilt makes a fine adjustment
PASS full stick accelerates into a fast orbit
PASS stick release stops without drift
PASS stick down looks down
PASS R3 centres behind character and preserves zoom
PASS reduced motion centres instantly
AUDIT failures: 0
```

## town

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

PASS no unearned permit
PASS one reading fee
PASS copy charged exactly once
PASS one purchase per delivery
PASS write checkpoint
PASS wallet, permit, location and roll restored
PASS no duplicate tip
PASS save a second checkpoint
PASS restore prior checkpoint after damage
PASS protect newer saves
PASS no spending beyond wallet
PASS free route points to the notice board
PASS evidence points back to the clerk
PASS free evidence and no overdraft
PASS rug cannot trigger door
PASS closed door stops movement
PASS hinge swings
PASS open without crossing
PASS close without crossing
PASS exit opens looking down the street
PASS held movement continues straight out of the shop
PASS walk over threshold
PASS minimap only visible outside
PASS release restores camera-relative movement
PASS door closes behind on clear ground
PASS door preserves zoom
PASS actual view stays at the chosen zoom and tilt throughout crossing
PASS fresh forward input follows the new view
PASS 167 street segments clear for passing
PASS new lamps clear the full road width []
PASS clear approach to orchard aisle
PASS clear approach to Willowbank gate
PASS clear approach to carousel
PASS clear approach to prize booth
PASS clear approach to art gallery
PASS clear approach to pottery
PASS clear approach to music circle
PASS clear approach to tea counter
PASS clear approach to harbour view
PASS carousel has a solid edge
PASS pottery has a solid edge
PASS tea counter has a solid edge
PASS clear full walking circuit for juno
PASS clear full walking circuit for kit
PASS clear full walking circuit for bram
PASS clear full walking circuit for zella
PASS clear full walking circuit for otis
PASS clear full walking circuit for lyra
PASS one resident per routine alongside all market walkers
PASS shop route to Windmill Farm
PASS shop route to Observatory
PASS shop route to Artisan Row
PASS shop route to Willowbank
PASS shop route to Festival Green
PASS shop route to Starfall Harbour
PASS bridge at -40.0 has side rail -1
PASS bridge at -40.0 has side rail 1
PASS bridge at 22.5 has side rail -1
PASS bridge at 22.5 has side rail 1
PASS south embankment blocks river entry
PASS outer road ends at (-150.0, -26.0)
PASS outer road ends at (150.0, -15.0)
PASS outer road ends at (-44.0, -90.0)
PASS outer road ends at (-11.0, 120.0)
PASS walk to x 8.0, got (7.987497, 0.0, -2.504173)
PASS minimap shows eastward travel with camera facing north
PASS minimap clears bakery interaction prompt
PASS talk to mara
PASS conversation hides minimap
PASS choice focused
PASS exit conversation
PASS minimap resumes with current objective
PASS cancel with no charge
PASS talk to mara
PASS conversation hides minimap
PASS choice focused
PASS exit conversation
PASS minimap resumes with current objective
PASS free reading
PASS walk to x 24.0, got (24.05999, 0.0, -2.504173)
PASS talk to toma
PASS conversation hides minimap
PASS choice focused
PASS exit conversation
PASS minimap resumes with current objective
PASS submit faded original
PASS walk to x 8.0, got (7.987494, 0.0, -2.504173)
PASS talk to mara
PASS conversation hides minimap
PASS choice focused
PASS exit conversation
PASS minimap resumes with current objective
PASS stall delayed
PASS walk to x 14.0, got (14.01501, 0.0, -2.504173)
PASS talk to board
PASS conversation hides minimap
PASS choice focused
PASS exit conversation
PASS minimap resumes with current objective
PASS obtain witnesses
PASS walk to x 24.0, got (23.96248, 0.0, -2.504173)
PASS talk to toma
PASS conversation hides minimap
PASS choice focused
PASS exit conversation
PASS minimap resumes with current objective
PASS resubmit with witnesses
PASS walk to x 8.0, got (8.012488, 0.0, -2.504173)
PASS talk to mara
PASS conversation hides minimap
PASS choice focused
PASS exit conversation
PASS minimap resumes with current objective
PASS open stall
PASS walk to x 11.0, got (10.97749, 0.0, -2.504173)
PASS bread stall collision
PASS talk to stall
PASS conversation hides minimap
PASS choice focused
PASS exit conversation
PASS minimap resumes with current objective
PASS Mara remembers gift
PASS walk to x 24.0, got (23.98748, 0.0, -2.572608)
PASS talk to toma
PASS conversation hides minimap
PASS choice focused
PASS exit conversation
PASS minimap resumes with current objective
PASS deliver roll to Toma
PASS walk to x 0.0, got (-0.047516, 0.0, -2.572608)
PASS reached exterior shop door
PASS outdoor LB changes the actual zoom
PASS hinge swings
PASS open without crossing
PASS minimap points home when the door is open
PASS close without crossing
PASS walk over threshold
PASS minimap only visible outside
PASS door closes behind on clear ground
PASS door preserves zoom
PASS actual view stays at the chosen zoom and tilt throughout crossing
PASS back inside near entrance
PASS home checkpoint
PASS hinge swings
PASS open without crossing
PASS close without crossing
PASS exit opens looking down the street
PASS walk over threshold
PASS minimap only visible outside
PASS release restores camera-relative movement
PASS home label stays out of the lens on exit
PASS door closes behind on clear ground
PASS door preserves zoom
PASS actual view stays at the chosen zoom and tilt throughout crossing
PASS revisit open stall
PASS fountain blocks
PASS quay blocks
PASS rest on Riverside Walk bench 1
PASS stand in front of Riverside Walk bench 1
PASS rest on Riverside Walk bench 2
PASS stand in front of Riverside Walk bench 2
PASS rest on Riverside Walk bench 3
PASS stand in front of Riverside Walk bench 3
PASS rest on Central Square bench 4
PASS stand in front of Central Square bench 4
PASS rest on Riverside Walk bench 5
PASS stand in front of Riverside Walk bench 5
PASS rest on Windmill Farm bench 6
PASS stand in front of Windmill Farm bench 6
PASS rest on Willowbank bench 7
PASS stand in front of Willowbank bench 7
PASS rest on Festival Green bench 8
PASS stand in front of Festival Green bench 8
PASS rest on Festival Green bench 9
PASS stand in front of Festival Green bench 9
PASS rest on Artisan Row bench 10
PASS stand in front of Artisan Row bench 10
PASS rest on Artisan Row bench 11
PASS stand in front of Artisan Row bench 11
PASS rest on Starfall Harbour bench 12
PASS stand in front of Starfall Harbour bench 12
PASS rest on Starfall Harbour bench 13
PASS stand in front of Starfall Harbour bench 13
PASS rest on Starfall Harbour bench 14
PASS stand in front of Starfall Harbour bench 14
PASS projecting window blocks
PASS jamb blocks
PASS camera keeps the chosen distance, tilt and heading through full orbits across town
PASS walking away closes door without crossing
PASS off-centre approach clears the jamb
PASS sprinting cannot pass through a stationary walker (0.921 m)
PASS head-on pass clears both bodies (1.119 m)
PASS head-on pass, player drift 0.000 m, largest pedestrian step 0.022 m
PASS overtake pass clears both bodies (0.954 m)
PASS overtake pass, player drift 0.000 m, largest pedestrian step 0.022 m
PASS avoids lamp and player on the open side
PASS waiting player is never pushed
PASS returns to pavement after passing
PASS continues around an occupied corner
PASS waits when neither side has space
PASS resumes route after a narrow passage clears
TOWN failures: 0
```

## --expedition

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

PASS no unearned permit
PASS one reading fee
PASS copy charged exactly once
PASS one purchase per delivery
PASS write checkpoint
PASS wallet, permit, location and roll restored
PASS no duplicate tip
PASS save a second checkpoint
PASS restore prior checkpoint after damage
PASS protect newer saves
PASS no spending beyond wallet
PASS free route points to the notice board
PASS evidence points back to the clerk
PASS free evidence and no overdraft
PASS hinge swings
PASS open without crossing
PASS close without crossing
PASS exit opens looking down the street
PASS held movement continues straight out of the shop
PASS walk over threshold
PASS minimap only visible outside
PASS release restores camera-relative movement
PASS door closes behind on clear ground
PASS door preserves zoom
PASS actual view stays at the chosen zoom and tilt throughout crossing
PASS crossed Market Bridge
PASS crossed Festival Green
PASS crossed Willow Bridge
PASS minimap tracks live position and zoom stays put throughout expedition
PASS controller loop ended at the door
PASS hinge swings
PASS open without crossing
PASS minimap points home when the door is open
PASS close without crossing
PASS walk over threshold
PASS minimap only visible outside
PASS door closes behind on clear ground
PASS door preserves zoom
PASS actual view stays at the chosen zoom and tilt throughout crossing
PASS back inside after crossing both bridges
TOWN failures: 0
```

## --routines

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

PASS no unearned permit
PASS one reading fee
PASS copy charged exactly once
PASS one purchase per delivery
PASS write checkpoint
PASS wallet, permit, location and roll restored
PASS no duplicate tip
PASS save a second checkpoint
PASS restore prior checkpoint after damage
PASS protect newer saves
PASS no spending beyond wallet
PASS free route points to the notice board
PASS evidence points back to the clerk
PASS free evidence and no overdraft
PASS indoor time leaves outdoor routines untouched
PASS nearby painter works and shows name
PASS runner passes the painter without touching (1.16 m)
PASS sidestep pauses work and the activity timer
PASS painter returns to the same spot and resumes
PASS painter leaves space for a player already at the gallery
PASS no resident stalls between stops
PASS juno completes circuit with 3/3 activities
PASS kit completes circuit with 4/4 activities
PASS bram completes circuit with 3/3 activities
PASS zella completes circuit with 5/5 activities
PASS otis completes circuit with 3/3 activities
PASS lyra completes circuit with 4/4 activities
TOWN failures: 0
```

## scenery

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

TOWN startup_ms=467.64 nodes=4314 static_MiB=86.03
PASS baked road mask matches the current survey byte for byte
PASS an edited road invalidates the stored mask
PASS shop starts without outdoor scenery buffers
PASS lanterns fade before the shortest far plane
PASS opening the local door prepares a limited hidden street
PASS door preparation stays within one cell radius
PASS closing without crossing releases the preview
PASS view plane for mode 0
PASS larger view waits for its scenery in mode 1
PASS view plane for mode 1
PASS larger view waits for its scenery in mode 2
PASS view plane for mode 2
SCENERY active at market [202, 429, 1013] of 1013
SCENERY district groups [16, 30, 34] of 34
PASS view distance controls district groups
PASS High loads all three animated landmarks and twelve boats
PASS all 77 landmark windows share their mesh
PASS fountain runs while the distant windmill rests
PASS walkers use both nearby and distant pose rates
PASS more scenery at each higher setting
PASS distant chunks freed on the other bank
PASS carousel runs at Festival Green
PASS sails resume and fountain rests at Windmill Farm
PASS bounded work after crossing town
PASS changing views preserves lights, seating and river reflections
PASS colliders and minimap footprints unchanged
PASS all twelve residents stay simulated
PASS indoor visit releases scenery buffers
PASS unloaded animations and boats release all registrations
PASS landmark instance buffers unload indoors
PASS outdoor poses sleep in the shop
PASS same scenery returns at the shop door
PASS no duplicate or stale registrations on reload
SCENERY failures: 0
```

## Rendered visibility and controller routes

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
OpenGL API 3.3.0 NVIDIA 610.88 - Compatibility - Using Device: NVIDIA - NVIDIA GeForce RTX 4080 SUPER

PASS no unearned permit
PASS one reading fee
PASS copy charged exactly once
PASS one purchase per delivery
PASS write checkpoint
PASS wallet, permit, location and roll restored
PASS no duplicate tip
PASS save a second checkpoint
PASS restore prior checkpoint after damage
PASS protect newer saves
PASS no spending beyond wallet
PASS free route points to the notice board
PASS evidence points back to the clerk
PASS free evidence and no overdraft
PASS notice board obstructed, 0.0% visible
PASS notice board clear, 100.0% visible
PASS tree trunk obstructed, 0.0% visible
PASS tree trunk clear, 100.0% visible
PASS fountain obstructed, 0.0% visible
PASS fountain clear, 100.0% visible
PASS shop exit obstructed, 0.0% visible
PASS shop exit clear, 100.0% visible
TOWN failures: 0
PASS input controller • 5 Coin
walk/run 2.65/7.35 m/s, yaw -90 to -103 • Lantern Market (7.3,-2.6) • zoom 13 m, min lens 13 m • nearest walker 3.25 m
PASS input door • 5 Coin
A opened, crossed, closed • Lantern Market (-0.17,-2.42) • zoom 13 m, min lens 13 m • nearest walker 6.12 m
PASS input market • 5 Coin
Central Square (36.18,-2.6) • zoom 13 m, min lens 13 m • nearest walker 1.16 m
```

## Loopback party

```text
PASS flow
READY host
READY guest
READY late
READY fourth
PASS full
FREE slot
PASS fourth
READY rejoin
PASS host
PASS guest
PASS late
PASS rejoin
PASS four players, full town, free slot, rejoin and host shutdown
```

## Fresh restore

```text
Godot import, 0 issues
PASS room 84 · town 201 · prototype 35 · campaign 20 · smoke
res://prototype_3d/check.tscn 0 AUDIT shop failures=0 35 passes, 0 issues
res://room_3d/scenery_bench.tscn 0 SCENERY failures: 0 31 passes, 0 issues
```
