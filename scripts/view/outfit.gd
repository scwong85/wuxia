class_name Outfit
## Puts a hero together from the parts in people.glb: body, head, hair, clothes and what hangs at the belt become one painted
## mesh, so a hero costs one draw call like everybody else. art/blender/heroes.py makes the parts; there every vertex has the
## colour of its role.

## The men in gray wear what nobody can choose: a dye of -1.
const GRAY: Dictionary = {"cloth": "#8d8e90", "second": "#6d6f74", "trim": "#a9aaa9", "legs": "#5c5e63"}
const ROLES: PackedStringArray = ["skin", "hair", "cloth", "second", "trim", "sash", "legs", "boot", "sole", "lip", "white", "iris", "ink", "brow", "gold", "thing", "cord"]
const KEPT: int = 16  ## finished meshes that are remembered

static var skin: Skin
static var _parts: Dictionary[String, Array] = {}  ## name -> the arrays of its mesh, with the role of each vertex at the end
static var _made: Dictionary[String, Mesh] = {}
static var _weapons: Dictionary[String, Mesh] = {}


## `shown` is what Appearance.shown() says. `sash` is the colour of the 内功.
static func mesh(look: Dictionary, shown: Dictionary, sash: Color) -> Mesh:
	var key: String = str([look, shown, sash.to_html()])
	if not _made.has(key):
		if _made.size() >= KEPT:
			_made.erase(_made.keys()[0])
		_made[key] = _join(names(look, shown), paint(look, shown, sash))
	return _made[key]


static func names(look: Dictionary, shown: Dictionary) -> PackedStringArray:
	var all: Dictionary = Appearance.lists()
	var gender: String = "mw"[look["gender"]]
	var clothes: String = all["outfits"][look["outfit"]]["part"]
	var hat: String = ""  # somebody of the story: it goes with the clothes and brings the hair below it
	if shown.has("robe") and not look["own"]:
		clothes = all["worn"][shown["robe"][0]]["part"]
		hat = all["worn"][shown["robe"][0]].get("hat", "")
	var made: PackedStringArray = ["Body_" + gender, "Head_%s%d" % [gender, look["face"]], "Eyes_%s_%s%d" % [all["eyes"][look["eyes"]]["part"], gender, look["face"]], "Wear_%s_%s" % [clothes, gender]]
	for one: Array in [["Hat_", hat], ["Hair_", all["hairs"][look["hair"]]["part"] if hat == "" else ""], ["Beard_", all["beards"][look["beard"]]["part"]], ["Hang_", all["worn"][shown["jade"][0]]["part"] if shown.has("jade") else ""]]:
		if one[1] != "":
			made.append(one[0] + one[1])
	return made


## Role -> colour.
static func paint(look: Dictionary, shown: Dictionary, sash: Color) -> Dictionary[String, Color]:
	var all: Dictionary = Appearance.lists()
	var of_skin: Color = Color(str(all["skins"][look["skin"]]["ink"]))
	var of_hair: Color = Color(str(all["hair_colours"][look["hair_colour"]]["ink"]))
	var made: Dictionary[String, Color] = {"skin": of_skin, "hair": of_hair, "brow": of_hair.lerp(Color("#38353a"), 0.5), "sash": sash.lerp(Color("#e8e1d2"), 0.12), "white": Color("#f7f2e8"), "iris": Color(str(all["eye_colours"][look["eye_colour"]]["ink"])), "ink": Color("#2b2729"),
		"lip": of_skin.lerp(Color("#b04a42"), 0.62 if look["gender"] == 1 else 0.26), "gold": Color("#d9b04a"), "boot": Color("#45414a"), "sole": Color("#38353a"), "thing": Color("#38353a"), "cord": Color("#96523c")}
	var dye: Dictionary = all["dyes"][look["dye"]] if int(look["dye"]) >= 0 else GRAY
	for role: String in ["cloth", "second", "trim", "legs"]:
		made[role] = Color(str(dye[role]))
	for slot: String in shown:
		if slot == "robe" and look["own"]:
			continue
		var item: Dictionary = all["worn"][shown[slot][0]]
		for role: String in item:
			if ROLES.has(role):
				made[role] = Color(str(item[role]))
		if slot == "robe":
			made["trim"] = Color(str(item.get("trim", all["grades"][shown[slot][1]])))
	return made


