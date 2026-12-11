extends RefCounted
## Deterministic phase simulation. Villagers use the same traversable edges as the player.

const Grid = preload("res://game/settlement_grid.gd")
const NONE := Vector2i(-100, -100)
const GATE := Vector2i(1, 12)
const BAKER_REST := Vector2i(13, 11)
const SQUARE := Vector2i(5, 11)
const WOODPILE := Vector2i(2, 2)
const STARTER_OVEN := Vector2i(8, 4)
const NOISE_RADIUS := 4
const HOUSE_COST := 5
const BAKERY_COST := 4

var grid
var day := 1
var night := false
var wood := 12
var resident_cell := GATE
var baker_cell := BAKER_REST
var bed := NONE
var oven := STARTER_OVEN
var resident_here := true
var departure_pending := false
var baker_here := false
var interrupted_nights := 0
var baked_tonight := false
var lit_oven := NONE
var sleeping_cell := NONE
# The last disturbed night is a snapshot, not an inference from the current assignments.
var disturbance_night := 0
var disturbance_bed := NONE
var disturbance_oven := NONE
var bread := 0
var first_week := ""
var events: Array[String] = []
var resident_route: Array[Vector2i] = []
var baker_route: Array[Vector2i] = []


func _init(world: Grid) -> void:
	grid = world
	# A disused bakery is already available; the player decides whether to use it.
	grid.place(Grid.blueprint(STARTER_OVEN + Vector2i.LEFT, Grid.OVEN), NONE)
	tell("Mara wartet am Dorfweg auf ein Zuhause. Baue eine Wohnstube und weise sie mit E zu.")


func cost(kind: StringName) -> int:
	match kind:
		Grid.BED: return HOUSE_COST
		Grid.OVEN: return BAKERY_COST
	return 0


func collect(player: Vector2i) -> bool:
	if not grid.can_step(player, WOODPILE) and player != WOODPILE:
		tell("G sammelt Holz am Vorratsplatz links oben. Geh näher heran.")
		return false
	wood += 4
	tell("Vier Holz gesammelt. Der Holzvorrat dort ist für diesen Test unbegrenzt.")
	return true


func set_home(cell: Vector2i) -> bool:
	if departure_pending:
		tell("Mara will erst ausziehen. Sobald sie gegangen ist, kannst du ihr ein neues Zuhause anbieten.")
		return false
	var target := item_in_room(cell, Grid.BED)
	if target == NONE or path(resident_cell if resident_here else GATE, target).is_empty():
		tell("Mara braucht ein erreichbares Bett in einem Raum mit Tür.")
		return false
	var returning := not resident_here
	if returning:
		resident_here = true
		resident_cell = GATE
		interrupted_nights = 0
	bed = target
	tell("Mara kommt wieder ins Dorf." if returning else "Mara hat jetzt ein Zuhause. Nachts schläft sie dort.")
	return true


func set_workplace(cell: Vector2i) -> bool:
	var target := item_in_room(cell, Grid.OVEN)
	if target == NONE or path(baker_cell, target).is_empty():
		tell("Der Bäcker braucht einen erreichbaren Ofen in einem Raum mit Tür.")
		return false
	oven = target
	tell("Ivo backt ab der nächsten Nacht an diesem Ofen.")
	return true


func oven_reachable_from_rest() -> bool:
	return oven != NONE and item_in_room(oven, Grid.OVEN) == oven and not path(BAKER_REST, oven).is_empty()


func item_in_room(cell: Vector2i, kind: StringName) -> Vector2i:
	if not grid.room_index.has(cell):
		return NONE
	if grid.furniture.get(cell, &"") == kind:
		return cell
	for position: Vector2i in grid.rooms[grid.room_index[cell]].cells:
		if grid.furniture.get(position, &"") == kind:
			return position
	return NONE


func advance() -> void:
	resident_route.clear()
	baker_route.clear()
	if night:
		_dawn()
	else:
		_nightfall()


func _nightfall() -> void:
	night = true
	baked_tonight = false
	lit_oven = NONE
	sleeping_cell = NONE
	var oven_report := "Der Ofen bleibt still."
	if baker_here:
		if oven == NONE or item_in_room(oven, Grid.OVEN) != oven:
			oven_report = "Ivo hat keinen Ofen in einem Raum mit Tür. Mit F kannst du eine Backstube zuweisen."
		else:
			baker_route = path(baker_cell, oven)
			if baker_route.is_empty():
				oven_report = "Ivo findet keinen Weg zu seinem Ofen. Mit F kannst du eine erreichbare Backstube zuweisen."
			else:
				baker_cell = oven
				lit_oven = oven
				baked_tonight = true
				bread += 1
				oven_report = "Klopf, klopf: Ivo arbeitet am Ofen, wie jede Nacht zu Lebzeiten."
	var sleep_report := ""
	if departure_pending:
		_try_departure()
	elif resident_here and bed != NONE:
		if item_in_room(bed, Grid.BED) == bed:
			resident_route = path(resident_cell, bed)
		if resident_route.is_empty():
			sleep_report = " Mara erreicht kein benutzbares Bett. Mit E kannst du ihr einen Schlafplatz zuweisen."
		else:
			resident_cell = bed
			sleeping_cell = bed
	tell("Nacht %d. %s%s" % [day, oven_report, sleep_report])


