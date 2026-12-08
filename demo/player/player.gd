class_name DemoPlayer
extends CharacterBody3D

signal fired
signal hit_confirmed

@export var walk_speed := 6.0
@export var sprint_speed := 9.5
@export var acceleration := 45.0
@export var air_acceleration := 12.0
@export var jump_velocity := 5.4
@export var mouse_sensitivity := 0.0025
@export var fire_interval := 0.12
@export var impact_impulse := 24.0
@export var recoil_pitch := 0.012

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var gun: Node3D = $Head/Camera3D/Gun
@onready var muzzle_light: OmniLight3D = $Head/Camera3D/Gun/MuzzleLight
@onready var muzzle_flash: MeshInstance3D = $Head/Camera3D/Gun/MuzzleFlash

var _gravity := 9.8
var _pitch := 0.0
var _fire_cooldown := 0.0
var _gun_base_position := Vector3.ZERO
var _bob_time := 0.0
var _head_base_y := 0.0
var _tracer_material: StandardMaterial3D
var _spark_mesh: Mesh


func _ready() -> void:
	add_to_group("player")
	DemoInput.ensure_actions()
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	_gun_base_position = gun.position
	_head_base_y = head.position.y
	_build_effects()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_effects() -> void:
	_tracer_material = StandardMaterial3D.new()
	_tracer_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_material.albedo_color = Color(1.0, 0.62, 0.18, 1.0)
	_tracer_material.emission_enabled = true
	_tracer_material.emission = Color(1.0, 0.4, 0.06, 1.0)
	_tracer_material.emission_energy_multiplier = 6.0
	_tracer_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var spark_material := StandardMaterial3D.new()
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.albedo_color = Color(1.0, 0.55, 0.12, 1.0)
	spark_material.emission_enabled = true
	spark_material.emission = Color(1.0, 0.35, 0.05, 1.0)
	spark_material.emission_energy_multiplier = 5.0
	spark_material.vertex_color_use_as_albedo = true
	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3.ONE * 0.055
	spark_mesh.material = spark_material
	_spark_mesh = spark_mesh


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-88.0), deg_to_rad(88.0))
		head.rotation.x = _pitch
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
	if not is_on_floor():
		velocity.y -= _gravity * delta

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var target_speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var accel := acceleration if is_on_floor() else air_acceleration
	if direction != Vector3.ZERO:
		velocity.x = move_toward(velocity.x, direction.x * target_speed, accel * delta)
		velocity.z = move_toward(velocity.z, direction.z * target_speed, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, accel * delta)
		velocity.z = move_toward(velocity.z, 0.0, accel * delta)

	if is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	move_and_slide()
	_update_head_bob(delta)
	_update_gun(delta)

	if Input.is_action_pressed("fire") and _fire_cooldown <= 0.0:
		_fire()
		_fire_cooldown = fire_interval


func _update_head_bob(delta: float) -> void:
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horizontal_speed > 0.5:
		_bob_time += delta * (10.0 + horizontal_speed * 0.35)
		head.position.y = _head_base_y + sin(_bob_time) * 0.018
	else:
		head.position.y = move_toward(head.position.y, _head_base_y, delta * 0.12)
		_bob_time = 0.0


func _update_gun(delta: float) -> void:
	gun.position = gun.position.lerp(_gun_base_position, clampf(delta * 14.0, 0.0, 1.0))


func _fire() -> void:
	var origin := camera.global_position
	var direction := -camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 120.0, 0xFFFFFFFF, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var end_point := origin + direction * 120.0
	var did_hit := false

	if not hit.is_empty():
		var hit_position: Vector3 = hit.position
		end_point = hit_position
		did_hit = true
		var collider = hit.collider
		if collider is RigidBody3D:
			collider.apply_impulse(direction * impact_impulse, hit_position - collider.global_position)
		var normal: Vector3 = hit.get("normal", Vector3.UP)
		_spawn_impact_sparks(hit_position, normal)

	_spawn_tracer(muzzle_light.global_position, end_point)
	_apply_recoil()
	fired.emit()
	if did_hit:
		hit_confirmed.emit()


func _apply_recoil() -> void:
	_pitch = clampf(_pitch + recoil_pitch, deg_to_rad(-88.0), deg_to_rad(88.0))
	head.rotation.x = _pitch
	gun.position = _gun_base_position + Vector3(0.0, 0.015, 0.16)
	muzzle_light.light_energy = 5.0
	muzzle_flash.visible = true
	muzzle_flash.scale = Vector3.ONE * randf_range(0.8, 1.2)
	get_tree().create_timer(0.045).timeout.connect(func() -> void:
		if is_instance_valid(muzzle_light):
			muzzle_light.light_energy = 0.0
		if is_instance_valid(muzzle_flash):
			muzzle_flash.visible = false
	)


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var distance := from.distance_to(to)
	if distance < 0.1:
		return
	var parent := get_parent()
	if parent == null:
		return
	var tracer := MeshInstance3D.new()
	tracer.name = "Tracer"
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.03, 0.03, distance)
	mesh.material = _tracer_material
	tracer.mesh = mesh
	tracer.add_to_group("jolt_tracers")
	parent.add_child(tracer)
	tracer.global_position = (from + to) * 0.5
	var direction := (to - from).normalized()
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	tracer.look_at(to, up)
	var tween := create_tween()
	tween.tween_property(tracer, "transparency", 1.0, 0.075)
	tween.tween_callback(tracer.queue_free)


func _spawn_impact_sparks(at: Vector3, normal: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var particles := CPUParticles3D.new()
	particles.name = "ImpactSparks"
	particles.amount = 16
	particles.lifetime = 0.35
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = normal
	particles.spread = 180.0
	particles.gravity = Vector3(0, -9.8, 0)
	particles.initial_velocity_min = 2.0
	particles.initial_velocity_max = 6.0
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.4
	particles.color = Color(1.0, 0.55, 0.12)
	particles.mesh = _spark_mesh
	particles.add_to_group("jolt_impacts")
	parent.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	get_tree().create_timer(0.7).timeout.connect(func() -> void:
		if is_instance_valid(particles):
			particles.queue_free()
	)


func respawn(spawn_transform: Transform3D) -> void:
	global_transform = spawn_transform
	velocity = Vector3.ZERO
	_pitch = 0.0
	head.rotation.x = 0.0
