extends Control
class_name CareerMapBoard
## Draws route edges behind career node buttons.

var edges: Array = []
var node_centers: Dictionary = {} ## id -> Vector2 center (local)


func set_graph(p_edges: Array, centers: Dictionary) -> void:
	edges = p_edges
	node_centers = centers
	queue_redraw()


func _draw() -> void:
	for e in edges:
		var edge: Dictionary = e
		var a_id := str(edge.from)
		var b_id := str(edge.to)
		if not node_centers.has(a_id) or not node_centers.has(b_id):
			continue
		var a: Vector2 = node_centers[a_id]
		var b: Vector2 = node_centers[b_id]
		var kind := str(edge.get("kind", "main"))
		var col := Color(0.55, 0.42, 0.22, 0.85) if kind == "main" else Color(0.85, 0.35, 0.28, 0.7)
		var width := 3.0 if kind == "main" else 2.0
		if kind == "ambush":
			_draw_dashed_line(a, b, col, width)
		else:
			draw_line(a, b, col, width, true)
			## Arrow tip near destination.
			var dir := (b - a).normalized()
			var tip := b - dir * 28.0
			var left := tip + dir.rotated(2.5) * 10.0
			var right := tip + dir.rotated(-2.5) * 10.0
			draw_colored_polygon(PackedVector2Array([b - dir * 18.0, left, right]), col)


func _draw_dashed_line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var dist := from.distance_to(to)
	if dist < 1.0:
		return
	var dir := (to - from) / dist
	var step := 14.0
	var t := 0.0
	while t < dist:
		var a := from + dir * t
		var b := from + dir * mini(t + 8.0, dist)
		draw_line(a, b, color, width, true)
		t += step
