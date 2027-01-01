extends SceneTree
## Ink silhouettes for everybody who has a portrait, from the figures of the game: assets/portraits/wenren_shade.webp and so on.
## They stand in until somebody's sheet is there. Usage: xvfb-run godot -s tools/make_shades.gd   Then `godot --headless --import`.

const SIDE: int = 512
const PAPER: Color = Color("#e9e2d2")


func _initialize() -> void:
	await process_frame
	# Loaded now and not named: the autoloads are there only after the start.
	var style_data: GDScript = load("res://scripts/core/style_data.gd")
	var world: GDScript = load("res://scripts/rules/world.gd")
	var looks: GDScript = load("res://scripts/rules/appearance.gd")
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(SIDE, SIDE)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(eye)
	var people: Dictionary = {}
	for id: String in style_data.portraits()["people"]:
		var who: String = style_data.portraits()["people"][id]
		if not people.has(who):
			people[who] = world.person(id)
	for i: int in 2:
		people[["man", "woman"][i]] = {"body": "Hero", "figure": looks.hero(i)}
	for who: String in people:
		var body: Node3D = load("res://scripts/view/person.gd").new(people[who]["body"])
		view.add_child(body)
		if people[who].has("look") or people[who].has("figure"):
			body.dress(looks.of_person(people[who]), looks.worn_by(people[who]), Color("#8d8a80"))
		body.play("idle", 0.0)
		body.tick(0.1)
		body.rotation.y = -0.55 if who in ["man", "woman"] else 0.55  # the two heroes stand at the right and look left
		await process_frame
		var head: Vector3 = body.skeleton.global_transform * body.skeleton.get_bone_global_pose(body.skeleton.find_bone("DEF-head")).origin
		eye.size = 0.86
		eye.position = Vector3(head.x, head.y - 0.03, 8)
		for j: int in 4:
			await process_frame
		var got: Image = view.get_texture().get_image()
		got.convert(Image.FORMAT_RGBA8)
		for y: int in SIDE:
			for x: int in SIDE:
				var c: Color = got.get_pixel(x, y)
				if c.a > 0.0:  # a wash that thins out towards the foot, with a trace of the folds in it
					var ink: Color = Color("#3a383d").lerp(Color("#8b898a"), clampf(float(y) / SIDE - 0.35, 0.0, 0.6) + c.get_luminance() * 0.16)
					got.set_pixel(x, y, Color(ink, c.a))
		# A rim of bare paper, so that they can be seen in front of a dark place.
		var rim: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
		for y: int in SIDE:
			for x: int in SIDE:
				var most: float = got.get_pixel(x, y).a
				if most < 1.0:
					for i: int in 12:
						var near: Vector2i = Vector2i(Vector2(x, y) + Vector2.from_angle(TAU * i / 12.0) * 5.0)
						if near.x >= 0 and near.y >= 0 and near.x < SIDE and near.y < SIDE:
							most = maxf(most, got.get_pixelv(near).a)
				rim.set_pixel(x, y, Color(PAPER, most))
		rim.blend_rect(got, Rect2i(0, 0, SIDE, SIDE), Vector2i.ZERO)
		got = rim
		got.save_webp(ProjectSettings.globalize_path("res://assets/portraits/%s_shade.webp" % who), true, 0.9)
		body.queue_free()
		await process_frame
	quit()
