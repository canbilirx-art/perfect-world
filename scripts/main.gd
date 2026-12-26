extends Node3D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const WORLD_SIZE := 96.0
const GRID_SIZE := 64
const SAVE_PATH := "user://savegame.json"
const AUTOSAVE_INTERVAL_SECONDS := 20.0
const OBJECTIVE_UPDATE_INTERVAL_SECONDS := 0.2
const STAMINA_UPDATE_INTERVAL_SECONDS := 0.1
const GAME_DAY_SECONDS := 480.0
const COMPASS_ARROWS := ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]

var player: CharacterBody3D
var hud: TouchControls
var hud_layer: CanvasLayer
var found_landmarks := 0
var landmarks: Array[Vector3] = []
var discovered: Array[bool] = []
var saved_position := Vector3(0, 4, 0)
var terrain_noise := FastNoiseLite.new()
var autosave_remaining := AUTOSAVE_INTERVAL_SECONDS
var objective_update_remaining := 0.0
var stamina_update_remaining := 0.0
var time_of_day := 0.28
var world_environment: WorldEnvironment
var sun: DirectionalLight3D
var sky_material: ProceduralSkyMaterial
var last_clock_minute := -1

func _ready() -> void:
	terrain_noise.seed = 713
	terrain_noise.frequency = 0.035
	terrain_noise.fractal_octaves = 3
	_build_environment()
	_build_terrain()
	_build_landmarks()
	_build_trees()
	_load_progress()
	player = PLAYER_SCENE.instantiate()
	player.position = saved_position
	add_child(player)
	_build_hud()

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	autosave_remaining -= delta
	if autosave_remaining <= 0.0:
		_save_progress()
		autosave_remaining = AUTOSAVE_INTERVAL_SECONDS
	objective_update_remaining -= delta
	if objective_update_remaining <= 0.0:
		_update_objective()
		objective_update_remaining = OBJECTIVE_UPDATE_INTERVAL_SECONDS
	stamina_update_remaining -= delta
	if stamina_update_remaining <= 0.0:
		hud.set_stamina(player.stamina, player.max_stamina)
		stamina_update_remaining = STAMINA_UPDATE_INTERVAL_SECONDS
	_update_day_night(delta)
	for i in range(landmarks.size()):
		if not discovered[i] and player.global_position.distance_to(landmarks[i]) < 5.0:
			discovered[i] = true
			found_landmarks += 1
			_save_progress()
			_show_status("Keşif noktası bulundu!")
			_update_hud()
			_update_objective()
	if player.global_position.y < -15.0:
		player.global_position = saved_position
		player.velocity = Vector3.ZERO

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if hud.is_map_visible():
				_toggle_map()
			else:
				_toggle_pause()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_M and (hud.is_map_visible() or not get_tree().paused):
			_toggle_map()
			get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_progress()

func _build_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.48, 0.78)
	sky_material.sky_horizon_color = Color(0.72, 0.83, 0.9)
	sky_material.ground_bottom_color = Color(0.16, 0.22, 0.19)
	sky_material.ground_horizon_color = Color(0.55, 0.64, 0.57)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.86)
	environment.ambient_light_energy = 0.8
	world_environment = WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

func _build_terrain() -> void:
	var half := WORLD_SIZE * 0.5
	var step := WORLD_SIZE / float(GRID_SIZE)
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var heights: Array[float] = []
	for z in range(GRID_SIZE + 1):
		for x in range(GRID_SIZE + 1):
			var px := -half + float(x) * step
			var pz := -half + float(z) * step
			var height := _height_at(px, pz)
			heights.append(height)
			vertices.append(Vector3(px, height, pz))
			var green: float = clampf(0.38 + height * 0.035 + terrain_noise.get_noise_2d(px * 2.0, pz * 2.0) * 0.06, 0.22, 0.62)
			colors.append(Color(0.20, green, 0.16, 1))
	var normals := PackedVector3Array()
	for z in range(GRID_SIZE + 1):
		for x in range(GRID_SIZE + 1):
			var left := heights[z * (GRID_SIZE + 1) + max(x - 1, 0)]
			var right := heights[z * (GRID_SIZE + 1) + min(x + 1, GRID_SIZE)]
			var up := heights[max(z - 1, 0) * (GRID_SIZE + 1) + x]
			var down := heights[min(z + 1, GRID_SIZE) * (GRID_SIZE + 1) + x]
			normals.append(Vector3(left - right, step * 2.0, up - down).normalized())
	var indices := PackedInt32Array()
	for z in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			var a := z * (GRID_SIZE + 1) + x
			var b := a + 1
			var c := a + GRID_SIZE + 1
			var d := c + 1
			indices.append(a)
			indices.append(c)
			indices.append(b)
			indices.append(b)
			indices.append(c)
			indices.append(d)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var terrain_material := StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 1.0
	terrain_mesh.surface_set_material(0, terrain_material)
	var terrain := MeshInstance3D.new()
	terrain.mesh = terrain_mesh
	add_child(terrain)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = terrain_mesh.create_trimesh_shape()
	body.add_child(collision)
	add_child(body)
	var water := MeshInstance3D.new()
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(120, 120)
	water.mesh = water_mesh
	water.position.y = -1.25
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.08, 0.42, 0.62, 0.78)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.28
	water.material_override = water_material
	add_child(water)

