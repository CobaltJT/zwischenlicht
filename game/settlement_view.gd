extends Node2D
## Front-facing three-quarter art. Height is visual only, the world is a flat grid.

const Grid = preload("res://game/settlement_grid.gd")
const Life = preload("res://game/settlement_life.gd")
const TILE := Vector2(46, 28)
const MAP_ORIGIN := Vector2(30, 116)
const PAPER := Color("#f4e3bf")
const MINT := Color("#bde0cd")
const ERASE_EDGE: StringName = &"erase_edge"
const ERASE_FURNITURE: StringName = &"erase_furniture"
const EDIT_COSTS := {Grid.WALL: 1, Grid.DOOR: 1, Grid.BED: 2, Grid.OVEN: 3}
const EDIT_NAMES := {Grid.WALL: "Wand", Grid.DOOR: "Tür", Grid.BED: "Bett", Grid.OVEN: "Ofen", ERASE_EDGE: "Wand/Tür entfernen", ERASE_FURNITURE: "Möbel entfernen"}

var grid: Grid
var life: Life
var player := Vector2i(7, 8)
var chosen := Grid.BED
var edit_tool: StringName = &""
var rotation_steps := 0
var show_noise := false
var status := ""
var resident_visual := Vector2(Life.GATE)
var baker_visual := Vector2(Life.BAKER_REST)
var actor_tween: Tween


func _ready() -> void:
	reset()


func reset() -> void:
	if actor_tween != null:
		actor_tween.kill()
	grid = Grid.new(Vector2i(16, 15))
	life = Life.new(grid)
	player = Vector2i(7, 8)
	chosen = Grid.BED
	edit_tool = &""
	rotation_steps = 0
	show_noise = false
	resident_visual = Vector2(life.resident_cell)
	baker_visual = Vector2(life.baker_cell)
	status = "Wähle einen Bauplatz. Das verlassene Backhaus steht bereits."
	queue_redraw()


func project(point: Vector2) -> Vector2:
	return MAP_ORIGIN + point * TILE


func grid_cell(point: Vector2) -> Vector2i:
	var p := (point - MAP_ORIGIN) / TILE
	return Vector2i(floori(p.x), floori(p.y))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var local_click: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			if edit_tool != &"":
				_apply_editor(local_click)
			elif chosen != &"":
				_build_at(grid_cell(local_click))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_build()
		queue_redraw()
	elif event is InputEventKey and event.pressed:
		var step := Vector2i.ZERO
		match event.physical_keycode:
			KEY_W, KEY_UP: step = Vector2i.UP
			KEY_S, KEY_DOWN: step = Vector2i.DOWN
			KEY_A, KEY_LEFT: step = Vector2i.LEFT
			KEY_D, KEY_RIGHT: step = Vector2i.RIGHT
		if step != Vector2i.ZERO:
			if grid.can_step(player, player + step):
				player += step
			queue_redraw()
		elif not event.echo:
			match event.physical_keycode:
				KEY_1:
					chosen = Grid.BED
					edit_tool = &""
				KEY_2:
					chosen = Grid.OVEN
					edit_tool = &""
				KEY_3: _select_editor(Grid.WALL)
				KEY_4: _select_editor(Grid.DOOR)
				KEY_5: _select_editor(Grid.BED)
				KEY_6: _select_editor(Grid.OVEN)
				KEY_7: _select_editor(ERASE_EDGE)
				KEY_8: _select_editor(ERASE_FURNITURE)
				KEY_R: rotation_steps = (rotation_steps + 1) % 4
				KEY_ESCAPE: _cancel_build()
				KEY_X: reset()
				KEY_SPACE: _advance()
				KEY_G: life.collect(player)
				KEY_E: life.set_home(grid_cell(get_local_mouse_position()))
				KEY_F: life.set_workplace(grid_cell(get_local_mouse_position()))
				KEY_L:
					show_noise = not show_noise
					status = "Lärmkarte ein (L)." if show_noise else "Lärmkarte aus (L)."
			queue_redraw()


func _cancel_build() -> void:
	chosen = &""
	edit_tool = &""
	status = "Baumodus beendet."


func _select_editor(tool: StringName) -> void:
	chosen = &""
	edit_tool = tool
	status = "Klick auf die nächste Zellkante." if _edge_tool() else "Klick auf eine Zelle."


