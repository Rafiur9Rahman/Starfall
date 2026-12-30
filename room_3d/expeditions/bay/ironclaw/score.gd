extends RefCounted
## Seconds from move start, shared by posing, cues, impact tests and QA.
const GRIP := 0
const BRACE := 1
const TIDE := 2
const SALVO := 3
const RELEASES := [1.04,2.65,4.26]
const TRAVEL := .89
const SALVO_SECONDS := 6.16

const MOVES := [
	["Vice Grip", 5.30, "Dive or cut sideways as the claws close."],
	["Rivet Guard", 5.80, "Swim into the green arc behind the shell."],
	["Anvil Tide", 6.75, "Back off. Jump over both waves."],
	["Shell Volley", SALVO_SECONDS,"Change height after the shells launch."]
]
const MARK := 1.28
const LAUNCH := 2.02
const CLASP := 2.42
const HOLD := .32
const REOPEN := 2.95
const ECHO := 3.88
const RELEASE := 4.36
const GRIP_LOCK_DISTANCE := 1.76
const RUSH_LIMIT := 10.4

const BRACE_START := 1.10
const BRACE_LOCK := 1.54
const BRACE_FIRE := 4.06
const BRACE_END := 4.42
const CORNER := 4.48
const FAN := 1.09
const OPEN_ARC := .951
const EXPOSED_TIME := 2.35

const SET := 1.24
const SLAMS := [2.25,3.965]
const SLAM_RADIUS := 2.39
const REACH := 1.42
const WAVE_SPEED := 9.85
const WAVE_TIME := 2.765
const HOP := .64