func _build_landmarks() -> void:
	landmarks = [
		Vector3(26, _height_at(26, 18), 18),
		Vector3(-27, _height_at(-27, 22), 22),
		Vector3(10, _height_at(10, -32), -32),
	]
	discovered = [false, false, false]
	for point in landmarks:
		var beacon := MeshInstance3D.new()
		var pillar := CylinderMesh.new()
		pillar.top_radius = 0.22
		pillar.bottom_radius = 0.5
		pillar.height = 3.0
		beacon.mesh = pillar
		beacon.position = point + Vector3.UP * 1.5
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(1.0, 0.56, 0.12)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.28, 0.04)
		material.emission_energy_multiplier = 1.4
		beacon.material_override = material
		add_child(beacon)
		var light := OmniLight3D.new()
		light.position = point + Vector3.UP * 3.2
		light.light_color = Color(1.0, 0.55, 0.2)
		light.light_energy = 1.3
		light.omni_range = 9.0
		add_child(light)

func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90421
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.31, 0.19, 0.1)
	var crown_material := StandardMaterial3D.new()
	crown_material.albedo_color = Color(0.1, 0.32, 0.14)
	for i in range(70):
		var x := rng.randf_range(-43.0, 43.0)
		var z := rng.randf_range(-43.0, 43.0)
		if Vector2(x, z).length() < 7.0:
			continue
		var y := _height_at(x, z)
		if y < -0.8:
			continue
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.18
		trunk_mesh.bottom_radius = 0.28
		trunk_mesh.height = rng.randf_range(1.5, 2.2)
		trunk.mesh = trunk_mesh
		trunk.position = Vector3(x, y + trunk_mesh.height * 0.5, z)
		trunk.material_override = trunk_material
		add_child(trunk)
		var trunk_body := StaticBody3D.new()
		trunk_body.position = trunk.position
		var trunk_collision := CollisionShape3D.new()
		var trunk_shape := CylinderShape3D.new()
		trunk_shape.radius = trunk_mesh.bottom_radius
		trunk_shape.height = trunk_mesh.height
		trunk_collision.shape = trunk_shape
		trunk_body.add_child(trunk_collision)
		add_child(trunk_body)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = rng.randf_range(0.8, 1.35)
		crown_mesh.height = crown_mesh.radius * 1.7
		crown.mesh = crown_mesh
		crown.position = Vector3(x, y + trunk_mesh.height + crown_mesh.radius * 0.45, z)
		crown.material_override = crown_material
		add_child(crown)

func _height_at(x: float, z: float) -> float:
	var half := WORLD_SIZE * 0.5
	var edge := clampf((half - maxf(absf(x), absf(z))) / 12.0, 0.0, 1.0)
	return terrain_noise.get_noise_2d(x, z) * 3.2 * edge - 0.5

func _update_day_night(delta: float) -> void:
	time_of_day = posmod(time_of_day + delta / GAME_DAY_SECONDS, 1.0)
	var solar_angle := (time_of_day - 0.25) * TAU
	sun.rotation = Vector3(solar_angle, -0.49, 0.0)
	var daylight := clampf(sin(solar_angle) * 0.65 + 0.55, 0.0, 1.0)
	sun.light_energy = lerpf(0.05, 1.15, daylight)
	sun.light_color = Color(0.62, 0.72, 1.0).lerp(Color(1.0, 0.78, 0.58), daylight)
	world_environment.environment.ambient_light_energy = lerpf(0.18, 0.82, daylight)
	sky_material.sky_top_color = Color(0.025, 0.055, 0.14).lerp(Color(0.18, 0.48, 0.78), daylight)
	sky_material.sky_horizon_color = Color(0.12, 0.16, 0.24).lerp(Color(0.72, 0.83, 0.90), daylight)
	sky_material.ground_horizon_color = Color(0.08, 0.10, 0.12).lerp(Color(0.55, 0.64, 0.57), daylight)
	var total_minutes := int(time_of_day * 24.0 * 60.0) % (24 * 60)
	if total_minutes != last_clock_minute:
		last_clock_minute = total_minutes
		if is_instance_valid(hud):
			hud.set_clock(total_minutes / 60, total_minutes % 60)

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	var controls := preload("res://scripts/touch_controls.gd").new()
	hud = controls
	hud.pause_requested.connect(_toggle_pause)
	hud.resume_requested.connect(_resume_game)
	hud.save_requested.connect(_save_from_menu)
	hud.map_requested.connect(_toggle_map)
	hud_layer.add_child(hud)
	add_child(hud_layer)
	_update_hud()
	hud.set_stamina(player.stamina, player.max_stamina)

