extends CharacterBody3D

@export var walk_speed := 6.0
@export var sprint_speed := 9.0
@export var acceleration := 18.0
@export var jump_velocity := 5.5
@export var look_sensitivity := 0.003
@export var max_stamina := 100.0
@export var stamina_drain_rate := 28.0
@export var stamina_recovery_rate := 20.0
@export var stamina_recovery_delay := 0.6

@onready var head: Node3D = $Head

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var look_touch_index := -1
var stamina := 100.0
var recovery_timer := 0.0
var is_sprinting := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	stamina = max_stamina

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_view(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			look_touch_index = event.index
		elif not event.pressed and event.index == look_touch_index:
			look_touch_index = -1
	elif event is InputEventScreenDrag and event.index == look_touch_index:
		_rotate_view(event.relative)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wants_to_sprint := Input.is_action_pressed("sprint") and input.length_squared() > 0.01 and is_on_floor()
	is_sprinting = _update_stamina(delta, wants_to_sprint)
	var direction := (global_transform.basis * Vector3(input.x, 0, input.y)).normalized()
	var target := direction * (sprint_speed if is_sprinting else walk_speed)
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	move_and_slide()

func _update_stamina(delta: float, sprint_requested: bool) -> bool:
	if sprint_requested and stamina > 0.0:
		stamina = maxf(0.0, stamina - stamina_drain_rate * delta)
		recovery_timer = stamina_recovery_delay
		return true
	if recovery_timer > 0.0:
		recovery_timer = maxf(0.0, recovery_timer - delta)
	else:
		stamina = minf(max_stamina, stamina + stamina_recovery_rate * delta)
	return false

func _rotate_view(relative: Vector2) -> void:
	rotate_y(-relative.x * look_sensitivity)
	head.rotation.x = clamp(head.rotation.x - relative.y * look_sensitivity, deg_to_rad(-80), deg_to_rad(80))
