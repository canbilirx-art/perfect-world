extends Control
class_name TouchControls

signal pause_requested
signal resume_requested
signal save_requested
signal map_requested

var progress_label: Label
var objective_label: Label
var status_label: Label
var pause_panel: PanelContainer
var map_overlay: Control
var map_view: IslandMap
var map_button: Button
var stamina_bar: ProgressBar
var clock_label: Label
var status_timer: Timer
var button_actions: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()
	_build_controls()
	_build_pause_menu()
	status_timer = Timer.new()
	status_timer.one_shot = true
	status_timer.wait_time = 3.0
	status_timer.timeout.connect(func(): status_label.text = "")
	add_child(status_timer)
	get_viewport().size_changed.connect(_layout_controls)

func set_progress(found: int, total: int) -> void:
	if is_instance_valid(progress_label):
		if found >= total:
			progress_label.text = "ADA KEŞFEDİLDİ  %d / %d\nDilediğince keşfet." % [found, total]
		else:
			progress_label.text = "KEŞİF  %d / %d\nTuruncu ışıkları bul" % [found, total]

func set_objective(text: String) -> void:
	if is_instance_valid(objective_label):
		objective_label.text = text

func set_stamina(current: float, maximum: float) -> void:
	if is_instance_valid(stamina_bar):
		stamina_bar.max_value = maximum
		stamina_bar.value = current

func set_clock(hour: int, minute: int) -> void:
	if is_instance_valid(clock_label):
		clock_label.text = "%02d:%02d" % [hour, minute]

func set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message
		status_timer.start()

func set_paused(paused: bool) -> void:
	pause_panel.visible = paused
	map_button.disabled = paused
	if paused:
		_release_all_actions()

func is_map_visible() -> bool:
	return map_overlay.visible

func set_map_visible(visible: bool) -> void:
	map_overlay.visible = visible
	if visible:
		_release_all_actions()

func set_map_state(position: Vector3, points: Array[Vector3], found: Array[bool], world_size: float) -> void:
	map_view.set_map_state(position, points, found, world_size)

func _unhandled_input(event: InputEvent) -> void:
	if pause_panel.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		resume_requested.emit()
		get_viewport().set_input_as_handled()

func _build_hud() -> void:
	progress_label = Label.new()
	progress_label.position = Vector2(24, 20)
	progress_label.add_theme_font_size_override("font_size", 20)
	progress_label.add_theme_color_override("font_color", Color(1, 1, 1))
	progress_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	progress_label.add_theme_constant_override("shadow_offset_x", 2)
	progress_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(progress_label)
	objective_label = Label.new()
	objective_label.anchor_left = 0.5
	objective_label.anchor_right = 0.5
	objective_label.position = Vector2(-140, 24)
	objective_label.custom_minimum_size = Vector2(280, 32)
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.add_theme_font_size_override("font_size", 19)
	objective_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52))
	objective_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	objective_label.add_theme_constant_override("shadow_offset_x", 2)
	objective_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(objective_label)
	status_label = Label.new()
	status_label.position = Vector2(24, 78)
	status_label.add_theme_font_size_override("font_size", 17)
	status_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52))
	status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	status_label.add_theme_constant_override("shadow_offset_x", 2)
	status_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(status_label)
	clock_label = Label.new()
	clock_label.anchor_left = 1.0
	clock_label.anchor_right = 1.0
	clock_label.anchor_top = 1.0
	clock_label.anchor_bottom = 1.0
	clock_label.position = Vector2(-100, -116)
	clock_label.custom_minimum_size = Vector2(76, 32)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_label.add_theme_font_size_override("font_size", 18)
	clock_label.add_theme_color_override("font_color", Color(1, 1, 1))
	clock_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	clock_label.add_theme_constant_override("shadow_offset_x", 2)
	clock_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(clock_label)
	var stamina_container := HBoxContainer.new()
	stamina_container.anchor_left = 0.5
	stamina_container.anchor_right = 0.5
	stamina_container.anchor_top = 1.0
	stamina_container.anchor_bottom = 1.0
	stamina_container.position = Vector2(-170, -54)
	stamina_container.custom_minimum_size = Vector2(340, 34)
	stamina_container.size = Vector2(340, 34)
	stamina_container.add_theme_constant_override("separation", 10)
	add_child(stamina_container)
	var stamina_title := Label.new()
	stamina_title.text = "ENERJİ"
	stamina_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamina_title.add_theme_font_size_override("font_size", 15)
	stamina_title.add_theme_color_override("font_color", Color(1, 1, 1))
	stamina_container.add_child(stamina_title)
	stamina_bar = ProgressBar.new()
	stamina_bar.custom_minimum_size = Vector2(250, 22)
	stamina_bar.min_value = 0.0
	stamina_bar.max_value = 100.0
	stamina_bar.value = 100.0
	stamina_bar.show_percentage = false
	var bar_background := StyleBoxFlat.new()
	bar_background.bg_color = Color(0.04, 0.10, 0.12, 0.82)
	bar_background.corner_radius_top_left = 6
	bar_background.corner_radius_top_right = 6
	bar_background.corner_radius_bottom_left = 6
	bar_background.corner_radius_bottom_right = 6
	stamina_bar.add_theme_stylebox_override("background", bar_background)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.34, 0.82, 0.46)
	bar_fill.corner_radius_top_left = 6
	bar_fill.corner_radius_top_right = 6
	bar_fill.corner_radius_bottom_left = 6
	bar_fill.corner_radius_bottom_right = 6
	stamina_bar.add_theme_stylebox_override("fill", bar_fill)
	stamina_container.add_child(stamina_bar)

