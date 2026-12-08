extends RigidBody3D

@export var lifetime := 6.0

var _age := 0.0


func _ready() -> void:
	add_to_group("jolt_projectiles")
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()


func _on_body_entered(_body: Node) -> void:
	queue_free()
