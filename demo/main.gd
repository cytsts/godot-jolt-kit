class_name DemoMain
extends Node3D

const CRATE_SCENE := preload("res://demo/crate.tscn")
const JoltKitApi = preload("res://addons/jolt_kit/jolt_kit.gd")

@onready var player: DemoPlayer = $Player
@onready var hud: DemoHud = $HUD

var crates: Array[RigidBody3D] = []
var pyramid_top: RigidBody3D

var _crate_initial_transforms: Dictionary = {}
var _crate_materials: Array[StandardMaterial3D] = []
var _floor_material: StandardMaterial3D
var _wall_material: StandardMaterial3D
var _pillar_material: StandardMaterial3D
var _accent_material: StandardMaterial3D
var _grid_material: StandardMaterial3D
var _ground_physics: PhysicsMaterial
var _player_spawn := Transform3D.IDENTITY
var _capture_exposure := 1.3


func _ready() -> void:
	if not JoltKitApi.require_active():
		push_warning("A demonstração espera o Jolt Physics ativo.")
	_build_materials()
	_build_arena()
	_spawn_crates()
	_player_spawn = player.global_transform
	var capture_path := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture="):
			capture_path = argument.substr("--capture=".length())
		elif argument.begins_with("--exposure="):
			_capture_exposure = argument.substr("--exposure=".length()).to_float()
	if not capture_path.is_empty():
		_run_capture(capture_path)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_props"):
		_reset_crates()
		player.respawn(_player_spawn)


func _physics_process(_delta: float) -> void:
	if player.global_position.y < -5.0:
		player.respawn(_player_spawn)


func _build_materials() -> void:
	_floor_material = _make_material(Color(0.08, 0.11, 0.14), 0.2, 0.4)
	_wall_material = _make_material(Color(0.16, 0.21, 0.27), 0.1, 0.65)
	_pillar_material = _make_material(Color(0.12, 0.16, 0.21), 0.35, 0.45)
	_accent_material = _make_emissive(Color(1.0, 0.42, 0.08), 3.0)
	_grid_material = _make_emissive(Color(0.05, 0.55, 0.65), 1.2)
	_crate_materials = [
		_make_material(Color(0.86, 0.37, 0.12), 0.1, 0.55),
		_make_material(Color(0.06, 0.55, 0.5), 0.15, 0.45),
		_make_material(Color(0.85, 0.7, 0.18), 0.2, 0.5),
	]
	_ground_physics = PhysicsMaterial.new()
	_ground_physics.friction = 0.9
	_ground_physics.bounce = 0.0


func _build_arena() -> void:
	_static_box("Floor", Vector3(48, 0.5, 48), Vector3(0, -0.25, 0), _floor_material)

	for coordinate in range(-20, 21, 4):
		_visual_box("GridX_%d" % coordinate, Vector3(46, 0.012, 0.025), Vector3(0, 0.008, coordinate), _grid_material)
		_visual_box("GridZ_%d" % coordinate, Vector3(0.025, 0.012, 46), Vector3(coordinate, 0.008, 0), _grid_material)

	_static_box("WallNorth", Vector3(48, 4, 0.5), Vector3(0, 2, -24), _wall_material)
	_static_box("WallSouth", Vector3(48, 4, 0.5), Vector3(0, 2, 24), _wall_material)
	_static_box("WallEast", Vector3(0.5, 4, 48), Vector3(24, 2, 0), _wall_material)
	_static_box("WallWest", Vector3(0.5, 4, 48), Vector3(-24, 2, 0), _wall_material)

	_visual_box("StripNorth", Vector3(46, 0.06, 0.06), Vector3(0, 3.7, -23.7), _accent_material)
	_visual_box("StripSouth", Vector3(46, 0.06, 0.06), Vector3(0, 3.7, 23.7), _accent_material)
	_visual_box("StripEast", Vector3(0.06, 0.06, 46), Vector3(23.7, 3.7, 0), _accent_material)
	_visual_box("StripWest", Vector3(0.06, 0.06, 46), Vector3(-23.7, 3.7, 0), _accent_material)

	_static_box("Ramp", Vector3(7, 0.4, 9), Vector3(-11, 1.2, 7), _wall_material, Vector3(deg_to_rad(-16), 0, 0))
	_static_box("Platform", Vector3(8, 0.4, 7), Vector3(-11, 2.4, 0.5), _wall_material)
	_static_box("CoverA", Vector3(4, 1.2, 1), Vector3(6, 0.6, 2), _wall_material)
	_static_box("CoverB", Vector3(1, 1.2, 5), Vector3(-6, 0.6, 1), _pillar_material)

	for x in [-20.0, 20.0]:
		for z in [-20.0, 20.0]:
			_static_box("Pillar_%s_%s" % [x, z], Vector3(1.2, 4.5, 1.2), Vector3(x, 2.25, z), _pillar_material)
			_visual_box("PillarBand_%s_%s" % [x, z], Vector3(1.3, 0.08, 1.3), Vector3(x, 3.9, z), _accent_material)

	var fill := OmniLight3D.new()
	fill.name = "FillLight"
	fill.position = Vector3(0, 7, -4)
	fill.light_color = Color(0.2, 0.5, 1.0)
	fill.light_energy = 3.0
	fill.omni_range = 34.0
	fill.shadow_enabled = false
	add_child(fill)


