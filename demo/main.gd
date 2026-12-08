class_name DemoMain
extends Node3D

const CRATE_SCENE := preload("res://demo/crate.tscn")
const JoltKitApi = preload("res://addons/jolt_kit/jolt_kit.gd")

@export var drop_on_start := true
@export var initial_drop_delay := 2.0

@onready var player: DemoPlayer = $Player
@onready var hud: DemoHud = $HUD

var crates: Array[RigidBody3D] = []
var drops: Array[RigidBody3D] = []
var pyramid_top: RigidBody3D

var _crate_initial_transforms: Dictionary = {}
var _crate_materials: Array[StandardMaterial3D] = []
var _floor_material: StandardMaterial3D
var _wall_material: StandardMaterial3D
var _pillar_material: StandardMaterial3D
var _accent_material: StandardMaterial3D
var _grid_material: StandardMaterial3D
var _cardboard_material: StandardMaterial3D
var _cardboard_tape_material: StandardMaterial3D
var _wood_material: StandardMaterial3D
var _wood_dark_material: StandardMaterial3D
var _barrel_ring_material: StandardMaterial3D
var _barrel_materials: Array[StandardMaterial3D] = []
var _ball_materials: Array[StandardMaterial3D] = []
var _ground_physics: PhysicsMaterial
var _player_spawn := Transform3D.IDENTITY
var _capture_exposure := 1.3
var _drop_rng := RandomNumberGenerator.new()
var _drop_seed := 20261208
var _drop_serial := 0


func _ready() -> void:
	if not JoltKitApi.require_active():
		push_warning("A demonstração espera o Jolt Physics ativo.")
	print("JOLT_KIT_GPU=", RenderingServer.get_video_adapter_name(), " API=", RenderingServer.get_video_adapter_api_version())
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

	if drop_on_start and capture_path.is_empty():
		_start_initial_drops()
	if not capture_path.is_empty():
		_run_capture(capture_path)


func _start_initial_drops() -> void:
	var announce_delay := maxf(initial_drop_delay - 1.0, 0.05)
	get_tree().create_timer(announce_delay).timeout.connect(func() -> void:
		if is_inside_tree():
			hud.announce("OLHE PARA CIMA — OBJETOS CAINDO")
	)
	await get_tree().create_timer(initial_drop_delay).timeout
	if is_inside_tree():
		drop_wave()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_props"):
		_reset_arena()
	elif event.is_action_pressed("drop_props"):
		drop_wave()


