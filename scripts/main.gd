extends Node3D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const WORLD_SIZE := 96.0
const GRID_SIZE := 64

var player: CharacterBody3D
var hud: CanvasLayer
var found_landmarks := 0
var landmarks: Array[Vector3] = []
var discovered: Array[bool] = []
var terrain_noise := FastNoiseLite.new()

func _ready() -> void:
	terrain_noise.seed = 713
	terrain_noise.frequency = 0.035
	terrain_noise.fractal_octaves = 3
	_build_environment()
	_build_terrain()
	_build_landmarks()
	_build_trees()
	player = PLAYER_SCENE.instantiate()
	player.position = Vector3(0, 3, 0)
	add_child(player)
	_build_hud()

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	for i in range(landmarks.size()):
		if not discovered[i] and player.global_position.distance_to(landmarks[i]) < 5.0:
			discovered[i] = true
			found_landmarks += 1
			_update_hud()
	if player.global_position.y < -15.0:
		player.global_position = Vector3(0, 4, 0)
		player.velocity = Vector3.ZERO

func _build_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.48, 0.78)
	sky_material.sky_horizon_color = Color(0.72, 0.83, 0.9)
	sky_material.ground_bottom_color = Color(0.16, 0.22, 0.19)
	sky_material.ground_horizon_color = Color(0.55, 0.64, 0.57)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.86)
	environment.ambient_light_energy = 0.8
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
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
			var green: float = clamp(0.38 + height * 0.035 + terrain_noise.get_noise_2d(px * 2.0, pz * 2.0) * 0.06, 0.22, 0.62)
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
	var edge: float = clamp((half - max(abs(x), abs(z))) / 12.0, 0.0, 1.0)
	return terrain_noise.get_noise_2d(x, z) * 3.2 * edge - 0.5

func _build_hud() -> void:
	hud = CanvasLayer.new()
	var controls := preload("res://scripts/touch_controls.gd").new()
	hud.add_child(controls)
	add_child(hud)
	_update_hud()

func _update_hud() -> void:
	if is_instance_valid(hud):
		hud.get_child(0).set_progress(found_landmarks, landmarks.size())
