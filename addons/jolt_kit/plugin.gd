@tool
extends EditorPlugin

const JoltKitApi = preload("res://addons/jolt_kit/jolt_kit.gd")
const ProjectFileApi = preload("res://addons/jolt_kit/jolt_project_file.gd")
const StatusDock = preload("res://addons/jolt_kit/ui/jolt_status_dock.gd")

var _dock
var _restart_dialog: ConfirmationDialog


func _enter_tree() -> void:
	_dock = StatusDock.new()
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)
	_dock.activation_requested.connect(_on_activation_requested)
	_dock.preset_applied.connect(_on_preset_applied)
	_dock.refresh()

	if not JoltKitApi.is_supported():
		push_warning("Jolt Kit: o Jolt nativo exige Godot 4.4+. Use a GDExtension godot-jolt neste projeto.")
	elif not JoltKitApi.is_active() and not JoltKitApi.is_configured():
		_offer_activation()


func _exit_tree() -> void:
	if _dock != null:
		remove_control_from_docks(_dock)
		_dock.queue_free()
		_dock = null


func _offer_activation() -> void:
	if DisplayServer.get_name() == "headless":
		_activate_jolt(false)
		return

	var dialog := ConfirmationDialog.new()
	dialog.title = "Jolt Kit"
	dialog.dialog_text = "Este projeto ainda não usa o Jolt Physics. Ativar agora?\n\nO editor precisa ser reiniciado para carregar o servidor Jolt."
	dialog.ok_button_text = "Ativar Jolt"
	dialog.cancel_button_text = "Agora não"
	dialog.confirmed.connect(_activate_jolt.bind(true))
	dialog.confirmed.connect(dialog.queue_free)
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			dialog.queue_free()
	)
	_dialog_parent().add_child(dialog)
	dialog.popup_centered()


func _on_activation_requested() -> void:
	_activate_jolt(true)


func _activate_jolt(show_restart_dialog: bool) -> void:
	var error := ProjectFileApi.set_engine_in_current_project()
	if error != OK:
		push_error("Jolt Kit: não foi possível gravar project.godot (erro %s)" % error)
		return
	_dock.refresh()
	if show_restart_dialog:
		_show_restart_dialog()


func _show_restart_dialog() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _restart_dialog != null and is_instance_valid(_restart_dialog):
		_restart_dialog.popup_centered()
		return

	_restart_dialog = ConfirmationDialog.new()
	_restart_dialog.title = "Jolt ativado"
	_restart_dialog.dialog_text = "O Jolt Physics será carregado quando o editor reiniciar.\n\nReiniciar agora?"
	_restart_dialog.ok_button_text = "Reiniciar agora"
	_restart_dialog.cancel_button_text = "Depois"
	_restart_dialog.confirmed.connect(func() -> void: EditorInterface.restart_editor(true))
	_restart_dialog.visibility_changed.connect(func() -> void:
		if not _restart_dialog.visible:
			_restart_dialog.queue_free()
			_restart_dialog = null
	)
	_dialog_parent().add_child(_restart_dialog)
	_restart_dialog.popup_centered()


func _on_preset_applied() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var dialog := AcceptDialog.new()
	dialog.title = "Jolt Kit"
	dialog.dialog_text = "Preset estável aplicado.\n\nReinicie o editor para o Jolt usar os novos parâmetros de simulação."
	dialog.ok_button_text = "Entendi"
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			dialog.queue_free()
	)
	_dialog_parent().add_child(dialog)
	dialog.popup_centered()


func _dialog_parent() -> Node:
	var base := EditorInterface.get_base_control()
	if base != null:
		return base
	return get_tree().root
