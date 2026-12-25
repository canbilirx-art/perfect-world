extends Control

var progress_label: Label
var button_actions: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_build_controls()
	get_viewport().size_changed.connect(_layout_controls)

func set_progress(found: int, total: int) -> void:
	if is_instance_valid(progress_label):
		progress_label.text = "KEŞİF  %d / %d\nTuruncu ışıkları bul" % [found, total]

func _build_hud() -> void:
	progress_label = Label.new()
	progress_label.position = Vector2(24, 20)
	progress_label.add_theme_font_size_override("font_size", 22)
	progress_label.add_theme_color_override("font_color", Color(1, 1, 1))
	progress_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	progress_label.add_theme_constant_override("shadow_offset_x", 2)
	progress_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(progress_label)

func _build_controls() -> void:
	_add_action_button("↑", "move_forward", Vector2(112, -174))
	_add_action_button("←", "move_left", Vector2(48, -110))
	_add_action_button("↓", "move_back", Vector2(112, -110))
	_add_action_button("→", "move_right", Vector2(176, -110))
	_add_action_button("Zıpla", "jump", Vector2(-112, -110), true)
	_layout_controls()

func _add_action_button(caption: String, action: String, offset: Vector2, wide := false) -> void:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(68 if not wide else 104, 60)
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
	button_actions.append({"node": button, "action": action})

func _layout_controls() -> void:
	var size := get_viewport_rect().size
	for entry in button_actions:
		var button: Button = entry.node
		var right_anchored := button.anchor_left > 0.5
		if right_anchored:
			button.position = Vector2(-button.size.x - 26, -112)
		else:
			var label := button.text
			match label:
				"↑": button.position = Vector2(112, -174)
				"←": button.position = Vector2(48, -110)
				"↓": button.position = Vector2(112, -110)
				"→": button.position = Vector2(176, -110)
