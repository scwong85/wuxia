class_name FineHero
extends RefCounted
## The man and the woman of the portraits as art/fine has drawn them, for the pages that show a hero at full size. In the
## world everybody keeps the light body of people.glb. This one hangs on the same skeleton, so poses and weapons fit.

const MODEL: String = "res://assets/characters/fine_heroes.glb"
const PICTURE: String = "res://assets/characters/fine_%s_%s.webp"
const ALWAYS: PackedStringArray = ["Head", "Ties", "Wear"]  ## head, what is tied into the hair, and the clothes without the skirt
const CUTS: Dictionary[String, Array] = {"Robe": ["Mid"], "Gown": ["Long"], "Monk": ["Long", "Band"], "Hemp": ["Short"], "Quilted": ["Mid", "Apron"], "Scholar": ["Long", "Apron"]}  ## the clothes of data/looks.json
const ARMS: PackedStringArray = ["arm", "hand", "thumb", "index", "middle", "ring", "pinky", "f_", "weapon"]  ## they keep the pose of the clip

var seen: bool = false
var _person: Person
var _pieces: Dictionary[String, MeshInstance3D] = {}
var _plain: Dictionary[String, Array] = {}  ## the arrays of each piece, and the role of each point at the end
var _gender: int = -1
var _stands: Dictionary[int, Transform3D] = {}  ## bones as they were modelled
var _time: float = 0.0


func _init(person: Person) -> void:
	_person = person


static func is_one(look: Dictionary) -> bool:
	return Appearance.is_hero(look, int(look["gender"]))


## After the person has been dressed. `tied`: something is worn on the arms, so the sleeves are narrow.
func dress(look: Dictionary, shown: Dictionary, sash: Color, tied: bool) -> void:
	seen = is_one(look)
	if seen:
		_fetch(int(look["gender"]))
	for part: String in _pieces:
		_pieces[part].visible = false
	_person.body.visible = true
	if not seen:
		return
	var parts: PackedStringArray = ALWAYS.duplicate()
	for part: String in Outfit.names(look, shown):
		if part.begins_with("Wear_"):
			parts.append_array(PackedStringArray(CUTS[part.get_slice("_", 1)]))
	var hangs: Mesh = Outfit.hanging(look, shown, sash)
	_person.body.visible = hangs != null
	if hangs != null:
		_person.body.mesh = hangs
	var inks: Dictionary[String, Color] = Outfit.paint(look, shown, sash)
	var own: Dictionary = Appearance.lists()["heroes"][_gender]["fine"]
	for role: String in own:
		inks[role] = Color(str(own[role]))
	for part: String in parts:
		_pieces[part].visible = true
		var arrays: Array = _plain[part].duplicate()
		var roles: PackedByteArray = arrays.pop_back()
		var by_role: PackedColorArray = []
		for role: String in Outfit.ROLES:
			by_role.append(inks[role])
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR].duplicate()
		for i: int in roles.size():
			colours[i] = by_role[roles[i]]
		arrays[Mesh.ARRAY_COLOR] = colours
		var made: ArrayMesh = ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_pieces[part].mesh = Person.tie(made) if tied and part == "Wear" else made


## Upright and calm, however the clip leans; only the breath moves. After the person's own tick.
func tick(delta: float) -> void:
	if not seen:
		return
	_time += delta
	var bones: Skeleton3D = _person.skeleton
	for bone: int in _stands:
		bones.set_bone_pose(bone, _stands[bone])
	var breath: float = sin(_time * 1.5)
	for one: Array in [["DEF-spine.002", 0.008], ["DEF-head", -0.007]]:
		var bone: int = bones.find_bone(one[0])
		bones.set_bone_pose_rotation(bone, bones.get_bone_pose_rotation(bone) * Quaternion(Vector3.RIGHT, breath * float(one[1])))


## Only one of the two is kept: their pictures are large.
func _fetch(gender: int) -> void:
	if _gender == gender:
		return
	_gender = gender
	var model: Node = (load(MODEL) as PackedScene).instantiate()
	var pictures: Array = [load(PICTURE % [["man", "woman"][gender], "head"]), load(PICTURE % [["man", "woman"][gender], "wear"])]
	for part: String in ALWAYS + PackedStringArray(["Mid", "Long", "Short", "Apron", "Band"]):
		var from: MeshInstance3D = model.find_child("Fine_%s_%s" % ["mw"[gender], part])
		if not _pieces.has(part):
			_pieces[part] = MeshInstance3D.new()
			_pieces[part].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_person.skeleton.add_child(_pieces[part])
			_pieces[part].skeleton = NodePath("..")
		_pieces[part].skin = from.skin
		var paint: ShaderMaterial = Ink.material("fine").duplicate()
		paint.set_shader_parameter("painted", pictures[0 if part == "Head" else 1])
		paint.set_shader_parameter("painted_on", 0.0 if part == "Head" else [0.85, 0.50][gender])
		paint.next_pass = Ink.material("fine_line")
		_pieces[part].material_override = paint
		var arrays: Array = from.mesh.surface_get_arrays(0)
		arrays.append(Outfit.roles_of(arrays[Mesh.ARRAY_COLOR]))
		_plain[part] = arrays
		if part == "Wear":
			_stand(from.skin)
	model.free()


func _stand(skin: Skin) -> void:
	var bones: Skeleton3D = _person.skeleton
	var bound: Dictionary[int, Transform3D] = {}
	for i: int in skin.get_bind_count():
		bound[bones.find_bone(skin.get_bind_name(i)) if skin.get_bind_bone(i) < 0 else skin.get_bind_bone(i)] = skin.get_bind_pose(i).affine_inverse()
	_stands.clear()
	for bone: int in bound:
		var up: int = bones.get_bone_parent(bone)
		var name: String = bones.get_bone_name(bone).to_lower()
		if not Array(ARMS).any(func(word: String) -> bool: return name.contains(word)):
			_stands[bone] = (bound[up] if bound.has(up) else bones.get_bone_global_rest(up) if up >= 0 else Transform3D()).affine_inverse() * bound[bone]
