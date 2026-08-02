extends Control
class_name TimingBar
## Draws the pin timing bar: background, sweet spot, and needle.

var zone_start: float = 0.35
var zone_end: float = 0.65
var needle_pos: float = 0.0
var zone_color: Color = Color(0.49, 0.99, 0.6, 1)


func _ready() -> void:
	custom_minimum_size = Vector2(380, 48)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_zone(start: float, end: float, color: Color) -> void:
	zone_start = clampf(start, 0.0, 1.0)
	zone_end = clampf(end, zone_start, 1.0)
	zone_color = color
	queue_redraw()


func set_needle(pos: float) -> void:
	needle_pos = clampf(pos, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 2.0 or h < 2.0:
		return

	## Track background
	draw_rect(Rect2(0, 0, w, h), Color(0.14, 0.14, 0.18, 1))
	draw_rect(Rect2(0, 0, w, h), Color(0.35, 0.35, 0.42, 1), false, 2.0)

	## Sweet spot — width is (zone_end - zone_start) of the full bar
	var zx := zone_start * w
	var zw := maxf(4.0, (zone_end - zone_start) * w)
	draw_rect(Rect2(zx, 2, zw, h - 4), zone_color)

	## Outer-edge bands (Near Fall zone — outer 10% each side)
	var edge_w := zw * 0.10
	if edge_w >= 2.0:
		draw_rect(Rect2(zx, 2, edge_w, h - 4), Color(1.0, 0.55, 0.25, 0.55))
		draw_rect(Rect2(zx + zw - edge_w, 2, edge_w, h - 4), Color(1.0, 0.55, 0.25, 0.55))

	## Needle
	var nx := needle_pos * w
	draw_rect(Rect2(nx - 3.0, 0, 6.0, h), Color(1.0, 0.95, 0.25, 1))
	draw_rect(Rect2(nx - 3.0, 0, 6.0, h), Color(0.1, 0.1, 0.1, 1), false, 1.0)