func _edge_tool() -> bool:
	return edit_tool in [Grid.WALL, Grid.DOOR, ERASE_EDGE]


func nearest_edge(point: Vector2) -> Vector3i:
	var cell := grid_cell(point)
	var offset := point - project(Vector2(cell))
	var keys := [Vector3i(cell.x, cell.y, 0), Vector3i(cell.x + 1, cell.y, 1),
		Vector3i(cell.x, cell.y + 1, 0), Vector3i(cell.x, cell.y, 1)]
	var distances := [offset.y, TILE.x - offset.x, TILE.y - offset.y, offset.x]
	var nearest := 0
	for i in range(1, keys.size()):
		if distances[i] < distances[nearest]:
			nearest = i
	return keys[nearest]


func _edit_problem(point: Vector2) -> String:
	var cell := grid_cell(point)
	if not grid.contains(cell):
		return "Außerhalb der Karte."
	if _edge_tool():
		var old: StringName = grid.edges.get(nearest_edge(point), &"")
		var next_kind := &"" if edit_tool == ERASE_EDGE else edit_tool
		if old == next_kind:
			return "Diese Kante ist schon so."
	else:
		var old: StringName = grid.furniture.get(cell, &"")
		if edit_tool == ERASE_FURNITURE and old == &"":
			return "Hier steht kein Möbel."
		if edit_tool != ERASE_FURNITURE:
			if old != &"":
				return "Hier steht schon ein Möbel. Mit 8 kannst du es entfernen."
			if cell in [Life.GATE, Life.BAKER_REST, Life.WOODPILE, Life.SQUARE]:
				return "Dieser Platz bleibt für das Dorf frei."
	if life.wood < int(EDIT_COSTS.get(edit_tool, 0)):
		return "Zu wenig Holz. Am Vorratsplatz bringt G mehr."
	return ""


func _apply_editor(point: Vector2) -> void:
	var reason := _edit_problem(point)
	if not reason.is_empty():
		status = reason
		return
	var before := life.oven_reachable_from_rest()
	var cell := grid_cell(point)
	var changed := false
	if _edge_tool():
		changed = grid.set_edge(nearest_edge(point), &"" if edit_tool == ERASE_EDGE else edit_tool)
	else:
		changed = grid.set_furniture(cell, &"" if edit_tool == ERASE_FURNITURE else edit_tool)
	if not changed:
		return
	life.wood -= int(EDIT_COSTS.get(edit_tool, 0))
	status = "Gebaut. Umschlossene Räume brauchen eine Tür und bekommen ihre Nutzung durch Möbel."
	if edit_tool in [ERASE_EDGE, ERASE_FURNITURE]:
		status = "Entfernt. Die Raumnutzung wurde neu berechnet."
	_warn_oven_access(before)


func _warn_oven_access(had_access: bool) -> void:
	if had_access and not life.oven_reachable_from_rest():
		status = "Achtung: Der zugewiesene Ofen ist vom Friedhof aus nicht mehr erreichbar oder nutzbar."
		# Keep the familiar path warning explicit for an intact but disconnected room.
		if life.item_in_room(life.oven, Grid.OVEN) == life.oven:
			status = "Achtung: Der Weg vom Friedhof zum zugewiesenen Ofen ist jetzt versperrt."
		life.tell(status)


func _advance() -> void:
	var resident_start := life.resident_cell
	var baker_start := life.baker_cell
	life.advance()
	if actor_tween != null:
		actor_tween.kill()
	resident_visual = Vector2(resident_start)
	baker_visual = Vector2(baker_start)
	actor_tween = create_tween().set_parallel(true)
	actor_tween.tween_interval(0.01)
	_animate_route("resident_visual", life.resident_route, life.resident_cell)
	_animate_route("baker_visual", life.baker_route, life.baker_cell)
	actor_tween.finished.connect(queue_redraw)
	status = "Die Welt bleibt stehen, bis du wieder die Leertaste drückst."


func _animate_route(property: StringName, route: Array[Vector2i], destination: Vector2i) -> void:
	if route.size() <= 1:
		set(property, Vector2(destination))
		return
	var delay := 0.0
	for index in range(1, route.size()):
		actor_tween.tween_method(_draw_actor_motion.bind(property), Vector2(route[index - 1]), Vector2(route[index]), 0.08).set_delay(delay)
		delay += 0.08


