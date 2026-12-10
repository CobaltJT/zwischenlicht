extends RefCounted
## Pure grid state. A blueprint is a batch of edges and furniture, not a room type.

const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const WALL: StringName = &"wall"
const DOOR: StringName = &"door"
const BED: StringName = &"bed"
const OVEN: StringName = &"oven"

var size: Vector2i
# Vector3i(x, y, axis): axis 0 covers (x,y) -> (x+1,y); axis 1 -> (x,y+1).
var edges: Dictionary = {}
var furniture: Dictionary = {}
# Placement reservation prevents prototypes from stamping over existing furniture or floors.
var foundations: Dictionary = {}
var rooms: Array[Dictionary] = []
var room_index: Dictionary = {}


func _init(grid_size: Vector2i) -> void:
	size = grid_size


func contains(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


static func edge_key(a: Vector2i, b: Vector2i) -> Vector3i:
	var corner := Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))
	return Vector3i(corner.x, corner.y, 1 if a.x != b.x else 0)


func edge(a: Vector2i, b: Vector2i) -> StringName:
	return edges.get(edge_key(a, b), &"")


func can_step(a: Vector2i, b: Vector2i) -> bool:
	var delta := b - a
	return contains(a) and contains(b) and absi(delta.x) + absi(delta.y) == 1 and edge(a, b) != WALL


static func blueprint(origin: Vector2i, item: StringName, facing: int = 0) -> Dictionary:
	var dimensions := Vector2i(3, 2) if item == BED else Vector2i(3, 3)
	var local_door := Vector2i(1, dimensions.y - 1)
	var cells: Array[Vector2i] = []
	var segments: Dictionary = {}
	for y in range(dimensions.y):
		for x in range(dimensions.x):
			var cell := Vector2i(x, y)
			var position := origin + rotate_offset(cell, dimensions, facing)
			cells.append(position)
			for direction in DIRECTIONS:
				var adjacent := cell + direction
				if Rect2i(Vector2i.ZERO, dimensions).has_point(adjacent):
					continue
				var outside := origin + rotate_offset(adjacent, dimensions, facing)
				var is_door := cell == local_door and direction == Vector2i.DOWN
				segments[edge_key(position, outside)] = DOOR if is_door else WALL
	var item_cell := origin + rotate_offset(Vector2i(1, 0), dimensions, facing)
	return {"cells": cells, "edges": segments, "furniture": {item_cell: item}}


static func rotate_offset(cell: Vector2i, dimensions: Vector2i, facing: int) -> Vector2i:
	match posmod(facing, 4):
		1: return Vector2i(dimensions.y - 1 - cell.y, cell.x)
		2: return dimensions - Vector2i.ONE - cell
		3: return Vector2i(cell.y, dimensions.x - 1 - cell.x)
	return cell


func placement_problem(plan: Dictionary, player: Vector2i) -> String:
	for cell: Vector2i in plan.cells:
		if not contains(cell):
			return "Außerhalb der Karte"
		if cell == player:
			return "Hier stehst du"
		if foundations.has(cell) or furniture.has(cell) or room_index.has(cell):
			return "Fläche ist bereits bebaut"
	# A template may meet another wall at its perimeter, but may not stamp over an interior divider.
	for cell: Vector2i in plan.cells:
		for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var neighbor := cell + direction
			if neighbor in plan.cells and edge(cell, neighbor) != &"":
				return "Dort stehen bereits Wände oder Türen"
	return ""


func place(plan: Dictionary, player: Vector2i) -> bool:
	if not placement_problem(plan, player).is_empty():
		return false
	for cell: Vector2i in plan.cells:
		foundations[cell] = true
	for key: Vector3i in plan.edges:
		# A wall shared by two templates does not erase an existing door.
		if edges.get(key, &"") != DOOR:
			edges[key] = plan.edges[key]
	furniture.merge(plan.furniture)
	rebuild_rooms()
	return true


func contains_edge(key: Vector3i) -> bool:
	if key.z == 0:
		return key.x >= 0 and key.x < size.x and key.y >= 0 and key.y <= size.y
	if key.z == 1:
		return key.x >= 0 and key.x <= size.x and key.y >= 0 and key.y < size.y
	return false


func set_edge(key: Vector3i, kind: StringName) -> bool:
	if not contains_edge(key) or not kind in [&"", WALL, DOOR] or edges.get(key, &"") == kind:
		return false
	if kind == &"":
		edges.erase(key)
	else:
		edges[key] = kind
	rebuild_rooms()
	return true


func set_furniture(cell: Vector2i, kind: StringName) -> bool:
	if not contains(cell) or not kind in [&"", BED, OVEN] or furniture.get(cell, &"") == kind:
		return false
	if kind == &"":
		furniture.erase(cell)
	else:
		furniture[cell] = kind
	rebuild_rooms()
	return true


func rebuild_rooms() -> void:
	rooms.clear()
	room_index.clear()
	var visited: Dictionary = {}
	for y in range(size.y):
		for x in range(size.x):
			var start := Vector2i(x, y)
			if visited.has(start):
				continue
			var cells: Array[Vector2i] = [start]
			visited[start] = true
			var cursor := 0
			var indoors := true
			var has_door := false
			var uses: Array[StringName] = []
			while cursor < cells.size():
				var current := cells[cursor]
				cursor += 1
				var item: StringName = furniture.get(current, &"")
				if item in [BED, OVEN] and item not in uses:
					uses.append(item)
				for direction in DIRECTIONS:
					var neighbor := current + direction
					var divider := edge(current, neighbor)
					if divider == DOOR:
						# Rooms need access, not just a door painted onto the map edge.
						has_door = has_door or contains(neighbor)
					if divider != &"":
						continue
					if not contains(neighbor):
						indoors = false
					elif not visited.has(neighbor):
						visited[neighbor] = true
						cells.append(neighbor)
			if indoors and has_door:
				var index := rooms.size()
				rooms.append({"cells": cells, "uses": uses})
				for cell in cells:
					room_index[cell] = index


func uses_at(cell: Vector2i) -> Array[StringName]:
	if room_index.has(cell):
		return rooms[room_index[cell]].uses
	return []
