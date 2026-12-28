class_name CloudTuning
## Every number about being out: how riders aim, what they may throw and how often, and what it does.

## In the order they are shown. A is left alone: once only bots fight, it skips to the next round.
const KINDS: Array[StringName] = [&"fish", &"peel", &"bomb"]
const BUTTON := {fish = &"punch", peel = &"grab", bomb = &"headbutt"}
## Seconds until the next one of the same kind. Bots wait longer, and longer still with more of them up there.
const REST := {fish = 1.5, peel = 3.4, bomb = 6.5}
const FIRST := {fish = 0.6, peel = 1.2, bomb = 2.5}
const BOT_REST := 2.4
const BOT_CROWD := 0.7
## No more than this many lying about at once, whoever threw them.
const MOST := {fish = 12, peel = 7, bomb = 3}

## Every hit from up there counts toward a big one, from one round to the next. Which one comes is a surprise.
const BIGS: Array[StringName] = [&"duck", &"storm", &"party"]
const BIG := {needs = 3, bots_need = 5, duck_warn = 1.9, storm = 3.6, storm_gap = 0.1, storm_wide = 2.3, storm_falls = 0.95, bombs = 5, bombs_wide = 2.1}
const BIG_BUTTON := &"jump"
## In the claw machine riders take turns with the claw.
const CLAW_BUTTON := &"guard"

const AIM_SPEED := 11.0
## Seconds from being out to sitting on a cloud.
const COMES := 0.9
## Hit by its own throw coming back: this long until it can see again.
const SPLATTED := 3.2

const FLIGHT := {fish = 0.72, peel = 0.85, bomb = 0.95}
const ARC := {fish = 1.3, peel = 2.4, bomb = 2.2}
## From this share of the way on it is low enough to be hit, and to be hit by.
const LOW := 0.5
const BACK := 0.6
## Whoever threw it can hit it back again from this share of its way up. Each time it flies faster and hits harder.
const RALLY := {from = 0.42, faster = 0.86, shortest = 0.42, harder = 0.3, bots = 0.2, bots_nous = 0.45}
## The chance that a bot on the ground knocks back what a person throws at it: at all, for a clever one, in a rally.
const BOT_BATS := {plain = 0.03, nous = 0.2, rally = 0.3}
## How near a person's swing has to be to send it back.
const BAT := 1.7

const FISH := {power = 4.4, reach = 0.24, flops = 1.7}
const PEEL := {lies = 15.0, reach = 0.5, speed = 1.1, slide = 6.4, up = 4.4, spin = 8.0, limp = 0.75, tired = 8.0}
const BOMB := {fuse = 2.3, reach = 3.0, power = Vector2(5.0, 12.4), mass = 5.0}
