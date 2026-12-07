extends ScrollContainer

signal tapped(position: Vector2)

var track_taps := false
var touch_start := Vector2.ZERO
var touch_moved := false
var finger := -1
var touch_scroll := 0.0


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		finger = -1
		return
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1 and get_global_rect().has_point(event.position):
			finger = event.index
			touch_scroll = scroll_vertical
			touch_start = event.position
			touch_moved = false
		elif not event.pressed and event.index == finger:
			finger = -1
			if track_taps and not event.canceled and not touch_moved and touch_start.distance_to(event.position) < 14.0:
				tapped.emit(touch_start)
	elif event is InputEventScreenDrag and event.index == finger:
		touch_moved = touch_moved or touch_start.distance_to(event.position) >= 14.0
		get_viewport().set_input_as_handled()
		if track_taps and not touch_moved:
			return
		var scrollbar := get_v_scroll_bar()
		var limit := maxf(0.0, scrollbar.max_value - scrollbar.page)
		touch_scroll = clampf(touch_scroll - event.relative.y, 0.0, limit)
		scroll_vertical = roundi(touch_scroll)
	elif track_taps and event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		if finger != -1 or get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.device == InputEvent.DEVICE_ID_EMULATION and finger != -1:
		# The touch drag already moved the list. Desktop wheels use native scrolling.
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		finger = -1
