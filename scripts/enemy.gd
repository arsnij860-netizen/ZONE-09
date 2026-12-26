extends CharacterBody3D

var health := 100
var speed := 2.2
var attack_timer := 0.0
var player: Node3D

func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	mesh.mesh = capsule
	mesh.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.34,0.20,0.16)
	mesh.material_override = mat
	add_child(mesh)
	player = get_tree().get_first_node_in_group("player")
	if player == null:
		player = get_parent().get_node_or_null("Player")

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		player = get_parent().get_node_or_null("Player")
		return
	var diff: Vector3 = player.global_position - global_position
	diff.y = 0
	if diff.length() < 28:
		velocity.x = diff.normalized().x * speed
		velocity.z = diff.normalized().z * speed
		look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z))
	else:
		velocity.x = move_toward(velocity.x,0,delta*3)
		velocity.z = move_toward(velocity.z,0,delta*3)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	move_and_slide()

func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		queue_free()