## Only what hangs at the belt, for the finely drawn hero, see FineHero. Null when there is nothing.
static func hanging(look: Dictionary, shown: Dictionary, sash: Color) -> Mesh:
	var wanted: PackedStringArray = Array(names(look, shown)).filter(func(part: String) -> bool: return part.begins_with("Hang_"))
	return null if wanted.is_empty() else _join(wanted, paint(look, shown, sash))


## Each point of a model from art/blender has the colour of its role: the number of the role for each.
static func roles_of(colours: PackedColorArray) -> PackedByteArray:
	var roles: PackedByteArray = []
	roles.resize(colours.size())
	for i: int in colours.size():
		roles[i] = roundi(colours[i].r * 2.0) + 3 * roundi(colours[i].g * 2.0) + 9 * roundi(colours[i].b * 2.0)
	return roles


static func _load() -> void:
	var model: Node = Person.MODEL.instantiate()
	for one: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		if not one.name.contains("_"):
			continue
		skin = one.skin
		var arrays: Array = one.mesh.surface_get_arrays(0)
		arrays.append(roles_of(arrays[Mesh.ARRAY_COLOR]))
		_parts[one.name] = arrays
	model.free()


static func _join(wanted: PackedStringArray, colours: Dictionary[String, Color]) -> Mesh:
	if _parts.is_empty():
		_load()
	var places: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var marks: PackedVector2Array = []
	var bones: PackedInt32Array = []
	var weights: PackedFloat32Array = []
	var inks: PackedColorArray = []
	var corners: PackedInt32Array = []
	var by_role: PackedColorArray = []
	for role: String in ROLES:
		by_role.append(colours[role])
	for part: String in wanted:
		var from: Array = _parts[part]
		var base: int = places.size()
		places.append_array(from[Mesh.ARRAY_VERTEX])
		normals.append_array(from[Mesh.ARRAY_NORMAL])
		marks.append_array(from[Mesh.ARRAY_TEX_UV])
		bones.append_array(from[Mesh.ARRAY_BONES])
		weights.append_array(from[Mesh.ARRAY_WEIGHTS])
		for role: int in from[Mesh.ARRAY_MAX] as PackedByteArray:
			inks.append(by_role[role])
		for corner: int in from[Mesh.ARRAY_INDEX] as PackedInt32Array:
			corners.append(base + corner)
	var all: Array = []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = places
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_TEX_UV] = marks
	all[Mesh.ARRAY_BONES] = bones
	all[Mesh.ARRAY_WEIGHTS] = weights
	all[Mesh.ARRAY_COLOR] = inks
	all[Mesh.ARRAY_INDEX] = corners
	var made: ArrayMesh = ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return made


## A weapon with what was added to it: a colder or brighter blade, or a red tassel.
static func weapon(kind: String, shown: Dictionary) -> Mesh:
	var plain: Mesh = Person.weapon_mesh(kind)
	if not shown.has("weapon"):
		return plain
	var item: Dictionary = Appearance.lists()["worn"][shown["weapon"][0]]
	var key: String = kind + str(shown["weapon"][0])
	if not _weapons.has(key):
		var arrays: Array = plain.surface_get_arrays(0)
		var inks: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for i: int in inks.size():
			if item.has("blade") and inks[i].s < 0.08 and inks[i].v > 0.82:
				inks[i] = Color(str(item["blade"]))
			if item.has("tassel") and marks[i].x > 0.5:
				inks[i] = Color(str(item["tassel"]))
				marks[i].x = 0.0
		arrays[Mesh.ARRAY_COLOR] = inks
		arrays[Mesh.ARRAY_TEX_UV] = marks
		var made: ArrayMesh = ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_weapons[key] = made
	return _weapons[key]
