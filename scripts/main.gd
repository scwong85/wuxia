class_name Main
extends Node
## Opens the scene named by ?scene=, or the arena, and changes from one to another.

const SCENES: Dictionary[String, String] = {"arena": "res://scenes/arena.tscn", "trial": "res://scenes/trial.tscn", "village": "res://scenes/village.tscn", "proof": "res://scenes/proof.tscn",
	"poses": "res://scenes/poses.tscn"}

static var _now: Main


func _ready() -> void:
	_now = self
	open(StartOptions.all().get("scene", "arena"))


static func open(wanted: String) -> void:
	if _now == null:
		return
	(func() -> void:
		for old: Node in _now.get_children():
			_now.remove_child(old)
			old.queue_free()
		_now.add_child((load(SCENES.get(wanted, SCENES["arena"])) as PackedScene).instantiate())).call_deferred()
