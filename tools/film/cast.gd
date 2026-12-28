extends SceneTree
## Renders the game's own figures and buildings on a transparent ground, as raw material for painted film pictures.
## Usage: xvfb-run -a godot -s tools/film/cast.gd -- <list.json> <folder>   (tools/film/paint.py makes ink pictures of them)
## The list: [{name, size, eye, to, fov, line, figures: [{kind, look, weapon, clip, t, at, turn, lift, bones}], houses, props}]


func _init() -> void:
	_go()


func _go() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var wanted: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var ink: GDScript = load("res://scripts/view/ink.gd")
	if args.size() > 3:  # part 0 of 3, for example, so that several can work at once
		wanted = wanted.filter(func(one: Dictionary) -> bool: return wanted.find(one) % int(args[3]) == int(args[2]))
	for shot: Dictionary in wanted:
		var view: SubViewport = SubViewport.new()
		view.size = Vector2i(int(shot["size"][0]), int(shot["size"][1]))
		view.transparent_bg = true
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var eye: Camera3D = Camera3D.new()
		view.add_child(eye)
		eye.fov = float(shot.get("fov", 35.0))
		eye.far = 400.0
		if shot.has("tall"):
			eye.projection = Camera3D.PROJECTION_ORTHOGONAL
			eye.size = float(shot["tall"])
		eye.look_at_from_position(_three(shot["eye"]), _three(shot["to"]))
		for one: Dictionary in shot.get("figures", []):
			_figure(one, view)
		if shot.has("houses"):
			view.add_child(_buildings(shot))
		for one: Dictionary in shot.get("props", []):
			var model: Node = (load("res://assets/scenery/scenery.glb") as PackedScene).instantiate()
			var prop: MeshInstance3D = model.find_child(one["kind"])
			prop.get_parent().remove_child(prop)
			prop.owner = null
			prop.material_override = ink.material("scenery")
			prop.position = _three(one["at"])
			prop.rotation.y = deg_to_rad(float(one.get("turn", 0.0)))
			prop.scale = Vector3.ONE * float(one.get("scale", 1.0))
			view.add_child(prop)
			model.free()
		for kind: String in ["ink", "scenery"]:
			var paint: ShaderMaterial = ink.material(kind)
			while paint != null:
				paint.set_shader_parameter("fade_distance", Vector2(900, 1000))
				paint.set_shader_parameter("hero_at", Vector3(0, -900, 0))
				paint.set_shader_parameter("grain", 0.0)
				if paint.shader.resource_path.contains("outline"):
					paint.set_shader_parameter("width", float(shot.get("line", 0.003)))
				paint = paint.next_pass
		for i: int in 4:
			await process_frame
		RenderingServer.force_draw()
		view.get_texture().get_image().save_png(args[1].path_join(str(shot["name"]) + ".png"))
		view.queue_free()
		await process_frame
	quit()


func _figure(one: Dictionary, view: Node) -> void:
	var body: Node3D = load("res://scripts/view/person.gd").new(one.get("kind", "Hero"), one.get("weapon", ""))
	if one.has("look"):
		body.dress(load("res://scripts/rules/appearance.gd").stranger(int(one["look"])), {}, Color("#8d8a80"))
	body.position = _three(one.get("at", [0, 0, 0])) + Vector3(0, float(one.get("lift", 0.0)), 0)
	body.rotation.y = deg_to_rad(float(one.get("turn", 0.0)))
	body.scale = Vector3.ONE * float(one.get("scale", 1.0))
	view.add_child(body)
	body.player.speed_scale = 1.0
	body.player.play(one.get("clip", "idle"))
	body.player.advance(float(one.get("t", 0.01)))
	if one.has("mix"):  # half of another clip, such as walking out of running
		var before: Array = range(body.skeleton.get_bone_count()).map(func(i: int) -> Quaternion: return body.skeleton.get_bone_pose_rotation(i))
		body.player.play(one["mix"]["clip"])
		body.player.advance(float(one["mix"]["t"]))
		for i: int in before.size():
			body.skeleton.set_bone_pose_rotation(i, body.skeleton.get_bone_pose_rotation(i).slerp(before[i], 1.0 - float(one["mix"]["by"])))
	if one.get("mask", false):
		_mask(body, float(one.get("stare", 1.0)))
	for bone: String in one.get("bones", {}):
		var id: int = body.skeleton.find_bone("DEF-" + bone)
		var turn: Array = one["bones"][bone]
		body.skeleton.set_bone_pose_rotation(id, body.skeleton.get_bone_pose_rotation(id) * Quaternion.from_euler(Vector3(deg_to_rad(turn[0]), deg_to_rad(turn[1]), deg_to_rad(turn[2]))))


## The plain white mask of somebody who is spoken of, but not named.
func _mask(body: Node3D, stare: float) -> void:
	var head: BoneAttachment3D = BoneAttachment3D.new()
	body.skeleton.add_child(head)
	head.bone_idx = body.skeleton.find_bone("DEF-head")
	for part: Array in [[Vector3(0, 0.095, 0.085), Vector3(0.1, 0.14, 0.05), Color("#f6f1e4")], [Vector3(-0.036, 0.108, 0.126), Vector3(0.016 * stare, 0.011 * stare, 0.012), Color("#1b191d")], [Vector3(0.036, 0.108, 0.126), Vector3(0.016 * stare, 0.011 * stare, 0.012), Color("#1b191d")]]:
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = SphereMesh.new()
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = part[2]
		piece.material_override = paint
		piece.position = part[0]
		piece.scale = part[1]
		(piece.mesh as SphereMesh).radius = 1.0
		(piece.mesh as SphereMesh).height = 2.0
		head.add_child(piece)


func _buildings(shot: Dictionary) -> MeshInstance3D:
	var paint: RefCounted = load("res://scripts/view/brushwork.gd").new()
	for one: Dictionary in shot.get("houses", []):
		paint.frame(Vector2(one["at"][0], one["at"][1]), deg_to_rad(float(one.get("turn", 0.0))))
		paint.house(Vector2(one["size"][0], one["size"][1]) * 0.5, float(one.get("top", 3.0)), float(one.get("ridge", 4.4)), int(one.get("storeys", 1)))
	for one: Dictionary in shot.get("decks", []):
		paint.frame(Vector2(one["at"][0], one["at"][1]), 0.0)
		paint.deck(Vector2(one["size"][0], one["size"][1]) * 0.5, float(one["top"]), 0.0)
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = paint.mesh()
	made.material_override = load("res://scripts/view/ink.gd").material("scenery")
	return made


static func _three(from: Array) -> Vector3:
	return Vector3(from[0], from[1], from[2])
