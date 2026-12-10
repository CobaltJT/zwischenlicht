extends Node2D
## Thin input and rendering layer for the model. Projection never changes grid coordinates.

const Grid = preload("res://game/settlement_grid.gd")
const HALF_TILE := Vector2(30, 15)
const MAP_ORIGIN := Vector2(560, 145)
const CELL_NONE := Vector2i(-100, -100)

var grid = Grid.new(Vector2i(16, 15))
var player := Vector2i(7, 7)
var chosen := Grid.BED
var rotation_steps := 0
var status := "Wähle einen Grundriss und such dir einen Bauplatz."


func project(point: Vector2) -> Vector2:
	return MAP_ORIGIN + Vector2((point.x - point.y) * HALF_TILE.x, (point.x + point.y) * HALF_TILE.y)


func grid_cell(point: Vector2) -> Vector2i:
	var p := (point - MAP_ORIGIN) / HALF_TILE
	return Vector2i(floori((p.x + p.y) * 0.5), floori((p.y - p.x) * 0.5))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and chosen != &"":
			var local_click: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			_build_at(grid_cell(local_click))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			chosen = &""
			status = "Baumodus beendet."
		queue_redraw()
	elif event is InputEventKey and event.pressed:
		var step := Vector2i.ZERO
		match event.physical_keycode:
			KEY_W, KEY_UP: step = Vector2i.UP
			KEY_S, KEY_DOWN: step = Vector2i.DOWN
			KEY_A, KEY_LEFT: step = Vector2i.LEFT
			KEY_D, KEY_RIGHT: step = Vector2i.RIGHT
			KEY_1:
				if not event.echo:
					chosen = Grid.BED
					status = "Wohnstube ausgewählt."
			KEY_2:
				if not event.echo:
					chosen = Grid.OVEN
					status = "Backstube ausgewählt."
			KEY_R:
				if not event.echo:
					rotation_steps = (rotation_steps + 1) % 4
			KEY_ESCAPE:
				chosen = &""
				status = "Baumodus beendet."
			KEY_X:
				if not event.echo:
					grid = Grid.new(grid.size)
					player = Vector2i(7, 7)
					chosen = Grid.BED
					rotation_steps = 0
					status = "Karte zurückgesetzt."
		if step != Vector2i.ZERO and grid.can_step(player, player + step):
			player += step
		queue_redraw()


func _build_at(cell: Vector2i) -> void:
	var plan := Grid.blueprint(cell, chosen, rotation_steps)
	var reason: String = grid.placement_problem(plan, player)
	if not reason.is_empty():
		status = reason
		return
	if grid.place(plan, player):
		status = "Gebaut. Die Nutzung ergibt sich aus der Einrichtung."


func diamond(cell: Vector2i) -> PackedVector2Array:
	var p := Vector2(cell)
	return PackedVector2Array([project(p), project(p + Vector2.RIGHT), project(p + Vector2.ONE), project(p + Vector2.DOWN)])


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1120, 720), Color("#1c272a"))
	var hovered := grid_cell(get_local_mouse_position())
	var plan := Grid.blueprint(hovered, chosen, rotation_steps) if chosen != &"" and grid.contains(hovered) else {}
	var preview_cells: Array = plan.get("cells", [])
	var preview_ok: bool = not plan.is_empty() and grid.placement_problem(plan, player).is_empty()
	for y in range(grid.size.y):
		for x in range(grid.size.x):
			var cell := Vector2i(x, y)
			var points := diamond(cell)
			var grass := Color("#567563") if (x + 2 * y) % 5 == 0 else Color("#51705e")
			var fill := Color("#aa875c") if grid.foundations.has(cell) else grass
			if cell in preview_cells:
				fill = Color("#84bd83") if preview_ok else Color("#c97c6d")
			draw_colored_polygon(points, fill)
			points.append(points[0])
			draw_polyline(points, Color("#354c42"), 1.0, true)
	for key: Vector3i in grid.edges:
		_draw_edge(key, grid.edges[key], false)
	for key: Vector3i in plan.get("edges", {}):
		_draw_edge(key, plan.edges[key], true)
	for cell: Vector2i in grid.furniture:
		_draw_furniture(cell, grid.furniture[cell])
	var feet := project(Vector2(player) + Vector2(0.5, 0.5))
	draw_circle(feet, 8, Color("#22313a"))
	draw_line(feet - Vector2(0, 3), feet - Vector2(0, 18), Color("#498eaa"), 11, true)
	draw_circle(feet - Vector2(0, 23), 6, Color("#ffe4ab"))
	_draw_hud(hovered if grid.contains(hovered) else CELL_NONE)


