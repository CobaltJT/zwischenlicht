extends SceneTree

const Grid = preload("res://game/settlement_grid.gd")
const Life = preload("res://game/settlement_life.gd")
const Village = preload("res://game/settlement.tscn")
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var model := Grid.new(Vector2i(16, 15))
	var village := Life.new(model)
	_check(village.resident_here and not village.baker_here, "Mara arrives before Ivo")
	_check(not village.set_home(Vector2i(5, 5)), "an empty field cannot host a household")
	_check(model.place(Grid.blueprint(Vector2i(10, 4), Grid.BED), Life.NONE), "a home can be built beside the oven")
	var close := Vector2i(11, 4)
	_check(village.set_home(close), "the noisy home is allowed")
	_check(village.path(Life.GATE, close).size() > 1, "Mara can route through the house's door")
	_check(not village.collect(Vector2i(8, 8)), "wood cannot be collected from across the map")
	_check(village.collect(Life.WOODPILE) and village.wood == 16, "wood can be gathered near the stash")
	_next_day(village)
	_check(village.baker_here and village.day == 2, "Ivo arrives on day two")
	village.advance()
	_check(village.night and village.baked_tonight and village.bread == 1, "Ivo bakes at night without demand")
	_check(village.resident_cell == close and village.baker_cell == Life.STARTER_OVEN, "both villagers take their actual routes")
	_check("klopft" in village.describe_activity_at(Life.STARTER_OVEN), "the used oven explains its current activity on inspection")
	_check("Ivos Klopfen" in village.describe_activity_at(close), "the occupied bed links the disturbance to Ivo at night")
	_check(village.describe_activity_at(Vector2i.ZERO).is_empty(), "unrelated tiles do not present false clues")
	village.advance()
	_check(village.interrupted_nights == 1, "a nearby occupied bedroom gets disturbed")
	_check("Ivos Klopfen" in village.events[-1], "the first dawn report names the source without the noise overlay")
	_check(village.disturbance_night == 2 and village.disturbance_bed == close and village.disturbance_oven == Life.STARTER_OVEN, "the morning keeps the last actual source and bed")
	_check("Nacht 2" in village.describe_activity_at(close) and "Von diesem Ofen" in village.describe_activity_at(Life.STARTER_OVEN), "both cells explain the previous night's disturbance")
	_check(village.resident_cell == Life.SQUARE and village.baker_cell == Life.BAKER_REST, "Mara goes to the square by day while Ivo rests")
	_next_day(village)
	_check(village.interrupted_nights == 2 and "anderes Dorf" in village.events[-1], "the second noisy night has a clear warning")
	_next_day(village)
	_next_day(village)
	_check(not village.resident_here and village.bed == Life.NONE, "ignoring warnings can make the household leave")
	_check(model.place(Grid.blueprint(Vector2i(2, 7), Grid.BED), Life.NONE), "more space is available without a placement restriction")
	_check(village.set_home(Vector2i(3, 7)) and village.resident_here, "a new assignment can bring Mara back")
	_next_day(village)
	_check(village.interrupted_nights == 0 and village.bread == 5, "a distant bedroom solves the issue while the old oven keeps baking")
	_check(village.disturbance_night == 0 and village.describe_activity_at(Life.STARTER_OVEN).is_empty(), "a quiet morning does not label the oven as a current disturbance")
	_next_day(village)
	_check(village.day == 8 and "Beide wohnen im Dorf" in village.first_week, "the seven-day result is recorded")
	_next_day(village)
	_check(village.day == 9, "the assessment does not lock or end the game")

	var second_map := Grid.new(Vector2i(16, 15))
	var second := Life.new(second_map)
	_check(second_map.place(Grid.blueprint(Vector2i(10, 4), Grid.BED), Life.NONE), "alternative scenario places the house")
	_check(second.set_home(close), "alternative starts with the same home")
	for i in range(3):
		_next_day(second)
	_check(second.interrupted_nights == 2, "the same conflict reproduces deterministically")
	_check(second_map.place(Grid.blueprint(Vector2i(11, 8), Grid.OVEN), Life.NONE), "alternative builds a different bakery")
	second.advance()
	_check(second.set_workplace(Vector2i(12, 8)), "a reachable new bakery can be assigned")
	_check(second.noisy_at(close) and second.lit_oven == Life.STARTER_OVEN, "reassignment does not rewrite a night that has already started")
	second.advance()
	_check(second.interrupted_nights == 3, "Mara still hears the oven that was actually in use")
	_check(second.disturbance_oven == Life.STARTER_OVEN and second.describe_activity_at(Vector2i(12, 8)).is_empty(), "changing assignments overnight cannot mislabel the source on the map")
	_next_day(second)
	_check(second.bed == close and second.interrupted_nights == 0 and second.bread == 4, "moving the work site solves the conflict without moving the home")

	var scene = Village.instantiate()
	root.add_child(scene)
	current_scene = scene

	_check(not scene.show_noise, "the optional overlay is off by default")
	var overlay := InputEventKey.new()
	overlay.physical_keycode = KEY_L
	overlay.pressed = true
	scene._unhandled_input(overlay)
	_check(scene.show_noise, "the overlay remains available with L")
	scene._unhandled_input(overlay)
	_check(not scene.show_noise, "the overlay can be hidden again")
	scene._build_at(Vector2i(10, 4))
	_check(scene.grid.uses_at(close) == [Grid.BED] and scene.life.wood == 7, "the running scene charges wood for construction")
	scene.life.wood = 0
	scene._build_at(Vector2i(2, 7))
	_check(scene.grid.uses_at(Vector2i(3, 7)).is_empty() and scene.life.wood == 0, "an unaffordable placement changes nothing")
	scene.life.set_home(close)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	scene._unhandled_input(key)
	await create_timer(0.4).timeout
	_check(scene.life.night and scene.actor_tween != null, "Space advances the simulation from the scene")
	scene._unhandled_input(key)
	await create_timer(0.1).timeout
	_check(scene.life.day == 2 and scene.life.baker_here, "scene brings in Ivo on the next day")
	_test_connected_doors(scene)
	_test_free_building(scene)
	_test_blocked_departure(scene)
	print("%d/%d week checks passed." % [checks - failures, checks])
	quit(1 if failures else 0)


