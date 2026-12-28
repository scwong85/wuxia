extends Node
## What happened in a fight. Combat sends these; effects, sound, camera and screens listen.
## A `hit` holds: attacker, target, move, at (Vector3), direction (Vector3), heavy, family, result,
## last (false for the early hits of a flurry), damage, and shattered when it broke ice.

signal hit_landed(hit: Dictionary)
signal parried(hit: Dictionary)
signal deflected(who: Fighter, at: Vector3)  ## a missile was parried
signal posture_broken(who: Fighter)
signal phase_begun(who: Foe, phase: Dictionary)  ## a boss changes; the entry in data/enemies.json
signal finished(hit: Dictionary)
signal felled(who: Fighter)
signal swung(who: Fighter, move: Dictionary)
signal dodged(who: Fighter)
signal swapped(who: Fighter)
signal began_form(who: Fighter, move: Dictionary)
signal leapt(who: Fighter)
signal landed(who: Fighter)
signal sank(who: Fighter)  ## ran out of breath on the water and is back on dry land
signal short_of_qi(who: Fighter)
signal not_ready(who: Fighter)  ## the strong attack or the ultimate still has to wait
signal thing_struck(kind: String, at: Vector3, way: Vector3, from: Fighter, broke: bool)  ## bamboo, a jar: see Breakables
signal art_shown(who: Fighter, what: String, at: Vector3, direction: Vector3, size: float)  ## a 内功 did something
signal deed_done(who: Fighter, inner: String)  ## what the next 突破 of a wandering 内功 asks for
