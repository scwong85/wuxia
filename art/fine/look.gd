extends SceneTree
## Renders the fine heroes: godot -s art/fine/look.gd -- <folder> <out.png> <view> [turn in degrees]   views: bust, body, turn, face; or bake: writes <out>_man.bin and <out>_woman.bin for art/fine/viewer
func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	root.msaa_3d = Viewport.MSAA_4X
	var n: Node3D = Node3D.new(); root.add_child(n)
	var e: WorldEnvironment = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("#f4ecdb"); n.add_child(e)
	var c: Camera3D = Camera3D.new(); n.add_child(c); c.fov = 14
	var turn: float = float(a[3]) if a.size() > 3 else 28.0
	var who: Array = []
	var noise: Texture2D = ImageTexture.create_from_image(load("res://assets/textures/ink_noise.png").get_image()) if ResourceLoader.exists("res://assets/textures/ink_noise.png") else null
	for name: String in ["man", "woman"]:
		var doc: GLTFDocument = GLTFDocument.new(); var state: GLTFState = GLTFState.new()
		doc.append_from_file(a[0] + "/fine_%s.glb" % name, state)
		var paint: Image = Image.load_from_file(a[0] + "/paint_%s.png" % name) if FileAccess.file_exists(a[0] + "/paint_%s.png" % name) else Image.create(8, 8, false, Image.FORMAT_RGBA8)
		paint.generate_mipmaps()
		who.append([doc, state, ImageTexture.create_from_image(paint), name])
	var tones: Dictionary = {"man": {"skin": "#edcca8", "hair": "#34302f", "cloth": "#dcddd3", "second": "#f2efe6", "trim": "#5f7b9a", "sash": "#4a5f78", "legs": "#8b979b", "boot": "#45414a", "white": "#f4f1ea", "cord": "#8f6b4a"},
		"woman": {"skin": "#e3b48a", "hair": "#322e2e", "cloth": "#6384a6", "second": "#f2efe6", "trim": "#e3e5dd", "sash": "#e0ddd0", "legs": "#4d5a6a", "boot": "#45414a", "white": "#f4f1ea", "cord": "#9a7550"}}
	var roles: PackedStringArray = ["skin", "hair", "cloth", "second", "trim", "sash", "legs", "boot", "sole", "lip", "white", "iris", "ink", "brow", "gold", "thing", "cord"]
	var spots: Array = {"bust": [0.0, 0.0], "face": [0.0, 0.0], "body": [0.0], "bake": [0.0], "turn": [0.0, 90.0, 180.0, 270.0]}[a[2]]
	var count: int = 0
	for i: int in 2:
		for j: int in (1 if a[2] != "turn" else 4):
			var model: Node3D = who[i][0].generate_scene(who[i][1]); n.add_child(model)
			for piece: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				var arrays: Array = piece.mesh.surface_get_arrays(0)
				var ink: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
				for k: int in ink.size():
					var role: int = roundi(ink[k].r * 2.0) + 3 * roundi(ink[k].g * 2.0) + 9 * roundi(ink[k].b * 2.0)
					ink[k] = Color(tones[who[i][3]].get(roles[role], "#2b2729"))
				arrays[Mesh.ARRAY_COLOR] = ink
				var made: ArrayMesh = ArrayMesh.new(); made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays); piece.mesh = made
				var body: ShaderMaterial = ShaderMaterial.new(); body.shader = Shader.new(); body.shader.code = FileAccess.get_file_as_string("res://shaders/fine.gdshader")
				body.set_shader_parameter("painted", who[i][2]); body.set_shader_parameter("ink_noise", noise)
				var line: ShaderMaterial = ShaderMaterial.new(); line.shader = Shader.new(); line.shader.code = FileAccess.get_file_as_string("res://shaders/fine_line.gdshader"); line.set_shader_parameter("ink_noise", noise)
				body.next_pass = line; piece.material_override = body
			var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
			player.play("idle"); player.advance(0.1)
			player.active = false
			upright(model)
			if a[2] == "bake":
				for frame: int in 3: await process_frame
				bake(model, "%s_%s.bin" % [a[1], who[i][3]]); continue
			if a[2] in ["bust", "face"]:
				model.position.x = (i - 0.5) * (0.56 if a[2] == "bust" else 0.34); model.rotation.y = deg_to_rad(-turn) - atan(model.position.x / (2.45 if a[2] == "bust" else 1.45))  # both seen alike
			elif a[2] == "body":
				model.position.x = (i - 0.5) * 1.2; model.rotation.y = deg_to_rad(-turn)
			else:
				model.position.x = (i * 4 + j - 3.5) * 0.62; model.rotation.y = deg_to_rad(-turn - 90.0 * j)
			count += 1
	if a[2] == "bake":
		quit(); return
	c.projection = Camera3D.PROJECTION_ORTHOGONAL if a[2] != "bust" and a[2] != "face" else Camera3D.PROJECTION_PERSPECTIVE
	match a[2]:
		"bust": c.position = Vector3(0, 1.655, 2.45)
		"face": c.position = Vector3(0, 1.70, 1.45)
		"body": c.size = 2.0; c.position = Vector3(0, 0.98, 6)
		"turn": c.size = 2.25; c.position = Vector3(0, 0.95, 6)
	for i: int in 3: await process_frame
	RenderingServer.render_loop_enabled = true
	for i: int in 3: await process_frame
	root.get_texture().get_image().save_png(a[1]); quit()


