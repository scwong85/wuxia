extends SceneTree
## Prints what every form does with every 内功. Usage: godot --headless --fixed-fps 60 -s tools/balance.gd -- [tier=3] [style=tingyu] [short=1]


func _initialize() -> void:
	# One frame later, when Events exists; naming ProvingGround here would compile it too early.
	(func() -> void:
		var ground: Node = (load("res://scripts/combat/proving_ground.gd") as GDScript).new()
		root.add_child(ground)
		ground.call("report")
		quit()).call_deferred()
