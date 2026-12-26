extends Node3D
## A sheet of poses for checking new clips. Options: clips=a,b,c weapon=Spear steps=8 every=60 (ms) kind=Hero, or kinds=Bandit,Archer to
## see several people in the columns.
## Every row is a clip, every column a moment in it.


func _ready() -> void:
	var options: Dictionary[String, String] = StartOptions.all()
	var clips: PackedStringArray = options.get("clips", "sword_idle").split(",")
	var steps: int = options["kinds"].split(",").size() if options.has("kinds") else int(options.get("steps", "8"))
	var every: float = float(options.get("every", "60")) / 1000.0
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.929, 0.902, 0.839)
	add_child(world)
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 2.9 * clips.size()
	eye.position = Vector3(0, 0, 14)
	add_child(eye)
	for row: int in clips.size():
		for column: int in steps:
			var person: Person = Person.new(options["kinds"].split(",")[column] if options.has("kinds") else options.get("kind", "Hero"))
			add_child(person)
			person.wield(options.get("weapon", ""))
			person.position = Vector3((column - (steps - 1) * 0.5) * 2.9 * 1.7778 * clips.size() / steps, (clips.size() * 0.5 - row - 0.9) * 2.9, 0)
			person.rotation.y = deg_to_rad(float(options.get("turn", "50")))
			person.play(clips[row], 0.0)
			person.tick(0.0)
			person.tick(column * every)