func _test_connected_doors(scene: Node2D) -> void:
	scene.reset()
	scene.player = Vector2i(5, 8)
	var footprint := Vector2i(7, 7)
	var common_door := Grid.edge_key(Vector2i(8, 6), Vector2i(8, 7))
	scene.rotation_steps = 2
	scene._build_at(footprint)
	_check(scene.grid.foundations.has(footprint) and scene.life.wood == 7, "door-to-door build stays legal and pays the normal cost")
	_check(scene.grid.edges[common_door] == Grid.DOOR and scene.grid.rooms.size() == 2, "both indoor rooms share the original door")
	_check(scene.life.path(Life.BAKER_REST, Life.STARTER_OVEN).is_empty(), "both shared-door rooms have no path from outside")
	_check(not scene.life.set_home(Vector2i(8, 8)), "Mara cannot reach the bed from the road")
	_check("versperrt" in scene.status, "a legal build explicitly warns that Ivo's oven route was cut")
	_next_day(scene.life)
	scene.life.advance()
	_check(not scene.life.baked_tonight and "keinen Weg" in scene.life.events[-1], "the night journal explains the blocked route rather than merely reporting silence")
	scene.life.advance()
	scene.chosen = Grid.OVEN
	scene.rotation_steps = 0
	scene._build_at(Vector2i(11, 8))
	_check(scene.life.set_workplace(Vector2i(12, 8)), "a different reachable oven can be assigned")
	scene.life.advance()
	_check(scene.life.baked_tonight and scene.life.bread == 1, "Ivo resumes his ritual the following night")

	scene.reset()
	scene.player = Vector2i(5, 8)
	scene._build_at(footprint)
	_check(not scene.life.path(Life.BAKER_REST, Life.STARTER_OVEN).is_empty() and not "versperrt" in scene.status, "the same footprint with an exterior door still works and does not warn")
	_next_day(scene.life)
	scene.life.advance()
	_check(scene.life.baked_tonight and scene.life.bread == 1, "Ivo bakes in the normal adjacent layout")