func _draw_actor_motion(value: Vector2, property: StringName) -> void:
	set(property, value)
	queue_redraw()


func _placement_problem(plan: Dictionary) -> String:
	for cell: Vector2i in plan.cells:
		if cell in [Life.GATE, Life.BAKER_REST, Life.WOODPILE, Life.SQUARE]:
			return "Dieser Platz bleibt für das Dorf frei."
		if (life.resident_here and cell == life.resident_cell) or (life.baker_here and cell == life.baker_cell):
			return "Dort steht gerade jemand."
	var problem := grid.placement_problem(plan, player)
	if not problem.is_empty():
		return problem
	return "Zu wenig Holz. Am Vorratsplatz bringt G mehr." if life.wood < life.cost(chosen) else ""


func _build_at(cell: Vector2i) -> void:
	var plan := Grid.blueprint(cell, chosen, rotation_steps)
	var reason := _placement_problem(plan)
	if not reason.is_empty():
		status = reason
		return
	var had_oven_access := life.oven_reachable_from_rest()
	if grid.place(plan, player):
		life.wood -= life.cost(chosen)
		status = "Wohnstube gebaut. Mit E über dem Raum weist du sie Mara zu." if chosen == Grid.BED else "Backstube gebaut. Mit F über dem Raum weist du sie Ivo zu."
		_warn_oven_access(had_oven_access)


func _draw() -> void:
	if grid == null:
		return
	draw_rect(Rect2(0, 0, 1120, 720), Color("#1c272a") if not life.night else Color("#172233"))
	var hovered := grid_cell(get_local_mouse_position())
	var plan := Grid.blueprint(hovered, chosen, rotation_steps) if chosen != &"" and grid.contains(hovered) else {}
	var preview_cells: Array = plan.get("cells", [])
	var preview_ok: bool = not plan.is_empty() and _placement_problem(plan).is_empty()
	for y in range(grid.size.y):
		for x in range(grid.size.x):
			var cell := Vector2i(x, y)
			var ground := Rect2(project(Vector2(cell)), TILE)
			var light := (x + 2 * y) % 5 == 0
			var grass := Color("#648071") if light else Color("#587667")
			var fill := Color("#ae8f64") if grid.room_index.has(cell) or grid.foundations.has(cell) else grass
			if life.night:
				fill = fill.lerp(Color("#263454"), 0.46)
			if show_noise and life.baked_tonight and life.noisy_at(cell):
				fill = fill.lerp(Color("#d7916d"), 0.45)
			if cell in preview_cells:
				fill = Color("#84bd83") if preview_ok else Color("#c97c6d")
			draw_rect(ground, fill)
			draw_rect(ground, Color("#354c42"), false, 1.0)

	# Only the preview may extend past the footprint of an invalid edge placement.
	for edge_key: Vector3i in plan.get("edges", {}):
		if edge_key.x <= grid.size.x and edge_key.y <= grid.size.y:
			_draw_edge(edge_key, plan.edges[edge_key], true)
	var paintables: Array[Dictionary] = []
	for key: Vector3i in grid.edges:
		paintables.append({"kind": &"edge", "key": key, "depth": float(key.y) + (0.8 if key.z == 1 else 0.0)})
	for cell: Vector2i in grid.furniture:
		paintables.append({"kind": &"furniture", "cell": cell, "depth": float(cell.y) + 0.45})
	paintables.append({"kind": &"player", "pos": Vector2(player), "depth": player.y + 0.68})
	if life.resident_here or (actor_tween != null and actor_tween.is_running() and resident_visual != Vector2(Life.GATE)):
		paintables.append({"kind": &"resident", "pos": resident_visual, "depth": resident_visual.y + 0.66})
	if life.baker_here:
		paintables.append({"kind": &"baker", "pos": baker_visual, "depth": baker_visual.y + 0.67})
	_draw_stash()
	for marker: Array in [[Life.GATE, "Dorfweg"], [Life.SQUARE, "Dorfplatz"], [Life.BAKER_REST, "Alter Friedhof"]]:
		var at := project(Vector2(marker[0])) + Vector2(2, 22)
		draw_string(ThemeDB.fallback_font, at, marker[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PAPER)
	paintables.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth < b.depth)
	for thing: Dictionary in paintables:
		match thing.kind:
			&"edge": _draw_edge(thing.key, grid.edges[thing.key], false)
			&"furniture": _draw_furniture(thing.cell, grid.furniture[thing.cell])
			&"player": _draw_person(thing.pos, Color("#56a8bf"), Color("#ffe4ab"), "")
			&"resident": _draw_person(thing.pos, Color("#c47763"), Color("#f3c39f"), "Mara")
			&"baker": _draw_person(thing.pos, Color("#695582"), Color("#c2d4b8"), "Ivo")
	if edit_tool != &"" and grid.contains(hovered):
		var pointer := get_local_mouse_position()
		var color := Color("#e0d68b") if _edit_problem(pointer).is_empty() else Color("#dc8e7c")
		if _edge_tool():
			var key := nearest_edge(pointer)
			var corner := Vector2(key.x, key.y)
			draw_line(project(corner), project(corner + (Vector2.RIGHT if key.z == 0 else Vector2.DOWN)), color, 4, true)
		else:
			draw_rect(Rect2(project(Vector2(hovered)) + Vector2.ONE, TILE - 2 * Vector2.ONE), color, false, 3)
	_draw_night_cues()
	_draw_hud(hovered)