func _dawn() -> void:
	var slept := sleeping_cell != NONE
	disturbance_night = 0
	disturbance_bed = NONE
	disturbance_oven = NONE
	if departure_pending:
		_try_departure()
	elif resident_here and slept:
		if baked_tonight and noisy_at(sleeping_cell):
			disturbance_night = day
			disturbance_bed = sleeping_cell
			disturbance_oven = lit_oven
			interrupted_nights += 1
			match interrupted_nights:
				1: tell("Mara: »Ivos Klopfen war bis zu meinem Bett zu hören. Ich bin davon wach geworden.«")
				2: tell("Mara: »Schon wieder Ivos Ofen. Noch ein paar solcher Nächte, dann suche ich mir ein anderes Dorf.«")
				3: tell("Mara: »Ich brauche einen ruhigeren Schlafplatz. Morgen entscheide ich.«")
				4:
					departure_pending = true
					if not _try_departure():
						tell("Mara will ausziehen, aber ihr Weg zum Dorfweg ist versperrt.")
		else:
			if interrupted_nights > 0:
				tell("Mara: »Heute konnte ich endlich wieder schlafen.«")
			interrupted_nights = 0
	if day == 7:
		var settled := resident_here and slept and interrupted_nights == 0
		first_week = "Woche 1: Beide wohnen im Dorf, Mara schlief ruhig und Ivo hat gebacken." if settled and baked_tonight else "Woche 1: Noch nicht eingespielt. Du kannst weiterspielen und umbauen."
		tell(first_week)
	day += 1
	night = false
	baked_tonight = false
	lit_oven = NONE
	sleeping_cell = NONE
	if resident_here and not departure_pending and bed != NONE:
		resident_route = path(resident_cell, SQUARE)
		if not resident_route.is_empty():
			resident_cell = SQUARE
	if day == 2:
		baker_here = true
		tell("Ivo ist angekommen. Er schläft tagsüber und sucht nachts seinen Ofen auf.")
	elif baker_here:
		baker_route = path(baker_cell, BAKER_REST)
		if not baker_route.is_empty():
			baker_cell = BAKER_REST


func _try_departure() -> bool:
	resident_route = path(resident_cell, GATE)
	if resident_route.is_empty():
		return false
	resident_cell = GATE
	resident_here = false
	departure_pending = false
	bed = NONE
	tell("Mara ist ausgezogen. Mit E kannst du ihr später ein neues Zuhause anbieten.")
	return true


func describe_activity_at(cell: Vector2i) -> String:
	if departure_pending and cell == resident_cell:
		return "Mara will ausziehen. Beim letzten Versuch war ihr Weg zum Dorfweg versperrt."
	if night and cell != NONE:
		if cell == lit_oven:
			return "Ivo backt und klopft den Teig."
		if cell == sleeping_cell:
			return "Mara hört Ivos Klopfen am Bett." if noisy_at(cell) else "Mara schläft hier."
	if disturbance_night > 0:
		if cell == disturbance_oven:
			return "Nacht %d: Von diesem Ofen kam der Lärm." % disturbance_night
		if cell == disturbance_bed:
			return "Nacht %d: Hier hat Ivos Klopfen Mara geweckt." % disturbance_night
	return ""


func noisy_at(cell: Vector2i) -> bool:
	var delta := cell - lit_oven
	return lit_oven != NONE and absi(delta.x) + absi(delta.y) <= NOISE_RADIUS


func path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	if not grid.contains(start) or not grid.contains(goal):
		return []
	var queue: Array[Vector2i] = [start]
	var previous: Dictionary = {start: start}
	var index := 0
	while index < queue.size():
		var cell := queue[index]
		index += 1
		if cell == goal:
			var route: Array[Vector2i] = [goal]
			while route[-1] != start:
				route.append(previous[route[-1]])
			route.reverse()
			return route
		for delta: Vector2i in Grid.DIRECTIONS:
			var next := cell + delta
			if not previous.has(next) and grid.can_step(cell, next):
				previous[next] = cell
				queue.append(next)
	return []


func tell(message: String) -> void:
	events.append(message)
	if events.size() > 5:
		events.pop_front()