func _draw_edge(key: Vector3i, kind: StringName, preview: bool) -> void:
	var corner := Vector2(key.x, key.y)
	var a := project(corner)
	var b := project(corner + (Vector2.RIGHT if key.z == 0 else Vector2.DOWN))
	if kind == Grid.DOOR:
		var trim := Color("#e8bf7b") if not preview else Color("#e8bf7bc0")
		draw_line(a, a.lerp(b, 0.24), trim, 4, true)
		draw_line(a.lerp(b, 0.76), b, trim, 4, true)
	else:
		var stroke := Color("#dfc59c") if not preview else Color("#cde8c180")
		draw_line(a + Vector2(0, 2), b + Vector2(0, 2), Color("#554b3b"), 5, true)
		draw_line(a, b, stroke, 4, true)


func _draw_furniture(cell: Vector2i, item: StringName) -> void:
	var center := project(Vector2(cell) + Vector2(0.5, 0.5))
	if item == Grid.BED:
		draw_rect(Rect2(center + Vector2(-13, -10), Vector2(26, 17)), Color("#583b3a"))
		draw_rect(Rect2(center + Vector2(-11, -9), Vector2(22, 14)), Color("#b4656d"))
		draw_rect(Rect2(center + Vector2(-9, -8), Vector2(7, 11)), Color("#f0dec9"))
	elif item == Grid.OVEN:
		draw_circle(center + Vector2(0, -4), 13, Color("#60453f"))
		draw_circle(center + Vector2(0, -7), 12, Color("#a56d54"))
		draw_rect(Rect2(center + Vector2(-5, -4), Vector2(10, 7)), Color("#422d2a"))
		draw_line(center + Vector2(-3, 1), center + Vector2(3, 1), Color("#ffb76e"), 2, true)


func _draw_hud(hovered: Vector2i) -> void:
	var font := ThemeDB.fallback_font
	var paper := Color("#f4e3bf")
	draw_string(font, Vector2(32, 54), "Zwischenlicht", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, paper)
	draw_string(font, Vector2(33, 82), "BAUPROTOTYP  /  FREIES PLATZIEREN", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#a5c9b9"))
	draw_rect(Rect2(0, 603, 1120, 117), Color("#263638"))
	var chosen_name := "Wohnstube" if chosen == Grid.BED else "Backstube" if chosen == Grid.OVEN else "kein Grundriss"
	var names: PackedStringArray = []
	for usage: StringName in grid.uses_at(hovered):
		names.append("Schlafen" if usage == Grid.BED else "Backen")
	var hovered_name := "draußen"
	if grid.room_index.has(hovered):
		hovered_name = "leer" if names.is_empty() else " + ".join(names)
	draw_string(font, Vector2(32, 633), "Auswahl: %s    |    Räume: %d    |    Nutzung unter Maus: %s" % [chosen_name, grid.rooms.size(), hovered_name], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, paper)
	draw_string(font, Vector2(32, 660), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#c1dacc"))
	draw_string(font, Vector2(32, 692), "WASD / Pfeile: Gehen    1 / 2: Grundriss    R: Drehen    Linksklick: Bauen    Rechtsklick: Abwählen    X: Neustart", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#a5c9b9"))