func _draw_night_cues() -> void:
	if not life.night or life.lit_oven == Life.NONE:
		return
	var spot := project(Vector2(life.lit_oven) + Vector2(0.5, 0.5))
	var sound := Color("#ffd299")
	# Show a localized source even when the optional radius view is off.
	draw_arc(spot + Vector2(-14, -4), 8, 2.45, 3.85, 8, sound, 1.8, true)
	draw_arc(spot + Vector2(14, -4), 8, -0.69, 0.69, 8, sound, 1.8, true)
	if life.sleeping_cell != Life.NONE and life.noisy_at(life.sleeping_cell):
		var bed_spot := project(Vector2(life.sleeping_cell) + Vector2(0.5, 0.5))
		draw_string(ThemeDB.fallback_font, bed_spot + Vector2(11, -9), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, sound)


func _draw_edge(key: Vector3i, kind: StringName, preview: bool) -> void:
	var corner := Vector2(key.x, key.y)
	var a := project(corner)
	var b := project(corner + (Vector2.RIGHT if key.z == 0 else Vector2.DOWN))
	var height := Vector2(0, -8 if kind == Grid.DOOR else -12)
	var top := Color("#e7cda0") if not life.night else Color("#b4b1b1")
	var face := Color("#997958") if not life.night else Color("#685c68")
	if preview:
		top = Color("#cde8c180")
		face = Color("#657b614d")
	if kind == Grid.DOOR:
		_draw_wall_piece(a, a.lerp(b, 0.23), height, top, face)
		_draw_wall_piece(a.lerp(b, 0.77), b, height, top, face)
		draw_line(a.lerp(b, 0.23), a.lerp(b, 0.77), Color("#e8bf7b"), 2, true)
	else:
		_draw_wall_piece(a, b, height, top, face)


func _draw_wall_piece(a: Vector2, b: Vector2, height: Vector2, top: Color, face: Color) -> void:
	if a.x != b.x:
		draw_colored_polygon(PackedVector2Array([a, b, b + height, a + height]), face)
	else:
		draw_line(a, b, face, 6, true)
	draw_line(a + height, b + height, top, 4, true)


func _draw_furniture(cell: Vector2i, item: StringName) -> void:
	var center := project(Vector2(cell) + Vector2(0.5, 0.5))
	if item == Grid.BED:
		draw_rect(Rect2(center + Vector2(-13, -10), Vector2(26, 17)), Color("#583b3a"))
		draw_rect(Rect2(center + Vector2(-11, -9), Vector2(22, 14)), Color("#b4656d"))
		draw_rect(Rect2(center + Vector2(-9, -8), Vector2(7, 11)), Color("#f0dec9"))
		if life.bed == cell:
			draw_circle(center + Vector2(14, 7), 3, Color("#e9d39b"))
	elif item == Grid.OVEN:
		var hot := cell == life.lit_oven
		draw_circle(center + Vector2(0, -4), 12, Color("#60453f"))
		draw_circle(center + Vector2(0, -7), 11, Color("#a56d54"))
		draw_rect(Rect2(center + Vector2(-5, -4), Vector2(10, 7)), Color("#422d2a"))
		draw_line(center + Vector2(-3, 1), center + Vector2(3, 1), Color("#ffb76e") if hot else Color("#78574b"), 3, true)
		if cell == life.oven:
			draw_circle(center + Vector2(14, 7), 3, Color("#e9d39b"))


