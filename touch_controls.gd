extends Control

const UI_FONT := preload("res://art/PlaygroundSansSC.otf")
const STICK_RADIUS := 74.0
const BUTTON_RADIUS := 55.0
const INK := Color("#fff3dc")

var movement := Vector2.ZERO
var braking := false
var hop_requested := false
var touch_device := false
var playing := false
var stick_finger := -1
var brake_finger := -1


func _ready() -> void:
	touch_device = DisplayServer.is_touchscreen_available()
	if OS.has_feature("web"):
		touch_device = touch_device or JavaScriptBridge.eval("matchMedia('(any-pointer: coarse)').matches") == true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	visibility_changed.connect(queue_redraw)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not touch_device:
			touch_device = true
			queue_redraw()
		if not playing:
			return
		if event.pressed:
			var point: Vector2 = event.position
			if point.distance_to(hop_center()) <= (BUTTON_RADIUS + 12) * control_scale():
				hop_requested = true
			elif brake_finger == -1 and point.distance_to(brake_center()) <= (BUTTON_RADIUS + 12) * control_scale():
				brake_finger = event.index
				braking = true
			elif stick_finger == -1 and point.distance_to(stick_center()) <= (STICK_RADIUS + 22) * control_scale():
				stick_finger = event.index
				move_stick(point)
			else:
				return
		else:
			var was_control: bool = event.index == stick_finger or event.index == brake_finger
			if event.index == stick_finger:
				stick_finger = -1
				movement = Vector2.ZERO
			if event.index == brake_finger:
				brake_finger = -1
				braking = false
			if not was_control:
				return
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and playing and event.index == stick_finger:
		move_stick(event.position)
		queue_redraw()
		get_viewport().set_input_as_handled()


func prepare(active: bool) -> void:
	playing = active
	reset_input()
	queue_redraw()


func reset_input() -> void:
	stick_finger = -1
	brake_finger = -1
	movement = Vector2.ZERO
	braking = false
	hop_requested = false


func take_hop() -> bool:
	var pressed := hop_requested
	hop_requested = false
	return pressed


func move_stick(point: Vector2) -> void:
	var offset := (point - stick_center()) / (STICK_RADIUS * control_scale())
	movement = offset.limit_length() if offset.length() > 0.14 else Vector2.ZERO


func control_scale() -> float:
	return 1.50 if size.y > size.x else 1.0


func stick_center() -> Vector2:
	return Vector2(138 * control_scale(), size.y - 124 * control_scale())


func brake_center() -> Vector2:
	return Vector2(size.x - 250 * control_scale(), size.y - 91 * control_scale())


func hop_center() -> Vector2:
	return Vector2(size.x - 101 * control_scale(), size.y - 142 * control_scale())


func _draw() -> void:
	if not touch_device or not playing:
		return
	draw_disc(stick_center(), STICK_RADIUS, stick_finger >= 0)
	draw_circle(stick_center() + movement * 47 * control_scale(), 24 * control_scale(), Color("#f5d5ae"))
	draw_disc(brake_center(), BUTTON_RADIUS, braking)
	draw_disc(hop_center(), BUTTON_RADIUS, false)
	draw_caption(brake_center(), "刹车")
	draw_caption(hop_center(), "跳跃")


func draw_disc(center: Vector2, radius: float, pressed: bool) -> void:
	radius *= control_scale()
	var color := Color("#a7624ad9") if pressed else Color("#172733c9")
	draw_circle(center, radius, color, true, -1, true)
	draw_arc(center, radius, 0, TAU, 48, Color("#eecdbdb0"), 2.0, true)


func draw_caption(center: Vector2, caption: String) -> void:
	var font := UI_FONT
	var font_size := roundi(24 * control_scale())
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, center + Vector2(-width / 2, 7), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK)
