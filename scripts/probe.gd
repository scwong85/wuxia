extends Node3D
var piece: Node
var box: MeshInstance3D
var label: Label
func _ready() -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.5, 0.7, 0.9)
	add_child(world)
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 7, 9), Vector3.ZERO)
	box = MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.position = Vector3(-3, 0.5, 0)
	var red: StandardMaterial3D = StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color.RED
	box.material_override = red
	add_child(box)
	label = Label.new()
	label.position = Vector2(20, 300)
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color.GREEN)
	add_child(label)
	get_window().msaa_3d = Viewport.MSAA_DISABLED
	get_window().scaling_3d_scale = 1.0
	var steps: Array[Callable] = [
		func() -> void: pass,
		func() -> void: get_window().scaling_3d_scale = 0.7,
		func() -> void:
			get_window().scaling_3d_scale = 1.0
			get_window().msaa_3d = Viewport.MSAA_2X,
		func() -> void:
			get_window().msaa_3d = Viewport.MSAA_DISABLED
			_show(_boxed("ink")),
		func() -> void: _show(Grove.new()),
		func() -> void: _show(Person.new("Hero", "Sword")),
		func() -> void:
			var marks: InkMarks = InkMarks.new()
			_show(marks)
			marks.stain(Vector3(1, 0, 1), 1.5, 0.0)
			marks.shadows([Vector3(2, 0, 0)]),
		func() -> void: _show(Place.new(StyleData.place("village"))),
	]
	for i: int in steps.size():
		steps[i].call()
		label.text = "step %d" % i
		print("STEP%d" % i)
		await get_tree().create_timer(9.0).timeout
func _show(one: Node) -> void:
	if piece != null: piece.queue_free()
	piece = one
	add_child(one)
func _boxed(kind: String) -> Node:
	var other: MeshInstance3D = MeshInstance3D.new()
	other.mesh = BoxMesh.new()
	other.material_override = Ink.material(kind)
	return other
