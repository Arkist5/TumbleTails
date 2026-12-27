class_name CastleMap
## Where everything is in the castle level, in metres. The right half is written down, the left is its mirror
## image. Side 0 lives on the left (-x), side 1 on the right.

const LONG := 29.5
const DEEP := 16.5
## The river runs through here, from the back to the front.
const BANK := 3.75
## The front of each castle, and how far it reaches to the back and to the front.
const WALL := 16.75
const YARD := 8.75
const HIGH := 3.0
const GATE := 2.1
const FORD := -1.1
const FORD_Z := Vector2(9.9, 13.1)
const TUNNEL_Z := Vector2(-13.7, -10.5)

## Level floors of the right half: x from, z from, x to, z to, height.
const FLOORS := [
	[BANK, -DEEP, WALL, DEEP, 0.0],
	[WALL, YARD, LONG, DEEP, 0.0],
	[WALL, -YARD, LONG, YARD, HIGH],
	[19.0, YARD, 21.4, 11.6, HIGH],
]
## Slopes along x: x from, z from, x to, z to, height at each end.
const SLOPES := [
	[10.25, -GATE, WALL, GATE, 0.0, HIGH],
	[21.4, YARD, 27.8, 11.6, HIGH, 0.0],
	[1.3, FORD_Z.x, BANK, FORD_Z.y, FORD, 0.0],
]
## The secret wafer stair is always there. Until the outer cake breaks
## the whole space above it is filled by section zero.
const BREACH := [12.50, -6.50, WALL, -3.35, 0.0, HIGH]
const SLICE_END := 16.95
const SLICE_HIGH := 3.70
const RAMPS := SLOPES + [BREACH]
## Across the river, on both sides of the middle.
const CROSSINGS := [
	[-BANK, -2.3, BANK, 2.3, 0.0],
	[-1.3, FORD_Z.x, 1.3, FORD_Z.y, FORD],
	[-BANK, TUNNEL_Z.x, BANK, TUNNEL_Z.y, 0.0],
]
## Things to stand behind on the field: middle of the foot, size.
const BLOCKS := [
	[Vector3(11.0, 0.0, -6.8), Vector3(2.4, 1.0, 0.9)],
	[Vector3(6.4, 0.0, 5.4), Vector3(0.9, 1.0, 2.2)],
	[Vector3(11.4, 0.0, 7.4), Vector3(1.2, 1.1, 1.2)],
	[Vector3(14.4, 0.0, -12.8), Vector3(1.6, 0.8, 1.6)],
	[Vector3(20.6, 0.0, 14.6), Vector3(2.2, 0.9, 0.9)],
]
## Low walls round the castle, with holes to be knocked through: middle of the foot, size.
const PARAPETS := [
	[Vector3((BREACH[0] + SLICE_END) * 0.5, 0.0, (BREACH[1] + BREACH[3]) * 0.5), Vector3(SLICE_END - BREACH[0], SLICE_HIGH, BREACH[3] - BREACH[1])],
	[Vector3(17.0, HIGH, 3.7), Vector3(0.44, 0.6, 1.6)],
	[Vector3(20.0, HIGH, -8.5), Vector3(3.4, 0.8, 0.44)],
	[Vector3(26.1, HIGH, -8.5), Vector3(3.9, 0.8, 0.44)],
	[Vector3(29.25, HIGH, -5.0), Vector3(0.44, 0.8, 4.2)],
	[Vector3(29.25, HIGH, 5.2), Vector3(0.44, 0.8, 4.6)],
	[Vector3(25.0, HIGH, 8.5), Vector3(6.8, 0.6, 0.44)],
]
## Round and solid from the field up: middle of the foot, radius, top. The two at the back are tall, the two at
## the front low, so nobody disappears behind them. The last two are the gate posts.
const TOWERS := [
	[Vector3(17.35, 0.0, -8.15), 1.05, 6.6],
	[Vector3(28.95, 0.0, -8.15), 1.3, 7.8],
	[Vector3(17.35, 0.0, 8.15), 1.05, 3.9],
	[Vector3(28.95, 0.0, 8.15), 1.05, 3.9],
	[Vector3(17.0, HIGH, -2.55), 0.34, 4.9],
	[Vector3(17.0, HIGH, 2.55), 0.34, 4.9],
]
## Wobbles whoever runs onto it over the castle wall: middle, how wide, and where they come down.
const JELLY := Vector3(14.5, 0.0, 5.7)
const JELLY_WIDE := 1.15
const JELLY_TO := Vector3(19.2, HIGH, 5.7)

const THRONE := Vector3(26.0, HIGH, -4.2)
## A stolen king is worth a point once he sits here.
const CUSHION := Vector3(23.6, HIGH, 3.8)
const CUSHION_WIDE := 1.7
const CATAPULT := Vector3(8.2, 0.0, -9.4)
const PIN := Vector3(5.95, 0.0, -4.925)
const CANNON := Vector3(8.25, 0.0, 3.5)
## One welcome slice per team. Every later bite comes from the field.
const FIRST_SLICE := Vector3(22.75, HIGH, -6.15)
const CAKES := [Vector3(6.8, 0.0, -14.5), Vector3(15.4, 0.0, 13.9), Vector3(0.0, 0.0, 0.0)]
const PUMPKINS := [Vector3(11.8, 0.0, -11.8), Vector3(12.4, 0.0, -15.0), Vector3(8.4, 0.0, 14.5)]
const HOMES := [Vector3(19.6, HIGH, 0.0), Vector3(20.4, HIGH, 5.2), Vector3(20.2, HIGH, -5.9), Vector3(23.2, HIGH, -0.8)]


static func way(side: int) -> float:
	return -1.0 if side == 0 else 1.0


## A place from the lists above, on this side of the river.
static func at(side: int, spot: Vector3) -> Vector3:
	return Vector3(spot.x * way(side), spot.y, spot.z)


## Whose ground this is: 0, 1, or -1 for the river.
static func side_at(spot: Vector3) -> int:
	return -1 if absf(spot.x) < BANK else (0 if spot.x < 0.0 else 1)


static func in_castle(spot: Vector3, side: int) -> bool:
	return spot.x * way(side) > WALL - 1.0 and absf(spot.z) < YARD + 0.5 and spot.y > HIGH - 1.0


## The highest floor here that is not above `below`, or -INF where there is none.
static func floor_at(x: float, z: float, below := INF, rim := 0.0) -> float:
	var best := -INF
	var far := absf(x)
	for entry: Array in FLOORS:
		if entry[4] <= below and entry[4] > best and far >= entry[0] + (rim if entry[0] == BANK else 0.0) and far <= entry[2] - (rim if entry[2] == LONG else 0.0) and z >= entry[1] + rim and z <= entry[3] - rim:
			best = entry[4]
	for entry: Array in RAMPS:
		if far >= entry[0] and far <= entry[2] and z >= entry[1] + rim and z <= entry[3] - rim:
			var high := lerpf(entry[4], entry[5], (far - entry[0]) / (entry[2] - entry[0]))
			if high <= below and high > best:
				best = high
	for entry: Array in CROSSINGS:
		if x >= entry[0] - 0.1 and x <= entry[2] + 0.1 and z >= entry[1] + rim and z <= entry[3] - rim and entry[4] <= below and entry[4] > best:
			best = entry[4]
	return best
