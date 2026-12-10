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
	village.advance()
	_check(village.interrupted_nights == 1, "a nearby occupied bedroom gets disturbed")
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
	_next_day(second)
	_check(second.bed == close and second.interrupted_nights == 0 and second.bread == 4, "moving the work site solves the conflict without moving the home")

	var scene = Village.instantiate()
	root.add_child(scene)
	current_scene = scene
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


func _next_day(village: Life) -> void:
	village.advance()
	village.advance()


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)