## Back and head as they were modelled: the walking stance of the game leans the head forward.
func upright(model: Node3D) -> void:
	var bones: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var skin: Skin = null
	for piece: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		skin = piece.skin if piece.skin != null else skin
	var bound: Dictionary = {}
	for i: int in skin.get_bind_count():
		var bone: int = skin.get_bind_bone(i) if skin.get_bind_bone(i) >= 0 else bones.find_bone(skin.get_bind_name(i))
		bound[bone] = skin.get_bind_pose(i).affine_inverse()
	for bone: int in bones.get_bone_count():
		var name: String = bones.get_bone_name(bone).to_lower()
		if bound.has(bone) and not (name.contains("arm") or name.contains("hand") or name.contains("thumb") or name.contains("finger") or name.contains("index") or name.contains("middle") or name.contains("ring") or name.contains("pinky")):
			var up: int = bones.get_bone_parent(bone)
			bones.set_bone_pose(bone, (bones.get_bone_global_pose(up) if up >= 0 else Transform3D()).affine_inverse() * bound[bone])
		elif name.contains("upper_arm"):  # the arms hang closer to the body
			var at: Transform3D = bones.get_bone_global_pose(bone)
			var side: float = signf(at.origin.x)
			at.basis = Basis(Vector3.BACK, -side * deg_to_rad(17.0)) * at.basis
			bones.set_bone_pose(bone, bones.get_bone_global_pose(bones.get_bone_parent(bone)).affine_inverse() * at)


## The figure as it stands, without bones. Counts, then for each point: place (3 x 16 bit, tenths of a millimetre),
## two places in the atlas (16 bit), the way it faces (3 x 8 bit), line, pigment (3 x 8 bit), skin; then the triangles (32 bit).
func bake(model: Node3D, path: String) -> void:
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	for piece: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var arrays: Array = piece.bake_mesh_from_current_skeleton_pose().surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var way: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var place: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var ink: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		out.store_32(at.size()); out.store_32(order.size())
		for i: int in at.size():
			for v: float in [at[i].x, at[i].y, at[i].z]:
				out.store_16(roundi(v * 10000.0) & 0xffff)
			out.store_16(roundi(clampf(place[i].x, 0, 1) * 65535.0)); out.store_16(roundi(clampf(place[i].y, 0, 1) * 65535.0))
			for v: float in [way[i].x, way[i].y, way[i].z]:
				out.store_8(roundi(v * 127.0) & 0xff)
			out.store_8(roundi(clampf(marks[i].y, 0, 1) * 255.0))
			out.store_8(ink[i].r8); out.store_8(ink[i].g8); out.store_8(ink[i].b8); out.store_8(roundi(clampf(marks[i].x, 0, 1) * 255.0)); out.store_16(0)
		out.store_buffer(order.to_byte_array())
