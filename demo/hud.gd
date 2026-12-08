class_name DemoHud
extends CanvasLayer

const JoltKitApi = preload("res://addons/jolt_kit/jolt_kit.gd")

var engine_label: Label
var config_label: Label
var server_label: Label
var steps_label: Label
var fps_label: Label
var gpu_label: Label
var drops_label: Label
var event_label: Label
var _announce_tween: Tween

var _root: Control
var _start_overlay: Control
var _crosshair: Control
var _capture_mode := false


func _ready() -> void:
	_build()
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_signal("fired"):
		player.fired.connect(_on_fired)
	if player != null and player.has_signal("hit_confirmed"):
		player.hit_confirmed.connect(_on_hit_confirmed)
	_update_status()


func _process(_delta: float) -> void:
	if fps_label != null:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	if drops_label != null:
		drops_label.text = "%d objetos" % get_tree().get_nodes_in_group("jolt_drops").size()
	if not _capture_mode:
		var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		_start_overlay.visible = not captured
		_crosshair.visible = captured


func set_capture_mode() -> void:
	_capture_mode = true
	_start_overlay.visible = false
	_crosshair.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_status_panel()
	_build_fps_panel()
	_build_instructions()
	_build_event_banner()
	_build_crosshair()
	_build_start_overlay()


func _build_status_panel() -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(22, 22)
	panel.custom_minimum_size = Vector2(400, 0)
	panel.add_theme_stylebox_override("panel", _panel_style())
	_root.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	panel.add_child(content)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	content.add_child(title_row)

	var accent := ColorRect.new()
	accent.color = Color(1.0, 0.42, 0.08)
	accent.custom_minimum_size = Vector2(4, 26)
	title_row.add_child(accent)

	var title := Label.new()
	title.text = "JOLT KIT"
	title.add_theme_font_size_override("font_size", 22)
	title_row.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "FPS DEMO · Godot + Jolt Physics"
	subtitle.add_theme_color_override("font_color", Color(0.62, 0.7, 0.8))
	content.add_child(subtitle)
	content.add_child(HSeparator.new())

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 5)
	content.add_child(grid)

	_add_status_row(grid, "Motor")
	engine_label = grid.get_child(grid.get_child_count() - 1)
	engine_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_add_status_row(grid, "Configurado")
	config_label = grid.get_child(grid.get_child_count() - 1)

	_add_status_row(grid, "Servidor")
	server_label = grid.get_child(grid.get_child_count() - 1)
	server_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_add_status_row(grid, "Simulação")
	steps_label = grid.get_child(grid.get_child_count() - 1)

	content.add_child(HSeparator.new())
	var hint := Label.new()
	hint.text = "Pilhas, caixas, barris e bolas rodando no servidor Jolt."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.55, 0.63, 0.72))
	content.add_child(hint)


func _build_fps_panel() -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style())
	_root.add_child(panel)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -206.0
	panel.offset_right = -22.0
	panel.offset_top = 22.0
	panel.offset_bottom = 182.0

	var content := VBoxContainer.new()
	panel.add_child(content)

	fps_label = Label.new()
	fps_label.text = "0 FPS"
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 30)
	content.add_child(fps_label)

	gpu_label = Label.new()
	var adapter := RenderingServer.get_video_adapter_name()
	if adapter.is_empty():
		adapter = "GPU indisponível"
	gpu_label.text = "%s · %s" % [adapter, RenderingServer.get_video_adapter_api_version()]
	gpu_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gpu_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gpu_label.add_theme_font_size_override("font_size", 11)
	gpu_label.add_theme_color_override("font_color", Color(0.5, 0.78, 0.85))
	content.add_child(gpu_label)

	drops_label = Label.new()
	drops_label.text = "0 objetos"
	drops_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	drops_label.add_theme_font_size_override("font_size", 12)
	drops_label.add_theme_color_override("font_color", Color(0.62, 0.7, 0.8))
	content.add_child(drops_label)

	var physics := Label.new()
	physics.text = "Jolt Physics · 60 Hz"
	physics.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	physics.add_theme_font_size_override("font_size", 12)
	physics.add_theme_color_override("font_color", Color(0.55, 0.7, 0.75))
	content.add_child(physics)


func _build_instructions() -> void:
	var wrap := CenterContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wrap)
	wrap.anchor_left = 0.0
	wrap.anchor_right = 1.0
	wrap.anchor_top = 1.0
	wrap.anchor_bottom = 1.0
	wrap.offset_left = 0.0
	wrap.offset_right = 0.0
	wrap.offset_top = -92.0
	wrap.offset_bottom = -18.0

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style())
	wrap.add_child(panel)

	var label := Label.new()
	label.text = "WASD mover · Mouse olhar · Clique atirar · Shift correr · Espaço pular · T soltar objetos · R resetar · Esc liberar mouse"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.8, 0.86, 0.92))
	panel.add_child(label)


