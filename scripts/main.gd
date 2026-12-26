extends Node
## Opens the scene named by ?scene=, or the arena.

const SCENES: Dictionary[String, String] = {"arena": "res://scenes/arena.tscn", "proof": "res://scenes/proof.tscn",
	"poses": "res://scenes/poses.tscn"}


func _ready() -> void:
	var wanted: String = StartOptions.all().get("scene", "arena")
	add_child((load(SCENES.get(wanted, SCENES["arena"])) as PackedScene).instantiate())