func _spawn_crates() -> void:
	var spacing := 1.015
	for level in range(4):
		var count := 4 - level
		for ix in range(count):
			for iz in range(count):
				var x := (ix - (count - 1) * 0.5) * spacing
				var z := (iz - (count - 1) * 0.5) * spacing
				var crate := _spawn_crate(Vector3(x, 0.5 + level * 1.01, -6.0 + z), level + ix + iz)
				if level == 3:
					pyramid_top = crate

	for index in range(8):
		_spawn_crate(Vector3(8.0, 0.5 + index * 1.01, -5.0), index)

	for ix in range(3):
		for iy in range(4):
			_spawn_crate(Vector3(12.0 + ix * 1.02, 0.5 + iy * 1.01, -10.0), ix + iy)


func _spawn_crate(position: Vector3, material_index: int) -> RigidBody3D:
	var crate := CRATE_SCENE.instantiate() as RigidBody3D
	crate.name = "Crate_%03d" % crates.size()
	crate.position = position
	var mesh := crate.get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh != null:
		mesh.material_override = _crate_materials[material_index % _crate_materials.size()]
	add_child(crate)
	crate.add_to_group("jolt_crates")
	crates.append(crate)
	_crate_initial_transforms[crate] = crate.global_transform
	return crate


func _reset_crates() -> void:
	for crate in crates:
		if not is_instance_valid(crate):
			continue
		crate.global_transform = _crate_initial_transforms[crate]
		crate.linear_velocity = Vector3.ZERO
		crate.angular_velocity = Vector3.ZERO
		crate.sleeping = false


func _static_box(node_name: String, size: Vector3, position: Vector3, material: Material, rotation_value := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
	body.rotation = rotation_value
	body.physics_material_override = _ground_physics

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	mesh_instance.mesh = mesh

	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape

	body.add_child(mesh_instance)
	body.add_child(collision)
	add_child(body)
	return body


func _visual_box(node_name: String, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.position = position
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	mesh_instance.mesh = mesh
	add_child(mesh_instance)
	return mesh_instance


func _make_material(albedo: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = albedo
	material.metallic = metallic
	material.roughness = roughness
	return material


func _make_emissive(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _run_capture(path: String) -> void:
	player.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if has_node("WorldEnvironment"):
		var world_environment := $WorldEnvironment as WorldEnvironment
		if world_environment.environment != null:
			world_environment.environment.tonemap_exposure = _capture_exposure

	var capture_camera := Camera3D.new()
	capture_camera.name = "CaptureCamera"
	add_child(capture_camera)
	capture_camera.look_at_from_position(Vector3(15.5, 9.0, 16.0), Vector3(0, 2.0, -6.0), Vector3.UP)
	capture_camera.fov = 55.0
	capture_camera.current = true

	if hud.has_method("set_capture_mode"):
		hud.set_capture_mode()

	await get_tree().create_timer(1.4).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var save_path := path
	if path.begins_with("res://") or path.begins_with("user://"):
		save_path = ProjectSettings.globalize_path(path)
	var error := image.save_png(save_path)
	print("JOLT_KIT_CAPTURE path=", save_path, " error=", error)
	get_tree().quit(0 if error == OK else 1)
