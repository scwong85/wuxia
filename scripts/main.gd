class_name Main
extends Node
## Opens the scene named by ?scene=, or the game itself, and changes from one to another.

const SCENES: Dictionary[String, String] = {"journey": "res://scenes/journey.tscn", "arena": "res://scenes/arena.tscn", "trial": "res://scenes/trial.tscn", "village": "res://scenes/village.tscn", "proof": "res://scenes/proof.tscn",
	"poses": "res://scenes/poses.tscn", "breaking": "res://scenes/breaking.tscn"}

static var scene: String = "journey"  ## the one that is open
static var _now: Main


func _ready() -> void:
	_now = self
	get_tree().root.add_child.call_deferred(TurnHint.new())
	open(StartOptions.all().get("scene", "journey"))


static func open(wanted: String) -> void:
	scene = wanted if SCENES.has(wanted) else "journey"
	if _now == null:
		return
	(func() -> void:
		for old: Node in _now.get_children():
			_now.remove_child(old)
			old.queue_free()
		_now.add_child((load(SCENES[scene]) as PackedScene).instantiate())).call_deferred()
