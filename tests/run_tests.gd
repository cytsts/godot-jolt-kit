extends SceneTree

const JoltKitApi = preload("res://addons/jolt_kit/jolt_kit.gd")
const ProjectFileApi = preload("res://addons/jolt_kit/jolt_project_file.gd")

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	print("=== Jolt Kit — testes headless ===")

	_test_scripts_parse()
	_test_jolt_active()
	_test_project_file_editor()
	await _test_demo_scene()

	if failures.is_empty():
		print("JOLT_KIT_TEST_OK")
		quit(0)
	else:
		print("JOLT_KIT_TEST_FAILED count=", failures.size())
		quit(1)


func _test_scripts_parse() -> void:
	var script_paths: Array[String] = [
		"res://addons/jolt_kit/plugin.gd",
		"res://addons/jolt_kit/jolt_kit.gd",
		"res://addons/jolt_kit/jolt_project_file.gd",
		"res://addons/jolt_kit/ui/jolt_status_dock.gd",
		"res://demo/input_setup.gd",
		"res://demo/player/player.gd",
		"res://demo/props/projectile.gd",
		"res://demo/hud.gd",
		"res://demo/main.gd",
	]
	for path in script_paths:
		var script := load(path) as Script
		_check(script != null and script.can_instantiate(), "parse de " + path)


func _test_jolt_active() -> void:
	_check(JoltKitApi.is_supported(), "versão do Godot suporta Jolt nativo (4.4+)")
	_check(JoltKitApi.is_active(), "JoltPhysicsServer3D está carregado")
	_check(JoltKitApi.configured_engine() == "Jolt Physics", "physics/3d/physics_engine == Jolt Physics")
	_check(JoltKitApi.require_active(), "JoltKit.require_active() retorna true")
	_check(ClassDB.class_exists("JoltPhysicsServer3D"), "classe nativa JoltPhysicsServer3D existe")


func _test_project_file_editor() -> void:
	var path := ProjectSettings.globalize_path("user://jolt_kit_project_edit.godot")
	var original := "; comentário do topo\n[application]\nconfig/name=\"Teste\"\n\n[physics]\n; comentário da seção\n3d/physics_engine=\"GodotPhysics3D\"\n\n[rendering]\nrenderer/rendering_method=\"forward_plus\"\n"
	_write_text(path, original)

	var error := ProjectFileApi.set_value(path, "physics/3d/physics_engine", "Jolt Physics")
	_check(error == OK, "edita project.godot sem erro")
	var edited := _read_text(path)
	_check(edited.contains("; comentário do topo"), "preserva comentário do topo")
	_check(edited.contains("; comentário da seção"), "preserva comentário da seção")
	_check(edited.contains('3d/physics_engine="Jolt Physics"'), "troca o motor para Jolt Physics")
	_check(edited.contains("[rendering]"), "preserva seções seguintes")

	error = ProjectFileApi.set_value(path, "physics/jolt_physics_3d/simulation/velocity_steps", 12)
	edited = _read_text(path)
	_check(error == OK and edited.contains("jolt_physics_3d/simulation/velocity_steps=12"), "insere chave nova na seção existente")

	var no_section := ProjectSettings.globalize_path("user://jolt_kit_project_no_section.godot")
	_write_text(no_section, "config_version=5\n\n[application]\nconfig/name=\"Sem Física\"\n")
	error = ProjectFileApi.set_engine(no_section)
	edited = _read_text(no_section)
	_check(error == OK and edited.contains("[physics]"), "cria seção [physics] quando ausente")
	_check(edited.contains('3d/physics_engine="Jolt Physics"'), "grava o motor na seção criada")

	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(no_section)


func _test_demo_scene() -> void:
	var packed := load("res://demo/main.tscn") as PackedScene
	_check(packed != null, "carrega demo/main.tscn")
	if packed == null:
		return

	var main := packed.instantiate() as DemoMain
	_check(main != null, "instancia a cena como DemoMain")
	if main == null:
		return

	root.add_child(main)
	await process_frame
	await physics_frame
	await process_frame

	_check(main.player != null, "player existe")
	_check(main.hud != null, "HUD existe")
	_check(main.crates.size() >= 45, "pilhas criadas (%d caixas)" % main.crates.size())
	_check(PhysicsServer3D.body_get_shape_count(main.player.get_rid()) > 0, "CollisionShape3D do player chegou ao servidor físico")

	for _frame in range(180):
		await physics_frame

	_check(is_instance_valid(main.pyramid_top), "topo da pirâmide continua válido")
	if is_instance_valid(main.pyramid_top):
		_check(main.pyramid_top.global_position.y > 3.2, "pirâmide não colapsou (topo y=%.2f)" % main.pyramid_top.global_position.y)
		_check(main.pyramid_top.linear_velocity.length() < 0.6, "topo da pirâmide assentou (v=%.3f)" % main.pyramid_top.linear_velocity.length())

	var fallen := 0
	for crate in main.crates:
		if is_instance_valid(crate) and crate.global_position.y < -0.5:
			fallen += 1
	_check(fallen == 0, "nenhuma caixa atravessou o piso")

	var start_position := main.player.global_position
	Input.action_press("move_forward")
	for _frame in range(30):
		await physics_frame
	Input.action_release("move_forward")
	var walked := start_position.distance_to(main.player.global_position)
	_check(walked > 1.0, "player andou pelo input real (%.2f m)" % walked)

	var projectiles_before := get_nodes_in_group("jolt_projectiles").size()
	Input.action_press("fire")
	for _frame in range(8):
		await physics_frame
	Input.action_release("fire")
	var projectiles_after := get_nodes_in_group("jolt_projectiles").size()
	_check(projectiles_after > projectiles_before, "tiro criou projétil (%d -> %d)" % [projectiles_before, projectiles_after])

	_check(main.hud.engine_label.text.contains("Jolt"), "HUD mostra status Jolt: " + main.hud.engine_label.text)
	_check(main.hud.server_label.text.contains("JoltPhysicsServer3D"), "HUD mostra a classe do servidor Jolt")
	_check(str(ProjectSettings.get_setting("physics/3d/physics_engine")) == "Jolt Physics", "configuração do projeto permanece Jolt")

	main.queue_free()
	await process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS  ", message)
	else:
		failures.append(message)
		push_error("FAIL  " + message)


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()


func _read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text
