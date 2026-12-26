extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
var player: CharacterBody3D
var hud_label: Label
var message_label: Label
var extracted := false
var loot_items: Array[Area3D] = []

func _ready() -> void:
	_build_world()
	_spawn_player()
	_build_hud()
	_spawn_loot()
	_spawn_enemies()

func _material(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, name := "Object") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name
	body.position = pos
	parent.add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _material(color)
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	return body

func _build_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.52, 0.50)
	env.ambient_light_energy = 0.65
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.1
	add_child(sun)
	_box(self, Vector3(0,-0.5,0), Vector3(180,1,180), Color(0.30,0.32,0.27), "Ground")
	# Central fortified checkpoint
	_box(self, Vector3(0,1,-18), Vector3(20,2,14), Color(0.38,0.39,0.34), "Fortified compound")
	_box(self, Vector3(0,3,-18), Vector3(8,2,6), Color(0.30,0.32,0.30), "Command post")
	# Destroyed factory and warehouse
	_box(self, Vector3(-32,2,-28), Vector3(24,4,18), Color(0.34,0.35,0.33), "Factory")
	_box(self, Vector3(30,2,-30), Vector3(22,4,18), Color(0.40,0.38,0.32), "Warehouse")
	# Watchtower
	_box(self, Vector3(-15,3,14), Vector3(2,6,2), Color(0.26,0.29,0.25), "Tower")
	_box(self, Vector3(-15,6.2,14), Vector3(5,0.5,5), Color(0.22,0.25,0.22), "Tower platform")
	# Trenches and sandbag lines
	for i in range(7):
		_box(self, Vector3(-28 + i*8,0.45,22), Vector3(5,0.9,1.3), Color(0.48,0.43,0.32), "Sandbags")
		_box(self, Vector3(-35 + i*10,0.4,-3), Vector3(4,0.8,1.2), Color(0.48,0.43,0.32), "Sandbags")
	# Concrete barriers, wrecks, antenna
	for i in range(5):
		_box(self, Vector3(18+i*4,0.7,5), Vector3(3,1.4,1.2), Color(0.48,0.48,0.44), "Concrete barrier")
	_box(self, Vector3(18,0.8,-52), Vector3(12,1.6,4), Color(0.16,0.18,0.17), "Wrecked transport")
	_box(self, Vector3(-45,0.8,4), Vector3(8,1.6,3), Color(0.20,0.22,0.20), "Wreck")
	_box(self, Vector3(42,5,-4), Vector3(0.35,10,0.35), Color(0.25,0.27,0.26), "Radio mast")
	# Sparse forest perimeter
	for x in range(-75,76,12):
		for z in [-70,70]:
			_tree(Vector3(x,0,z))
	for z in range(-60,61,15):
		_tree(Vector3(-78,0,z))
		_tree(Vector3(78,0,z))
	# Extraction zone
	var zone := Area3D.new()
	zone.name = "ExtractionZone"
	zone.position = Vector3(58,0.15,48)
	add_child(zone)
	var ring := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 6.0
	cylinder.bottom_radius = 6.0
	cylinder.height = 0.18
	ring.mesh = cylinder
	ring.material_override = _material(Color(0.78,0.55,0.12,0.7))
	zone.add_child(ring)
	var collision := CollisionShape3D.new()
	var sphere := CylinderShape3D.new()
	sphere.radius = 6.0
	sphere.height = 3.0
	collision.shape = sphere
	zone.add_child(collision)
	zone.body_entered.connect(_on_extraction_entered)

func _tree(pos: Vector3) -> void:
	var trunk := _box(self, pos + Vector3(0,1.5,0), Vector3(0.7,3,0.7), Color(0.25,0.20,0.14), "Tree trunk")
	var crown := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 2.2
	mesh.height = 4.2
	crown.mesh = mesh
	crown.position = Vector3(0,3.8,0)
	crown.material_override = _material(Color(0.16,0.23,0.17))
	trunk.add_child(crown)

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0,0,42)
	add_child(player)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_label = Label.new()
	hud_label.position = Vector2(22,18)
	hud_label.add_theme_font_size_override("font_size",24)
	hud_label.add_theme_color_override("font_color",Color.WHITE)
	layer.add_child(hud_label)
	message_label = Label.new()
	message_label.position = Vector2(22,56)
	message_label.add_theme_font_size_override("font_size",18)
	message_label.add_theme_color_override("font_color",Color(1,0.83,0.42))
	layer.add_child(message_label)
	var fire := Button.new()
	fire.text = "ОГОНЬ"
	fire.position = Vector2(-150,-150)
	fire.size = Vector2(120,72)
	fire.anchor_left = 1
	fire.anchor_top = 1
	fire.anchor_right = 1
	fire.anchor_bottom = 1
	fire.pressed.connect(func(): player.fire_requested = true)
	layer.add_child(fire)
	var sprint := Button.new()
	sprint.text = "БЕГ"
	sprint.position = Vector2(22,-115)
	sprint.size = Vector2(105,65)
	sprint.anchor_top = 1
	sprint.anchor_bottom = 1
	sprint.pressed.connect(func(): player.move_speed = 8.0)
	sprint.button_up.connect(func(): player.move_speed = 5.2)
	layer.add_child(sprint)
	var hint := Label.new()
	hint.text = "Левый край — движение  •  Правая часть — обзор"
	hint.position = Vector2(22,-32)
	hint.anchor_top = 1
	hint.anchor_bottom = 1
	hint.add_theme_font_size_override("font_size",16)
	layer.add_child(hint)

func _spawn_loot() -> void:
	for p in [Vector3(-25,0.6,12),Vector3(24,0.6,-12),Vector3(-38,0.6,-25),Vector3(34,0.6,-35),Vector3(5,0.6,-48)]:
		var item := Area3D.new()
		item.position = p
		add_child(item)
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.8,0.8,0.8)
		mesh.mesh = box
		mesh.material_override = _material(Color(0.82,0.64,0.18))
		item.add_child(mesh)
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 1.5
		shape.shape = sphere
		item.add_child(shape)
		item.body_entered.connect(func(body): if body == player: _collect(item))
		loot_items.append(item)

func _collect(item: Area3D) -> void:
	if not is_instance_valid(item): return
	player.add_loot(250)
	item.queue_free()
	message_label.text = "Трофей найден: +250"

func _spawn_enemies() -> void:
	for p in [Vector3(-18,0,0),Vector3(28,0,-12),Vector3(-42,0,-40)]:
		var enemy := CharacterBody3D.new()
		enemy.position = p
		add_child(enemy)
		enemy.set_script(load("res://scripts/enemy.gd"))

func _on_extraction_entered(body: Node3D) -> void:
	if body == player and not extracted:
		extracted = true
		message_label.text = "ЭВАКУАЦИЯ УСПЕШНА! Трофеи: " + str(player.loot_value)

func _process(_delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(hud_label):
		hud_label.text = "ZONE-09  |  HP 100  |  ТРОФЕИ " + str(player.loot_value)
