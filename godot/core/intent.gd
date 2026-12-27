class_name Intent
extends RefCounted
## What one player or bot wants this physics tick. Buttons are held states; the fighter finds the edges.

## World-space direction on the ground, length 0..1. x is +X, y is +Z. The camera turns the stick first.
var move := Vector2.ZERO
var run := false
var jump := false
var punch := false
var kick := false
var headbutt := false
var grab := false
var guard := false
## 0 none, 1 wave, 2 dance, 3 laugh, 4 sleep
var emote := 0