func _build_event_banner() -> void:
	var wrap := CenterContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wrap)
	wrap.anchor_left = 0.0
	wrap.anchor_right = 1.0
	wrap.anchor_top = 0.0
	wrap.anchor_bottom = 0.0
	wrap.offset_left = 0.0
	wrap.offset_right = 0.0
	wrap.offset_top = 92.0
	wrap.offset_bottom = 150.0

	event_label = Label.new()
	event_label.visible = false
	event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	event_label.add_theme_font_size_override("font_size", 26)
	event_label.add_theme_color_override("font_color", Color(1.0, 0.58, 0.16))
	event_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	event_label.add_theme_constant_override("outline_size", 5)
	wrap.add_child(event_label)


func announce(text: String, duration := 2.6) -> void:
	if event_label == null:
		return
	if _announce_tween != null:
		_announce_tween.kill()
	event_label.text = text
	event_label.visible = true
	_announce_tween = create_tween()
	_announce_tween.tween_interval(duration)
	_announce_tween.tween_callback(func() -> void:
		if is_instance_valid(event_label):
			event_label.visible = false
	)


func _build_crosshair() -> void:
	_crosshair = Label.new()
	_crosshair.text = "+"
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crosshair.add_theme_font_size_override("font_size", 30)
	_crosshair.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	_crosshair.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_crosshair.add_theme_constant_override("outline_size", 4)
	_root.add_child(_crosshair)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -18.0
	_crosshair.offset_top = -24.0
	_crosshair.offset_right = 18.0
	_crosshair.offset_bottom = 24.0
	_crosshair.visible = false


func _build_start_overlay() -> void:
	_start_overlay = ColorRect.new()
	_start_overlay.color = Color(0.01, 0.02, 0.035, 0.55)
	_start_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_start_overlay)
	_start_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)

	var title := Label.new()
	title.text = "CLIQUE PARA JOGAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.55, 0.16))
	content.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "O mouse será capturado. Esc devolve o cursor."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.8, 0.88))
	content.add_child(subtitle)

	var controls := Label.new()
	controls.text = "WASD mover · Shift correr · Espaço pular · Clique atirar · T soltar objetos · R resetar"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_theme_font_size_override("font_size", 13)
	controls.add_theme_color_override("font_color", Color(0.58, 0.66, 0.76))
	content.add_child(controls)


func _add_status_row(grid: GridContainer, caption: String) -> void:
	var key := Label.new()
	key.text = caption
	key.add_theme_color_override("font_color", Color(0.58, 0.66, 0.76))
	grid.add_child(key)

	var value := Label.new()
	value.text = "—"
	grid.add_child(value)


func _update_status() -> void:
	if engine_label == null:
		return
	var active := JoltKitApi.is_active()
	engine_label.text = JoltKitApi.engine_status()
	engine_label.add_theme_color_override(
		"font_color",
		Color(0.42, 0.95, 0.55) if active else (Color(1.0, 0.76, 0.32) if JoltKitApi.is_configured() else Color(1.0, 0.42, 0.38))
	)
	config_label.text = JoltKitApi.configured_engine()
	server_label.text = "JoltPhysicsServer3D carregado" if active else "JoltPhysicsServer3D ausente"
	steps_label.text = "velocity %s · position %s" % [
		str(ProjectSettings.get_setting("physics/jolt_physics_3d/simulation/velocity_steps", "?")),
		str(ProjectSettings.get_setting("physics/jolt_physics_3d/simulation/position_steps", "?")),
	]


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.04, 0.06, 0.88)
	style.border_color = Color(0.1, 0.35, 0.4, 0.75)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(16)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	return style


func _on_fired() -> void:
	_crosshair.modulate = Color(1.0, 0.55, 0.15)
	var tween := create_tween()
	tween.tween_property(_crosshair, "modulate", Color.WHITE, 0.14)


func _on_hit_confirmed() -> void:
	_crosshair.modulate = Color(0.35, 1.0, 0.45)
	_crosshair.scale = Vector2(1.35, 1.35)
	var tween := create_tween()
	tween.tween_property(_crosshair, "modulate", Color.WHITE, 0.16)
	tween.parallel().tween_property(_crosshair, "scale", Vector2.ONE, 0.16)