func _physics_process(_delta: float) -> void:
	if player.global_position.y < -5.0:
		player.respawn(_player_spawn)
	for index in range(drops.size() - 1, -1, -1):
		var drop: RigidBody3D = drops[index]
		if not is_instance_valid(drop) or drop.is_queued_for_deletion():
			drops.remove_at(index)
		elif drop.global_position.y < -12.0:
			drop.queue_free()
			drops.remove_at(index)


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
	_cardboard_material = _make_material(Color(0.66, 0.47, 0.27), 0.0, 0.9)
	_cardboard_tape_material = _make_material(Color(0.86, 0.74, 0.52), 0.0, 0.7)
	_wood_material = _make_material(Color(0.38, 0.22, 0.09), 0.0, 0.8)
	_wood_dark_material = _make_material(Color(0.18, 0.09, 0.035), 0.0, 0.9)
	_barrel_ring_material = _make_material(Color(0.06, 0.06, 0.07), 0.8, 0.3)
	_barrel_materials = [
		_make_material(Color(0.1, 0.34, 0.58), 0.55, 0.35),
		_make_material(Color(0.6, 0.12, 0.09), 0.5, 0.4),
		_make_material(Color(0.14, 0.42, 0.22), 0.45, 0.45),
	]
	_ball_materials = [
		_make_ball_material(Color(1.0, 0.45, 0.08)),
		_make_ball_material(Color(0.05, 0.8, 0.75)),
		_make_ball_material(Color(0.9, 0.15, 0.65)),
		_make_ball_material(Color(0.55, 0.9, 0.15)),
		_make_ball_material(Color(1.0, 0.85, 0.12)),
		_make_ball_material(Color(0.9, 0.2, 0.15)),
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


func drop_wave() -> void:
	_drop_seed += 1
	_drop_rng.seed = _drop_seed

	for _index in range(8):
		var size := Vector3(
			_drop_rng.randf_range(0.6, 1.05),
			_drop_rng.randf_range(0.5, 0.95),
			_drop_rng.randf_range(0.6, 1.05)
		)
		var position := Vector3(
			_drop_rng.randf_range(-7.0, 7.0),
			_drop_rng.randf_range(10.0, 18.0),
			_drop_rng.randf_range(-13.0, 2.0)
		)
		_spawn_box_drop(size, position, 0.45 + size.x * size.y * size.z * 0.6, _cardboard_material, 0.05, "cardboard")

	for _index in range(6):
		var size := Vector3(
			_drop_rng.randf_range(0.8, 1.25),
			_drop_rng.randf_range(0.7, 1.1),
			_drop_rng.randf_range(0.8, 1.25)
		)
		var position := Vector3(
			_drop_rng.randf_range(-9.0, 9.0),
			_drop_rng.randf_range(11.0, 19.0),
			_drop_rng.randf_range(-14.0, 0.0)
		)
		_spawn_box_drop(size, position, 2.0 + size.x * size.y * size.z * 2.0, _wood_material, 0.02, "wood")

	for index in range(4):
		var position := Vector3(
			_drop_rng.randf_range(-10.0, 10.0),
			_drop_rng.randf_range(10.0, 16.0),
			_drop_rng.randf_range(-12.0, -2.0)
		)
		_spawn_barrel(position, _barrel_materials[index % _barrel_materials.size()])

	for index in range(12):
		var radius := _drop_rng.randf_range(0.18, 0.45)
		var position := Vector3(
			_drop_rng.randf_range(-8.0, 8.0),
			_drop_rng.randf_range(8.0, 20.0),
			_drop_rng.randf_range(-14.0, 2.0)
		)
		_spawn_ball(radius, position, _ball_materials[index % _ball_materials.size()])


func _spawn_box_drop(size: Vector3, position: Vector3, mass: float, material: StandardMaterial3D, bounce: float, kind: String) -> void:
	var body := RigidBody3D.new()
	body.name = "DropBox_%03d" % _drop_serial
	_drop_serial += 1
	body.position = position
	body.mass = mass
	body.collision_layer = 1
	body.collision_mask = 1
	body.rotation = Vector3(_drop_rng.randf_range(-0.25, 0.25), _drop_rng.randf_range(0, TAU), _drop_rng.randf_range(-0.25, 0.25))

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	mesh_instance.mesh = mesh
	body.add_child(mesh_instance)

	if kind == "cardboard":
		var tape := MeshInstance3D.new()
		var tape_mesh := BoxMesh.new()
		tape_mesh.size = Vector3(size.x * 0.16, 0.018, size.z * 1.015)
		tape_mesh.material = _cardboard_tape_material
		tape.mesh = tape_mesh
		tape.position = Vector3(0, size.y * 0.5 + 0.01, 0)
		body.add_child(tape)
	else:
		for face_z in [-1.0, 1.0]:
			for side in [-1.0, 1.0]:
				var slat := MeshInstance3D.new()
				var slat_mesh := BoxMesh.new()
				slat_mesh.size = Vector3(0.05, size.y * 1.01, 0.05)
				slat_mesh.material = _wood_dark_material
				slat.mesh = slat_mesh
				slat.position = Vector3(side * (size.x * 0.5 - 0.03), 0, face_z * (size.z * 0.5 + 0.005))
				body.add_child(slat)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

	var physics := PhysicsMaterial.new()
	physics.friction = 0.8 if kind == "cardboard" else 0.85
	physics.bounce = bounce
	body.physics_material_override = physics
	_finish_drop(body, kind)


func _spawn_barrel(position: Vector3, material: StandardMaterial3D) -> void:
	var body := RigidBody3D.new()
	body.name = "Barrel_%03d" % _drop_serial
	_drop_serial += 1
	body.position = position
	body.mass = 5.0
	body.collision_layer = 1
	body.collision_mask = 1
	body.rotation = Vector3(_drop_rng.randf_range(-0.3, 0.3), _drop_rng.randf_range(0, TAU), _drop_rng.randf_range(-0.3, 0.3))

	var body_mesh_instance := MeshInstance3D.new()
	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = 0.42
	body_mesh.bottom_radius = 0.42
	body_mesh.height = 1.1
	body_mesh.radial_segments = 20
	body_mesh.material = material
	body_mesh_instance.mesh = body_mesh
	body.add_child(body_mesh_instance)

	for ring_y in [-0.34, 0.34]:
		var ring_instance := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.425
		ring_mesh.outer_radius = 0.47
		ring_mesh.rings = 16
		ring_mesh.ring_segments = 8
		ring_mesh.material = _barrel_ring_material
		ring_instance.mesh = ring_mesh
		ring_instance.position = Vector3(0, ring_y, 0)
		body.add_child(ring_instance)

	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.42
	shape.height = 1.1
	collision.shape = shape
	body.add_child(collision)

	var physics := PhysicsMaterial.new()
	physics.friction = 0.6
	physics.bounce = 0.12
	body.physics_material_override = physics
	_finish_drop(body, "barrel")


func _spawn_ball(radius: float, position: Vector3, material: StandardMaterial3D) -> void:
	var body := RigidBody3D.new()
	body.name = "Ball_%03d" % _drop_serial
	_drop_serial += 1
	body.position = position
	body.mass = maxf(0.35, radius * 2.2)
	body.collision_layer = 1
	body.collision_mask = 1

	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	mesh.material = material
	mesh_instance.mesh = mesh
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius
	collision.shape = shape
	body.add_child(collision)

	var physics := PhysicsMaterial.new()
	physics.friction = 0.35
	physics.bounce = 0.78
	body.physics_material_override = physics
	_finish_drop(body, "ball")


func _finish_drop(body: RigidBody3D, kind: String) -> void:
	add_child(body)
	body.add_to_group("jolt_drops")
	body.add_to_group("jolt_drops_" + kind)
	drops.append(body)
	if drops.size() > 120:
		var oldest: RigidBody3D = drops.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()


func _clear_drops() -> void:
	for drop in drops:
		if is_instance_valid(drop):
			drop.queue_free()
	drops.clear()


func _reset_arena() -> void:
	_clear_drops()
	_reset_crates()
	player.respawn(_player_spawn)
	drop_wave()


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


func _make_ball_material(color: Color) -> StandardMaterial3D:
	var material := _make_material(color, 0.05, 0.35)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.6
	return material


func _run_capture(path: String) -> void:
	player.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if drops.is_empty():
		drop_wave()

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
	print("JOLT_KIT_CAPTURE path=", save_path, " error=", error, " gpu=", RenderingServer.get_video_adapter_name())
	get_tree().quit(0 if error == OK else 1)