func _build_controls() -> void:
	_add_action_button("↑", "move_forward", Vector2(112, -174))
	_add_action_button("←", "move_left", Vector2(48, -110))
	_add_action_button("↓", "move_back", Vector2(112, -110))
	_add_action_button("→", "move_right", Vector2(176, -110))
	_add_action_button("Koş", "sprint", Vector2(-112, -180), true)
	_add_action_button("Zıpla", "jump", Vector2(-112, -110), true)
	_layout_controls()
	_build_map_button()

func _build_pause_menu() -> void:
	var pause_button := Button.new()
	pause_button.text = "Duraklat"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.custom_minimum_size = Vector2(112, 52)
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.anchor_top = 0.0
	pause_button.anchor_bottom = 0.0
	pause_button.position = Vector2(-136, 20)
	pause_button.pressed.connect(func(): pause_requested.emit())
	add_child(pause_button)

	pause_panel = PanelContainer.new()
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.position = Vector2(-190, -126)
	pause_panel.custom_minimum_size = Vector2(380, 252)
	pause_panel.size = Vector2(380, 252)
	pause_panel.visible = false
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.12, 0.16, 0.96)
	panel_style.corner_radius_top_left = 14
	panel_style.corner_radius_top_right = 14
	panel_style.corner_radius_bottom_left = 14
	panel_style.corner_radius_bottom_right = 14
	pause_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(pause_panel)

	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 14)
	pause_panel.add_child(menu)
	var title := Label.new()
	title.text = "Oyun duraklatıldı"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	menu.add_child(title)
	var resume_button := Button.new()
	resume_button.text = "Devam et"
	resume_button.custom_minimum_size.y = 48
	resume_button.pressed.connect(func(): resume_requested.emit())
	menu.add_child(resume_button)
	var save_button := Button.new()
	save_button.text = "Şimdi kaydet"
	save_button.custom_minimum_size.y = 48
	save_button.pressed.connect(func(): save_requested.emit())
	menu.add_child(save_button)

func _build_map_button() -> void:
	map_button = Button.new()
	map_button.text = "Harita"
	map_button.focus_mode = Control.FOCUS_NONE
	map_button.custom_minimum_size = Vector2(112, 52)
	map_button.anchor_left = 1.0
	map_button.anchor_right = 1.0
	map_button.anchor_top = 0.0
	map_button.anchor_bottom = 0.0
	map_button.position = Vector2(-264, 20)
	map_button.pressed.connect(func(): map_requested.emit())
	add_child(map_button)

	map_overlay = Control.new()
	map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	map_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	map_overlay.visible = false
	add_child(map_overlay)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.01, 0.04, 0.08, 0.78)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	map_overlay.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-220, -270)
	panel.custom_minimum_size = Vector2(440, 540)
	panel.size = Vector2(440, 540)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.12, 0.16, 0.98)
	panel_style.corner_radius_top_left = 14
	panel_style.corner_radius_top_right = 14
	panel_style.corner_radius_bottom_left = 14
	panel_style.corner_radius_bottom_right = 14
	panel.add_theme_stylebox_override("panel", panel_style)
	map_overlay.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	panel.add_child(content)
	var heading := Label.new()
	heading.text = "Ada haritası"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	content.add_child(heading)
	map_view = preload("res://scripts/island_map.gd").new()
	map_view.custom_minimum_size = Vector2(340, 340)
	content.add_child(map_view)
	var legend := Label.new()
	legend.text = "Mavi: sen   Turuncu: keşfedilecek   Yeşil: bulundu"
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.add_theme_font_size_override("font_size", 15)
	content.add_child(legend)
	var close_button := Button.new()
	close_button.text = "Haritayı kapat"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.custom_minimum_size.y = 48
	close_button.pressed.connect(func(): map_requested.emit())
	content.add_child(close_button)

func _add_action_button(caption: String, action: String, offset: Vector2, wide := false) -> void:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(68 if not wide else 104, 60)
	button.size = button.custom_minimum_size
	button.anchor_left = 0.0 if offset.x >= 0 else 1.0
	button.anchor_right = button.anchor_left
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.position = offset
	button.add_theme_font_size_override("font_size", 22 if not wide else 18)
	button.modulate = Color(1, 1, 1, 0.88)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	add_child(button)
	button_actions.append({"node": button, "action": action, "offset": offset})

func _layout_controls() -> void:
	for entry in button_actions:
		var button: Button = entry.node
		if button.anchor_left > 0.5:
			button.position = Vector2(-button.size.x - 26, entry.offset.y)

func _release_all_actions() -> void:
	for entry in button_actions:
		Input.action_release(entry.action)
