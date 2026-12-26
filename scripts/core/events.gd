extends Node
## What happened in a fight. Combat sends these; effects, sound, camera and screens listen.
## A `hit` holds: attacker, target, move, at (Vector3), direction (Vector3), heavy, family, result,
## and last (false for the early hits of a flurry).

signal hit_landed(hit: Dictionary)
signal parried(hit: Dictionary)
signal posture_broken(who: Fighter)
signal finished(hit: Dictionary)
signal felled(who: Fighter)
signal swung(who: Fighter, move: Dictionary)
signal dodged(who: Fighter)
signal swapped(who: Fighter)
