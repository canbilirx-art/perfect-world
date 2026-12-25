extends Control
class_name IslandMap

var world_size := 96.0
var player_position := Vector3.ZERO
var landmarks: Array[Vector3] = []
var discovered: Array[bool] = []

func set_map_state(position: Vector3, points: Array[Vector3], found: Array[bool], size: float) -> void:
	player_position = position
	landmarks = points
	discovered = found
	world_size = size
	queue_redraw()

func _draw() -> void:
	var map_size := minf(size.x - 24.0, size.y - 70.0)
	if map_size <= 0.0:
		return
	var map_rect := Rect2(Vector2((size.x - map_size) * 0.5, 12.0), Vector2.ONE * map_size)
	draw_rect(map_rect, Color(0.06, 0.28, 0.42))
	var island := PackedVector2Array([
		map_rect.position + Vector2(map_size * 0.10, map_size * 0.05),
		map_rect.position + Vector2(map_size * 0.88, map_size * 0.04),
		map_rect.position + Vector2(map_size * 0.96, map_size * 0.18),
		map_rect.position + Vector2(map_size * 0.93, map_size * 0.80),
		map_rect.position + Vector2(map_size * 0.82, map_size * 0.94),
		map_rect.position + Vector2(map_size * 0.18, map_size * 0.92),
		map_rect.position + Vector2(map_size * 0.06, map_size * 0.76),
		map_rect.position + Vector2(map_size * 0.04, map_size * 0.20)
	])
	draw_colored_polygon(island, Color(0.27, 0.48, 0.25))
	draw_polyline(island + PackedVector2Array([island[0]]), Color(0.72, 0.69, 0.45), 3.0, true)
	for i in range(landmarks.size()):
		var marker := _map_point(landmarks[i], map_rect)
		var color := Color(0.44, 0.82, 0.50) if i < discovered.size() and discovered[i] else Color(1.0, 0.58, 0.18)
		draw_circle(marker, 8.0, Color(0.04, 0.10, 0.11, 0.9))
		draw_circle(marker, 5.0, color)
		draw_string(ThemeDB.fallback_font, marker + Vector2(8, 4), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	var player_marker := _map_point(player_position, map_rect)
	draw_circle(player_marker, 9.0, Color(0.05, 0.10, 0.12))
	draw_circle(player_marker, 6.0, Color(0.35, 0.83, 1.0))
	draw_arc(player_marker, 11.0, 0.0, TAU, 24, Color.WHITE, 2.0, true)

func _map_point(point: Vector3, map_rect: Rect2) -> Vector2:
	var half_world := world_size * 0.5
	var normalized_x := clampf((point.x + half_world) / world_size, 0.0, 1.0)
	var normalized_z := clampf((point.z + half_world) / world_size, 0.0, 1.0)
	return map_rect.position + Vector2(normalized_x, normalized_z) * map_rect.size
