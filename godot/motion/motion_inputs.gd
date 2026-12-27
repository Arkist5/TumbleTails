class_name MotionInputs
extends RefCounted
## What Motion cannot read from Fighter's own surface. The Fighter fills in what it knows before each
## `advance`; everything has a default that keeps the animal looking sane, so any part can come later.
## Points and directions are in world space. Feet are left first.

const NOWHERE := Vector3.INF

## Where the pose stands: the ground under the driver, turned to `facing`. Left at identity-with-flag-off,
## Motion uses `fighter.global_position` and `fighter.facing`.
var has_frame := false
var frame := Transform3D.IDENTITY
## The yaw in `frame`.
var facing := 0.0

## Ground under the driver, used wherever a foot ray has nothing better.
var ground_normal := Vector3.UP
## Cast a ray down through each `motion.probe[i]` (start about 0.5 above, reach about 0.6 below) and
## write the answers here. Motion reads them on the next tick, so one tick late is fine.
var foot_hit: Array[bool] = [false, false]
var foot_point: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var foot_normal: Array[Vector3] = [Vector3.UP, Vector3.UP]

## How fast the floor itself is moving, so planted feet ride a moving platform.
var floor_velocity := Vector3.ZERO

## True while the guard really is up. With `knows_buttons` off, Motion goes by the held buttons.
var knows_buttons := false
var guarding := false
## Grab held and nothing in the paws yet.
var reaching := false
## Haymaker wind-up, 0 when not winding, then rising to 1 when full.
var charge := 0.0
var charge_side := 1

## Holding somebody or something. `carry` goes 0 (hugged in front) to 1 (hoisted overhead).
var holding := false
var carry := 0.0
## 0 a light prop, 1 another animal. Drives how hard it looks.
var burden := 1.0
## Where each paw should hold on, or NOWHERE to keep the hand-made pose.
var grip: Array[Vector3] = [NOWHERE, NOWHERE]
## How hard a HELD animal is fighting to get loose, 0..1.
var struggle := 0.7

## While HANGING: the lip where the paws hold on. The animal faces the wall.
var ledge := NOWHERE

## Direction of a drop the animal is teetering over, length 0..1. Zero when safe.
var edge := Vector3.ZERO
## The drop is ahead while running. Let the stride continue under the flailing arms.
var at_speed := false
## 0..1, how groggy the animal is after waking.
var dizzy := 0.0
## What to look at, usually the nearest rival.
var look_at := NOWHERE

## How deep the feet are under water, in metres; 0 when dry. A level with water writes this and the two below every
## tick for everybody, and 0 again when they are out of it. Swims from SWIM_DEPTH on when nothing is underfoot.
var water := 0.0
## How the water itself moves here, so paddling follows the speed through it and not over the ground.
var current := Vector3.ZERO
## 0..1, how close the current is to winning.
var peril := 0.0

## The real ragdoll pose in the same space as `pose`, indexed by bone. While limp Motion copies it, so a
## get-up starts exactly where the body lies. Empty means unknown.
var actual: Array[Transform3D] = []
