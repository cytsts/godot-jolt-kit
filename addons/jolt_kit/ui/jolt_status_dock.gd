@tool
extends VBoxContainer

signal activation_requested
signal preset_applied

const JoltKitApi = preload("res://addons/jolt_kit/jolt_kit.gd")
const ProjectFileApi = preload("res://addons/jolt_kit/jolt_project_file.gd")

const STABLE_PRESET := {
	"physics/3d/physics_engine": "Jolt Physics",
	"physics/common/physics_ticks_per_second": 60,
	"physics/jolt_physics_3d/simulation/velocity_steps": 12,
	"physics/jolt_physics_3d/simulation/position_steps": 4,
	"physics/jolt_physics_3d/simulation/use_enhanced_internal_edge_removal": true,
	"physics/jolt_physics_3d/simulation/allow_sleep": true,
}

var engine_label: Label
var config_label: Label
var server_label: Label
var version_label: Label
var activate_button: Button
var preset_button: Button
var _built := false


func _ready() -> void:
	refresh()


func refresh() -> void:
	if not _built:
		_build()

	var supported := JoltKitApi.is_supported()
	var active := JoltKitApi.is_active()
	var configured := JoltKitApi.configured_engine()
	engine_label.text = JoltKitApi.engine_status()
	engine_label.add_theme_color_override(
		"font_color",
		Color(0.45, 0.95, 0.55) if active else (Color(1.0, 0.78, 0.35) if configured == JoltKitApi.ENGINE_NAME else Color(1.0, 0.45, 0.4))
	)
	config_label.text = configured
	server_label.text = "JoltPhysicsServer3D carregado" if active else "JoltPhysicsServer3D ausente"
	version_label.text = str(Engine.get_version_info().get("string", "?"))
	activate_button.disabled = not supported or active or configured == JoltKitApi.ENGINE_NAME
	preset_button.disabled = not supported
	if not supported:
		activate_button.text = "Requer Godot 4.7+"
	elif active:
		activate_button.text = "Jolt já está ativo"
	elif configured == JoltKitApi.ENGINE_NAME:
		activate_button.text = "Jolt configurado — reinicie o editor"
	else:
		activate_button.text = "Ativar Jolt neste projeto"


func _build() -> void:
	_built = true
	add_theme_constant_override("separation", 8)

	var title := Label.new()
	title.text = "Jolt Kit"
	title.add_theme_font_size_override("font_size", 18)
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Jolt Physics nativo para Godot 4.7+"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color", Color(0.65, 0.72, 0.8))
	add_child(subtitle)

	add_child(HSeparator.new())

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 5)
	add_child(grid)

	grid.add_child(_make_label("Status"))
	engine_label = _make_label("...")
	engine_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grid.add_child(engine_label)

	grid.add_child(_make_label("Configurado"))
	config_label = _make_label("...")
	grid.add_child(config_label)

	grid.add_child(_make_label("Servidor"))
	server_label = _make_label("...")
	server_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grid.add_child(server_label)

	grid.add_child(_make_label("Godot"))
	version_label = _make_label("...")
	grid.add_child(version_label)

	add_child(HSeparator.new())

	activate_button = Button.new()
	activate_button.text = "Ativar Jolt neste projeto"
	activate_button.pressed.connect(func() -> void: activation_requested.emit())
	add_child(activate_button)

	preset_button = Button.new()
	preset_button.text = "Aplicar preset estável (pilhas)"
	preset_button.tooltip_text = "Seleciona Jolt, 60 Hz e 12/4 steps de simulação."
	preset_button.pressed.connect(_apply_preset)
	add_child(preset_button)

	var hint := Label.new()
	hint.text = "Trocar o motor ou o preset exige reiniciar o editor."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", Color(0.6, 0.66, 0.74))
	add_child(hint)


func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label


func _apply_preset() -> void:
	var path := ProjectSettings.globalize_path("res://project.godot")
	for setting in STABLE_PRESET:
		var error := ProjectFileApi.set_value(path, str(setting), STABLE_PRESET[setting])
		if error != OK:
			push_error("Jolt Kit: falha ao gravar %s (erro %s)" % [setting, error])
			return
		ProjectSettings.set_setting(str(setting), STABLE_PRESET[setting])
	refresh()
	preset_applied.emit()