func _draw_stash() -> void:
	var center := project(Vector2(Life.WOODPILE) + Vector2(0.5, 0.5))
	for row in range(3):
		draw_line(center + Vector2(-13 + row * 2, -7 + row * 6), center + Vector2(12 - row * 2, -7 + row * 6), Color("#b38a62"), 5, true)
		draw_circle(center + Vector2(12 - row * 2, -7 + row * 6), 2.8, Color("#e2c197"))


func _draw_person(cell: Vector2, coat: Color, skin: Color, label: String) -> void:
	var feet := project(cell + Vector2(0.5, 0.7))
	draw_circle(feet, 8, Color("#243039"))
	draw_line(feet - Vector2(0, 2), feet - Vector2(0, 13), coat, 10, true)
	draw_circle(feet - Vector2(0, 18), 6, skin)
	if not label.is_empty():
		draw_string(ThemeDB.fallback_font, feet + Vector2(-12, -29), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PAPER)


func _draw_hud(hovered: Vector2i) -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(30, 51), "Zwischenlicht", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, PAPER)
	var phase := "NACHT" if life.night else "TAG"
	draw_string(font, Vector2(31, 83), "%s %d     |     HOLZ %d     |     BROTE %d" % [phase, life.day, life.wood, life.bread], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MINT)
	draw_rect(Rect2(789, 115, 301, 422), Color("#263638"))
	draw_string(font, Vector2(807, 147), "Aus dem Dorf", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, PAPER)
	var y := 178.0
	for index in range(life.events.size() - 1, -1, -1):
		var message: String = life.events[index]
		for line: String in _wrap(message, 263.0, 15):
			if y > 510.0:
				break
			draw_string(font, Vector2(807, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PAPER if index == life.events.size() - 1 else MINT)
			y += 20.0
		y += 13.0
	if not life.first_week.is_empty():
		draw_string(font, Vector2(30, 566), life.first_week, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, PAPER)
	draw_rect(Rect2(0, 580, 1120, 140), Color("#263638"))
	var choice := "Wohnstube (5 Holz)" if chosen == Grid.BED else "Backstube (4 Holz)" if chosen == Grid.OVEN else "kein Grundriss"
	if edit_tool != &"":
		choice = EDIT_NAMES[edit_tool]
		var cost := int(EDIT_COSTS.get(edit_tool, 0))
		if cost > 0:
			choice += " (%d Holz)" % cost
	var names: PackedStringArray = []
	for use: StringName in grid.uses_at(hovered):
		names.append("Schlafen" if use == Grid.BED else "Backen")
	var hovered_name := ("leer" if names.is_empty() else " + ".join(names)) if grid.room_index.has(hovered) else "draußen"
	draw_string(font, Vector2(30, 609), "Auswahl: %s    |    Räume: %d    |    Nutzung unter Maus: %s" % [choice, grid.rooms.size(), hovered_name], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, PAPER)
	var detail := life.describe_activity_at(hovered)
	draw_string(font, Vector2(30, 635), status if detail.is_empty() else detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MINT)
	draw_string(font, Vector2(30, 657), "Pfeile / WASD: Gehen    1 / 2: Vorlagen    R: Drehen    Linksklick: Bauen    Rechtsklick: Abwählen", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PAPER)
	draw_string(font, Vector2(30, 680), "3: Wand    4: Tür    5: Bett    6: Ofen    7: Kante entfernen    8: Möbel entfernen", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PAPER)
	draw_string(font, Vector2(30, 703), "G: Holz sammeln    E: Wohnung zuweisen    F: Backstube zuweisen    Leertaste: Tageszeit    L: Lärmkarte    X: Neustart", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MINT)


func _wrap(message: String, width: float, font_size: int) -> Array[String]:
	var lines: Array[String] = []
	var line := ""
	for word: String in message.split(" "):
		var next := word if line.is_empty() else line + " " + word
		if ThemeDB.fallback_font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width and not line.is_empty():
			lines.append(line)
			line = word
		else:
			line = next
	if not line.is_empty():
		lines.append(line)
	return lines
