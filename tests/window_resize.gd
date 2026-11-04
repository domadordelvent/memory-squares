extends SceneTree
## Run after asset import: godot --path . --script tests/window_resize.gd

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func _run() -> void:
	var game := load("res://memory_game.tscn").instantiate() as Control
	root.add_child(game)
	await process_frame
	await process_frame
	_check(root.size == Vector2i(640, 640), "Initial window must be 640×640")
	_check(not root.unresizable, "Window must support resizing")
	_check(not root.maximize_disabled, "Maximizing must remain enabled")
	_check(root.max_size.x == 0 or root.max_size.x >= 1280, "Maximum width must allow 1280")
	_check(root.max_size.y == 0 or root.max_size.y >= 960, "Maximum height must allow 960")
	_check(root.content_scale_size == Vector2i(640, 640), "Logical base size must remain 640×640")
	var content := game.get_node("Center/Content") as Control
	var square := game.get_node("%Red") as Control
	var sizes: Array[Vector2i] = [
		Vector2i(480, 480), Vector2i(640, 640), Vector2i(800, 800),
		Vector2i(960, 720), Vector2i(720, 960), Vector2i(1280, 960)
	]
	for dimensions in sizes:
		root.size = dimensions
		await create_timer(0.15).timeout
		_check(root.size == dimensions, "Window refused requested size %s" % dimensions)
		var transform := root.get_final_transform()
		var expected_scale := minf(float(dimensions.x) / 640.0, float(dimensions.y) / 640.0)
		_check(absf(transform.x.x - expected_scale) < 0.003, "Incorrect horizontal scale at %s" % dimensions)
		_check(absf(transform.y.y - expected_scale) < 0.003, "Incorrect vertical scale at %s" % dimensions)
		var bounds := Rect2(Vector2.ZERO, Vector2(dimensions))
		var interface_rect := transform * content.get_global_rect()
		_check(bounds.encloses(interface_rect), "Interface clipped at %s" % dimensions)
		var square_rect := transform * square.get_global_rect()
		_check(absf(square_rect.size.x - square_rect.size.y) < 1.0, "Square distorted at %s" % dimensions)
		_check(game.score == 0 and game.round_number == 0, "Resize must not change gameplay")
		print("Checked %s; scale %.3f; interface %s" % [dimensions, transform.x.x, interface_rect])
	game.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: native resizing, proportional scaling, UI bounds, and unchanged game state")
	quit(0 if failures.is_empty() else 1)
