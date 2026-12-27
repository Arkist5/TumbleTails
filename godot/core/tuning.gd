class_name Tuning
## Preserve the quick response of the original movement and attacks.
## These constants drive the shared combat and motion tests.

const GRAVITY := 20.0
const WALK := 4.5
const RUN := 7.05
const GUARD_WALK := 1.65
const CARRY_WALK := 3.65
## Speed closes on its target by 1 - exp(-rate * dt) every tick.
const RATE_WALK := 13.0
const RATE_RUN := 8.6
const RATE_STOP := 17.0
const RATE_SKID := 6.4
const RATE_AIR := 3.05
const RATE_AIR_TURN := 3.7
const RATE_AIR_IDLE := 0.76
const RATE_ATTACK := 2.3
const JUMP := 7.47
const JUMP_HOLD := 5.6
const JUMP_HOLD_TIME := 0.17
const COYOTE := 0.1
const JUMP_BUFFER := 0.12
## How many times the first tank everybody has now. Stamina still counts from 0 to 100, and everything costs
## this much less of it.
const TANK := 1.3

## Seconds. load: wind-up ends and the body steps in. start..end: the paw can hit. recover: free again.
const ATTACKS := {
	punch = {load = 0.055, extend = 0.111, start = 0.075, end = 0.175, recover = 0.37, power = 5.7, cost = 10.0, step = 1.62},
	dash = {load = 0.082, extend = 0.151, start = 0.1, end = 0.26, recover = 0.62, power = 9.8, cost = 23.0, step = 3.5},
	kick = {load = 0.095, extend = 0.166, start = 0.118, end = 0.246, recover = 0.5, power = 8.05, cost = 16.0, step = 1.52},
	dropkick = {load = 0.058, extend = 0.15, start = 0.092, end = 0.353, recover = 0.69, power = 11.6, cost = 24.0, step = 4.7},
	haymaker = {load = 0.12, extend = 0.21, start = 0.15, end = 0.29, recover = 0.8, power = 5.6, cost = 0.0, step = 2.7},
	headbutt = {load = 0.05, extend = 0.121, start = 0.085, end = 0.24, recover = 0.54, power = 8.4, cost = 19.0, step = 1.45},
}
const HAYMAKER_AFTER := 0.3
const HAYMAKER_FULL := 0.62
const HAYMAKER_BONUS := 4.4
## A hit of this power, or this much gathered from smaller ones, knocks out.
const KO_POWER := 9.15
const KO_GATHER := 11.0
const PARRY := 0.17

## Knockout durations in seconds.
const KO_SHORT := 1.8
const KO_LONG := 4.2
const KO_MASH_CUT := 0.35
const KO_GRACE := 1.0