func _update_hud() -> void:
	if is_instance_valid(hud):
		hud.set_progress(found_landmarks, landmarks.size())

func _update_objective() -> void:
	if not is_instance_valid(hud) or not is_instance_valid(player):
		return
	hud.set_map_state(player.global_position, landmarks, discovered, WORLD_SIZE)
	var nearest_index := -1
	var nearest_distance := INF
	for i in range(landmarks.size()):
		if discovered[i]:
			continue
		var distance := player.global_position.distance_to(landmarks[i])
		if distance < nearest_distance:
			nearest_index = i
			nearest_distance = distance
	if nearest_index < 0:
		hud.set_objective("Tüm keşif noktaları bulundu")
		return
	var to_target := landmarks[nearest_index] - player.global_position
	to_target.y = 0.0
	var local_direction := player.global_transform.basis.inverse() * to_target.normalized()
	var angle := atan2(local_direction.x, -local_direction.z)
	var arrow_index := posmod(roundi(angle / (PI / 4.0)), COMPASS_ARROWS.size())
	hud.set_objective("Işık %d  %s  %d m" % [nearest_index + 1, COMPASS_ARROWS[arrow_index], roundi(nearest_distance)])

func _toggle_pause() -> void:
	if get_tree().paused:
		_resume_game()
		return
	get_tree().paused = true
	hud.set_paused(true)

func _toggle_map() -> void:
	if hud.is_map_visible():
		hud.set_map_visible(false)
		get_tree().paused = false
	elif not get_tree().paused:
		hud.set_map_state(player.global_position, landmarks, discovered, WORLD_SIZE)
		hud.set_map_visible(true)
		get_tree().paused = true

func _resume_game() -> void:
	get_tree().paused = false
	hud.set_paused(false)

func _save_from_menu() -> void:
	if _save_progress():
		_show_status("Oyun kaydedildi.")

func _show_status(message: String) -> void:
	if is_instance_valid(hud):
		hud.set_status(message)

func _load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("Kayıt dosyası açılamadı: %s" % error_string(FileAccess.get_open_error()))
		return
	var save_text := file.get_as_text()
	file.close()
	var parser := JSON.new()
	var parse_result := parser.parse(save_text)
	if parse_result != OK or not parser.data is Dictionary:
		push_warning("Kayıt dosyası okunamadı: %s" % parser.get_error_message())
		return
	var data: Dictionary = parser.data
	if data.get("version", 0) != 1:
		push_warning("Kayıt dosyası sürümü desteklenmiyor.")
		return
	var saved_time: Variant = data.get("time_of_day", null)
	if _is_number(saved_time):
		var normalized_time := float(saved_time)
		if normalized_time >= 0.0 and normalized_time < 1.0:
			time_of_day = normalized_time
	var position_data: Variant = data.get("position", [])
	if position_data is Array and position_data.size() == 3:
		if _is_number(position_data[0]) and _is_number(position_data[1]) and _is_number(position_data[2]):
			var candidate := Vector3(position_data[0], position_data[1], position_data[2])
			if abs(candidate.x) <= WORLD_SIZE * 0.5 and abs(candidate.z) <= WORLD_SIZE * 0.5 and candidate.y > -5.0 and candidate.y < 100.0:
				saved_position = candidate
	var saved_discoveries: Variant = data.get("discovered", [])
	if saved_discoveries is Array:
		for i in range(min(saved_discoveries.size(), discovered.size())):
			if typeof(saved_discoveries[i]) == TYPE_BOOL:
				discovered[i] = saved_discoveries[i]
	found_landmarks = 0
	for was_discovered in discovered:
		if was_discovered:
			found_landmarks += 1

func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT

func _save_progress() -> bool:
	var position_to_save := saved_position
	if is_instance_valid(player):
		position_to_save = player.global_position
	var data := {
		"version": 1,
		"position": [position_to_save.x, position_to_save.y, position_to_save.z],
		"discovered": discovered,
		"time_of_day": time_of_day
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Oyun kaydedilemedi: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data))
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_warning("Oyun kaydedilemedi: %s" % error_string(write_error))
		return false
	saved_position = position_to_save
	return true
