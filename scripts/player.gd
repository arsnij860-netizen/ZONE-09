extends CharacterBody3D

@export var move_speed := 5.2
@export var look_sensitivity := 0.003
var gravity := 18.0
var yaw := 0.0
var pitch := -0.18
var mobile_move := Vector2.ZERO
var fire_requested := false
var health := 100
var loot_value := 0
var camera_pivot: Node3D
var camera: Camera3D
var hud: CanvasLayer

func _ready() -> void:
	add_to_group("player")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
	var body_mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	body_mesh.mesh = capsule
	body_mesh.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.30, 0.24)
	body_mesh.material_override = mat
	add_child(body_mesh)
	camera_pivot = Node3D.new()
	camera_pivot.position.y = 1.55
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.0, 5.8)
	camera.look_at(Vector3(0, 0.8, 0))
	camera_pivot.add_child(camera)
	camera.current = true

var move_touch_id := -1

func _input(event: InputEvent) -> void:
	var screen_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < screen_size.x * 0.42 and event.position.y > screen_size.y * 0.48:
			move_touch_id = event.index
			_update_touch_move(event.position, screen_size)
		elif not event.pressed and event.index == move_touch_id:
			move_touch_id = -1
			mobile_move = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index == move_touch_id:
			_update_touch_move(event.position, screen_size)

func _update_touch_move(pos: Vector2, screen_size: Vector2) -> void:
	var center := Vector2(115, screen_size.y - 145)
	var delta := (pos - center) / 88.0
	mobile_move = Vector2(clamp(delta.x, -1.0, 1.0), clamp(delta.y, -1.0, 1.0))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * look_sensitivity
		pitch = clamp(pitch - event.relative.y * look_sensitivity, -0.75, 0.35)
	if event is InputEventScreenDrag and event.position.x > get_viewport().size.x * 0.42:
		yaw -= event.relative.x * look_sensitivity * 1.7
		pitch = clamp(pitch - event.relative.y * look_sensitivity * 1.7, -0.75, 0.35)

func _physics_process(delta: float) -> void:
	rotation.y = yaw
	camera_pivot.rotation.x = pitch
	var input_vec := mobile_move
	if input_vec.length() < 0.1:
		input_vec = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input_vec.x, 0, input_vec.y)).normalized()
	velocity.x = dir.x * move_speed
	velocity.z = dir.z * move_speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = 6.0
	move_and_slide()
	if fire_requested:
		fire_requested = false
		shoot()

func shoot() -> void:
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * 70.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_method("take_damage"):
		hit.collider.take_damage(34)

func add_loot(value: int) -> void:
	loot_value += value
