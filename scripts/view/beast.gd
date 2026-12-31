class_name Beast
## The animals in beasts.glb. Each has its own skeleton, and clips with the same names as those of people ("idle", "run", "hit"),
## so that a Person can be an animal as well. `weapon.R` lies at the muzzle, and the paws are its hands and feet.

const MODEL: PackedScene = preload("res://assets/characters/beasts.glb")
## How much room each takes on the ground: half its width, and how far it reaches before and behind its middle. `breast` is where
## blows land, `crown` where its bars float, in metres above the ground.
const KINDS: Dictionary[String, Dictionary] = {
	"Tiger": {"girth": 0.42, "fore": 0.85, "aft": 0.6, "breast": 0.8, "crown": 1.6},
	"Leopard": {"girth": 0.36, "fore": 0.7, "aft": 0.5, "breast": 0.7, "crown": 1.4},
	"Bear": {"girth": 0.55, "fore": 0.75, "aft": 0.55, "breast": 0.9, "crown": 1.75},
	"Wolf": {"girth": 0.34, "fore": 0.65, "aft": 0.45, "breast": 0.65, "crown": 1.4},
	"Boar": {"girth": 0.42, "fore": 0.75, "aft": 0.5, "breast": 0.65, "crown": 1.35},
	"Snake": {"girth": 0.55, "fore": 0.5, "aft": 0.3, "breast": 0.6, "crown": 1.6},
	"Heron": {"girth": 0.36, "fore": 0.35, "aft": 0.35, "breast": 1.0, "crown": 2.25},
	"Mastiff": {"girth": 0.4, "fore": 0.7, "aft": 0.5, "breast": 0.75, "crown": 1.6},
	"Buffalo": {"girth": 0.62, "fore": 1.2, "aft": 0.95, "breast": 1.0, "crown": 2.0},
}

static var _clips: Dictionary[String, AnimationLibrary] = {}


static func is_one(kind: String) -> bool:
	return KINDS.has(kind)


## The model with the skeleton, the mesh and the clips of this animal alone.
static func model(kind: String) -> Node:
	var made: Node = MODEL.instantiate()
	for rig: Node in made.find_children("*", "Skeleton3D"):
		if rig.find_children(kind, "MeshInstance3D").is_empty():
			var whole: Node = rig
			while whole.get_parent() != made:
				whole = whole.get_parent()
			whole.get_parent().remove_child(whole)
			whole.free()
	var player: AnimationPlayer = made.find_children("*", "AnimationPlayer")[0]
	var library: AnimationLibrary = _library(kind, player)
	player.remove_animation_library("")
	player.add_animation_library("", library)
	return made


static func _library(kind: String, player: AnimationPlayer) -> AnimationLibrary:
	if not _clips.has(kind):
		var made: AnimationLibrary = AnimationLibrary.new()
		var prefix: String = kind.to_lower() + "_"
		for clip: String in player.get_animation_list():
			if clip.begins_with(prefix):
				var one: Animation = player.get_animation(clip)
				for i: int in range(one.get_track_count() - 1, -1, -1):  # the import adds a still pose for every other animal
					if not str(one.track_get_path(i)).begins_with(kind + "Rig"):
						one.remove_track(i)
				made.add_animation(clip.trim_prefix(prefix), one)
		_clips[kind] = made
	return _clips[kind]


## The names of all their animations, whichever animal has them.
static func clips() -> PackedStringArray:
	var found: PackedStringArray = []
	for kind: String in KINDS:
		if not _clips.has(kind):
			model(kind).free()
		for clip: String in _clips[kind].get_animation_list():
			if not found.has(clip):
				found.append(clip)
	return found
