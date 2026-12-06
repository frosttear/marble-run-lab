extends Control

const Course := preload("res://course.gd")
const RaceOpponent := preload("res://race_opponent.gd")
const SAMPLE_COUNT := 128
const REFRESH_SECONDS := 1.0 / 20.0

var route := PackedVector2Array()
var half_widths := PackedFloat32Array()
var branch_line := PackedVector2Array()
var track_length := 1.0
var x_range := Vector2(-5.0, 5.0)
var map_rect := Rect2()
var track_layer := Control.new()
var markers := Control.new()
var refresh_wait := 0.0


func _ready() -> void:
	for layer in [track_layer, markers]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track_layer.draw.connect(draw_track)
	resized.connect(rebuild_projection)


func set_course(course: Course) -> void:
	route.clear()
	half_widths.clear()
	branch_line.clear()
	track_length = course.goal_distance
	x_range = Vector2(INF, -INF)
	for i in SAMPLE_COUNT + 1:
		var distance := track_length * i / SAMPLE_COUNT
		var x := course.center_at(distance)
		var width := course.width_at(distance)
		x_range.x = minf(x_range.x, x - width)
		x_range.y = maxf(x_range.y, x + width)
		route.append(Vector2(x, distance))
		half_widths.append(width)
	var branch := course.bonus_route
	if branch != Vector3.ZERO:
		for i in range(13):
			var distance := lerpf(branch.x, branch.y, i / 12.0)
			var offset := 3.45 if course.garden else 2.55
			branch_line.append(Vector2(course.center_at(distance) + branch.z * offset, distance))
	refresh_wait = 0.0
	rebuild_projection()


func rebuild_projection() -> void:
	var padding := minf(size.x, size.y) * 0.13
	map_rect = Rect2(Vector2.ONE * padding, (size - Vector2.ONE * padding * 2.0).max(Vector2.ONE))
	track_layer.queue_redraw()
	markers.queue_redraw()


func map_position(x: float, distance: float) -> Vector2:
	# Compress the length more than the width so gentle curves remain legible.
	return map_rect.position + map_rect.size * Vector2(
		clampf(inverse_lerp(x_range.x, x_range.y, x), 0.0, 1.0),
		1.0 - clampf(distance / track_length, 0.0, 1.0))


func draw_track() -> void:
	if route.is_empty():
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in route.size():
		var point := route[i]
		left.append(map_position(point.x - half_widths[i], point.y))
		right.append(map_position(point.x + half_widths[i], point.y))
	var outline := left.duplicate()
	for i in range(right.size() - 1, -1, -1):
		outline.append(right[i])
	track_layer.draw_colored_polygon(outline, Color("#3c516d"))
	track_layer.draw_polyline(left, Color("#668099"), 2.0, true)
	track_layer.draw_polyline(right, Color("#668099"), 2.0, true)
	if not branch_line.is_empty():
		var branch := PackedVector2Array()
		for point in branch_line:
			branch.append(map_position(point.x, point.y))
		track_layer.draw_polyline(branch, Color("#ba92ee"), 2.1, true)
	var start := map_position(route[0].x, 0.0)
	var finish := map_position(route[-1].x, track_length)
	var radius := minf(size.x, size.y) * 0.030
	track_layer.draw_circle(start, radius, Color("#80d5a5"), true, -1.0, true)
	for y in 2:
		for x in 2:
			var cell := Vector2(x - 1, y - 1) * radius
			var color := Color("#eff5ff") if (x + y) % 2 == 0 else Color("#18293c")
			track_layer.draw_rect(Rect2(finish + cell, Vector2.ONE * radius), color)


func redraw_racers(delta: float) -> void:
	refresh_wait -= delta
	if refresh_wait <= 0.0:
		refresh_wait = REFRESH_SECONDS
		markers.queue_redraw()


func draw_racers(player: RigidBody3D, opponents: Array[RaceOpponent], player_color: Color) -> void:
	if not is_instance_valid(player) or route.is_empty():
		return
	var radius := minf(size.x, size.y) * 0.027
	var player_radius := radius * 1.45
	var player_at := map_position(player.position.x, -player.position.z)
	var occupied := PackedVector2Array([player_at])
	for opponent in opponents:
		var progress := track_length if opponent.finish_order > 0 else -opponent.position.z
		var at := map_position(opponent.position.x, progress)
		var cluster := 0
		for point in occupied:
			if point.distance_to(at) < radius * 4.0:
				cluster += 1
		occupied.append(at)
		# Spread overlapping dots horizontally around their true position.
		if cluster > 0:
			at.x += ceilf(cluster * 0.5) * radius * 2.1 * (1.0 if cluster % 2 else -1.0)
		at.x = clampf(at.x, radius + 2.0, size.x - radius - 2.0)
		markers.draw_circle(at, radius + 1.2, Color("#101e2e"), true, -1.0, true)
		markers.draw_circle(at, radius, opponent.marker_color, true, -1.0, true)
	markers.draw_circle(player_at, player_radius + 2.0, Color("#fcf0d6"), true, -1.0, true)
	markers.draw_circle(player_at, player_radius, player_color, true, -1.0, true)