func _test_free_building(scene: Node2D) -> void:
	scene.reset()
	scene.life.wood = 24
	var room := Vector2i(3, 5)
	var north := Vector3i(3, 5, 0)
	var south := Vector3i(3, 6, 0)
	# Hand-built 2x1 room with an outside-facing door on the first cell.
	for x in [3, 4]:
		_edge_input(scene, KEY_3, Vector3i(x, 5, 0))
		_edge_input(scene, KEY_3, Vector3i(x, 6, 0))
	_edge_input(scene, KEY_3, Vector3i(3, 5, 1))
	_edge_input(scene, KEY_3, Vector3i(5, 5, 1))
	_check(not scene.grid.room_index.has(room), "a completely walled area without a door is not a room")
	_check(scene.life.wood == 18, "six edges cost six wood")
	_edge_input(scene, KEY_4, south)
	_check(scene.grid.room_index.has(room) and scene.grid.uses_at(room).is_empty(), "a door turns the custom floor into an empty room")
	_check(scene.grid.can_step(room + Vector2i.DOWN, room), "a hand-placed door is traversable")
	_edge_input(scene, KEY_4, south)
	_check(scene.life.wood == 17, "clicking the same edge again does not charge wood")
	_build_input(scene, KEY_5, scene.project(Vector2(room) + Vector2(0.5, 0.5)))
	_build_input(scene, KEY_6, scene.project(Vector2(room + Vector2i.RIGHT) + Vector2(0.5, 0.5)))
	_check(scene.grid.uses_at(room).has(Grid.BED) and scene.grid.uses_at(room).has(Grid.OVEN), "hand-placed objects make one room usable for sleeping and baking")
	_check(scene.life.wood == 12 and scene.life.set_home(room), "Mara can use the custom room")
	_check(scene.life.set_workplace(room + Vector2i.RIGHT), "Ivo can use its oven too")
	_edge_input(scene, KEY_7, north)
	_check(not scene.grid.room_index.has(room) and scene.grid.furniture.has(room), "opening a wall removes the room without deleting its furniture")
	_check("Ofen" in scene.status, "making the assigned oven invalid warns the player")
	_edge_input(scene, KEY_3, north)
	_check(scene.grid.uses_at(room).has(Grid.BED), "restoring the wall restores room use")
	_build_input(scene, KEY_8, scene.project(Vector2(room) + Vector2(0.5, 0.5)))
	_check(scene.grid.uses_at(room) == [Grid.OVEN], "removing the bed leaves the room and the oven")
	scene.life.advance()
	_check(scene.life.sleeping_cell == Life.NONE and "kein benutzbares Bett" in scene.life.events[-1], "the old assignment doesn't let Mara sleep in a removed bed")
	_check(not scene.grid.set_edge(Vector3i(-1, 0, 0), Grid.WALL), "invalid edge coordinates are rejected")
	scene.life.wood = 0
	_edge_input(scene, KEY_3, Vector3i(4, 8, 0))
	_check(not scene.grid.edges.has(Vector3i(4, 8, 0)) and "Zu wenig" in scene.status, "an unaffordable wall does not change the layout")


func _test_blocked_departure(scene: Node2D) -> void:
	scene.reset()
	var close := Vector2i(11, 4)
	var exit := Vector3i(11, 6, 0)
	scene._build_at(Vector2i(10, 4))
	_check(scene.life.set_home(close), "Mara can use the initially open home")
	for i in range(4):
		_next_day(scene.life)
	scene._advance()
	_check(scene.life.day == 5 and scene.life.interrupted_nights == 3 and scene.life.resident_cell == close and scene.life.baked_tonight, "on the fourth noisy night Mara is already in bed")
	_edge_input(scene, KEY_3, exit)
	_check(scene.grid.edges[exit] == Grid.WALL and scene.life.wood == 6, "replacing the only exit is allowed and paid for")
	_check(scene.life.path(close, Life.GATE).is_empty() and scene.life.oven_reachable_from_rest(), "only Mara's exit is blocked")
	scene._advance()
	_check(scene.life.resident_here and scene.life.resident_cell == close and scene.life.bed == close and scene.life.resident_route.is_empty(), "a blocked departure must not teleport Mara or clear her home")
	var blocked := "Mara will ausziehen"
	_check(scene.life.events[-1].begins_with(blocked) and "versperrt" in scene.life.events[-1], "the journal distinguishes a blocked intention from a completed departure")
	_check("versperrt" in scene.life.describe_activity_at(close), "Mara's position explains the blocked route on inspection")
	scene._advance()
	scene._advance()
	var notices := 0
	for event: String in scene.life.events:
		if event.begins_with(blocked):
			notices += 1
	_check(scene.life.resident_here and scene.life.resident_cell == close and notices == 1, "Mara stays put without repeating the blocked notice each phase")
	_edge_input(scene, KEY_4, exit)
	scene._advance()
	_check(not scene.life.resident_here and scene.life.resident_cell == Life.GATE and scene.life.bed == Life.NONE, "restoring the exit completes the departure at the next phase")
	var route: Array[Vector2i] = scene.life.resident_route
	var legal_route := route.size() > 1 and route[0] == close and route[-1] == Life.GATE
	for i in range(1, route.size()):
		legal_route = legal_route and scene.grid.can_step(route[i - 1], route[i])
	_check(legal_route, "the departing resident uses the restored traversable route")
	scene._advance()
	var departures := 0
	for event: String in scene.life.events:
		if event.begins_with("Mara ist ausgezogen"):
			departures += 1
	_check(departures == 1 and scene.life.resident_route.is_empty(), "the move-out is recorded only once")


func _edge_input(scene: Node2D, keycode: Key, edge: Vector3i) -> void:
	var click: Vector2 = scene.project(Vector2(edge.x, edge.y)) + (Vector2(12, 1) if edge.z == 0 else Vector2(1, 12))
	_build_input(scene, keycode, click)


func _build_input(scene: Node2D, keycode: Key, position: Vector2) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.pressed = true
	scene._unhandled_input(key)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = position
	scene._unhandled_input(click)


func _next_day(village: Life) -> void:
	village.advance()
	village.advance()


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)
