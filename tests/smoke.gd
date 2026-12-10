extends SceneTree

const Grid = preload("res://game/settlement_grid.gd")
const Village = preload("res://game/settlement.tscn")
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var model := Grid.new(Vector2i(12, 12))
	var bedroom := Grid.blueprint(Vector2i(1, 1), Grid.BED)
	_check(model.place(bedroom, Vector2i(10, 10)), "a blueprint can be stamped")
	_check(model.rooms.size() == 1, "an enclosed structure with a door becomes a room")
	_check(model.uses_at(Vector2i(1, 1)) == [Grid.BED], "the bed defines sleeping without a room label")
	_check(model.can_step(Vector2i(2, 3), Vector2i(2, 2)), "a door is crossable")
	_check(not model.can_step(Vector2i(1, 3), Vector2i(1, 2)), "a wall stops movement")
	_check(not model.can_step(Vector2i(1, 3), Vector2i(2, 2)), "movement cannot cross a corner")
	var room_tile_count := model.foundations.size()
	_check(not model.place(bedroom, Vector2i(10, 10)), "overlap is disallowed")
	_check(not model.place(Grid.blueprint(Vector2i(-1, 0), Grid.BED), Vector2i(10, 10)), "negative coordinates cannot be built on")
	_check(not model.place(Grid.blueprint(Vector2i(5, 1), Grid.BED), Vector2i(6, 2)), "construction cannot overlap the player")
	_check(model.foundations.size() == room_tile_count, "rejected placement leaves the model unchanged")
	model.furniture[Vector2i(1, 1)] = Grid.OVEN
	model.rebuild_rooms()
	var uses := model.uses_at(Vector2i(1, 1))
	_check(uses.has(Grid.BED) and uses.has(Grid.OVEN), "sleeping and baking can coexist")
	model.edges.erase(Grid.edge_key(Vector2i(1, 1), Vector2i(0, 1)))
	model.rebuild_rooms()
	_check(model.rooms.is_empty(), "opening a wall to the outdoors removes the room")
	var rotated := Grid.blueprint(Vector2i(6, 4), Grid.BED, 1)
	_check(rotated.cells.has(Vector2i(7, 6)) and not rotated.cells.has(Vector2i(8, 4)), "rotation swaps the rectangular footprint")
	_check(model.place(rotated, Vector2i(11, 11)), "a rotated blueprint can be placed")
	_check(model.edge(Vector2i(5, 5), Vector2i(6, 5)) == Grid.DOOR, "entrance rotates with the plan")
	var edge_only := Grid.new(Vector2i(5, 5))
	edge_only.place(Grid.blueprint(Vector2i(1, 3), Grid.BED), Vector2i.ZERO)
	_check(edge_only.rooms.is_empty(), "a door facing outside the map does not define an accessible room")

	var scene = Village.instantiate()
	root.add_child(scene)
	current_scene = scene
	for cell: Vector2i in [Vector2i.ZERO, Vector2i(7, 7), Vector2i(15, 14)]:
		_check(scene.grid_cell(scene.project(Vector2(cell) + Vector2(0.5, 0.5))) == cell, "frontal picking round trips")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_2
	key.pressed = true
	scene._unhandled_input(key)
	_check(scene.chosen == Grid.OVEN, "main scene can select the oven")
	key.physical_keycode = KEY_R
	scene._unhandled_input(key)
	_check(scene.rotation_steps == 1, "main scene rotates the plan")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = scene.project(Vector2(4.5, 3.5))
	scene._unhandled_input(click)
	_check(scene.grid.uses_at(Vector2i(4, 3)) == [Grid.OVEN], "building the oven blueprint derives baking")
	for direction: Array in [[KEY_UP, Vector2i.UP], [KEY_RIGHT, Vector2i.RIGHT], [KEY_DOWN, Vector2i.DOWN], [KEY_LEFT, Vector2i.LEFT]]:
		var before: Vector2i = scene.player
		var point: Vector2 = scene.project(Vector2(before))
		key.physical_keycode = direction[0]
		scene._unhandled_input(key)
		var drift: Vector2 = scene.project(Vector2(scene.player)) - point
		var expected: Vector2 = Vector2(direction[1])
		_check(scene.player == before + direction[1] and drift.normalized() == expected, "arrow keys move directly in the screen direction")
	key.physical_keycode = KEY_X
	scene._unhandled_input(key)
	_check(scene.player == Vector2i(7, 8) and scene.grid.rooms.size() == 1 and scene.life.day == 1, "main scene resets")
	await process_frame
	await process_frame
	print("%d/%d checks passed." % [checks - failures, checks])
	quit(1 if failures else 0)


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)
