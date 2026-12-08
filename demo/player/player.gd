class_name DemoPlayer
extends CharacterBody3D

signal fired

const PROJECTILE_SCENE := preload("res://demo/props/projectile.tscn")

@export var walk_speed := 6.0
@export var sprint_speed := 9.5
@export var acceleration := 45.0
@export var air_acceleration := 12.0
@export var jump_velocity := 5.4
@export var mouse_sensitivity := 0.0025
@export var fire_interval := 0.16
@export var projectile_speed := 34.0
@export var max_shots := 32

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var gun: Node3D = $Head/Camera3D/Gun
@onready var muzzle_light: OmniLight3D = $Head/Camera3D/Gun/MuzzleLight

var _gravity := 9.8
var _pitch := 0.0
var _fire_cooldown := 0.0
var _shots: Array[Node3D] = []
var _gun_base_position := Vector3.ZERO
var _bob_time := 0.0
var _head_base_y := 0.0


func _ready() -> void:
	add_to_group("player")
	DemoInput.ensure_actions()
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	_gun_base_position = gun.position
	_head_base_y = head.position.y
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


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

	var spawn_position := origin + direction * 0.75
	if not hit.is_empty():
		var hit_position: Vector3 = hit.position
		spawn_position = origin + direction * minf(0.75, origin.distance_to(hit_position))
		var collider = hit.collider
		if collider is RigidBody3D:
			collider.apply_impulse(direction * 3.0, hit_position - collider.global_position)

	var projectile := PROJECTILE_SCENE.instantiate() as RigidBody3D
	get_parent().add_child(projectile)
	projectile.global_position = spawn_position
	projectile.linear_velocity = direction * projectile_speed

	_shots.append(projectile)
	for index in range(_shots.size() - 1, -1, -1):
		if not is_instance_valid(_shots[index]) or _shots[index].is_queued_for_deletion():
			_shots.remove_at(index)
	while _shots.size() > max_shots:
		var oldest: Node3D = _shots.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()

	gun.position = _gun_base_position + Vector3(0.0, 0.015, 0.12)
	muzzle_light.light_energy = 4.0
	get_tree().create_timer(0.05).timeout.connect(func() -> void:
		if is_instance_valid(muzzle_light):
			muzzle_light.light_energy = 0.0
	)
	fired.emit()


func respawn(spawn_transform: Transform3D) -> void:
	global_transform = spawn_transform
	velocity = Vector3.ZERO
	_pitch = 0.0
	head.rotation.x = 0.0
