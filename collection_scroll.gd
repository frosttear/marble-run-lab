extends ScrollContainer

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
		elif not event.pressed and event.index == finger:
			finger = -1
	elif event is InputEventScreenDrag and event.index == finger:
		var scrollbar := get_v_scroll_bar()
		var limit := maxf(0.0, scrollbar.max_value - scrollbar.page)
		touch_scroll = clampf(touch_scroll - event.relative.y, 0.0, limit)
		scroll_vertical = roundi(touch_scroll)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.device == InputEvent.DEVICE_ID_EMULATION and finger != -1:
		# The touch drag already moved the list. Desktop wheels use native scrolling.
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		finger = -1
