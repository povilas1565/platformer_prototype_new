extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/Player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/Enemy.tscn")
const HIT_EFFECT_SCENE: PackedScene = preload("res://scenes/HitEffect.tscn")

var player: Player
var enemies_alive: int = 0
var killed_enemies: int = 0

var hp_label: Label
var kills_label: Label
var info_label: Label
var game_over_label: Label

func _ready() -> void:
	_setup_world()
	_spawn_player()
	_spawn_enemies()
	_setup_ui()

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()

func _setup_world() -> void:
	var environment: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.1, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.7)
	env.ambient_light_energy = 0.9
	environment.environment = env
	add_child(environment)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_energy = 1.8
	add_child(sun)

	_create_floor(Vector3(0, -0.05, 0), Vector3(24, 0.1, 16), Color(0.18, 0.2, 0.25))
	_create_floor(Vector3(-7, 0.08, -4), Vector3(4, 0.2, 2), Color(0.22, 0.25, 0.33))
	_create_floor(Vector3(6, 0.08, 4), Vector3(5, 0.2, 2), Color(0.22, 0.25, 0.33))
	_create_obstacle(Vector3(-2, 0.5, 2.5), Vector3(1.2, 1.0, 1.2), Color(0.32, 0.28, 0.22))
	_create_obstacle(Vector3(3.8, 0.5, -2.5), Vector3(1.2, 1.0, 1.2), Color(0.32, 0.28, 0.22))
	_create_finish_zone(Vector3(9.5, 0.08, -5.5))

func _create_floor(pos: Vector3, size: Vector3, color: Color) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	add_child(body)

	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material
	body.add_child(mesh_instance)

func _create_obstacle(pos: Vector3, size: Vector3, color: Color) -> void:
	_create_floor(pos, size, color)

func _create_finish_zone(pos: Vector3) -> void:
	var area: Area3D = Area3D.new()
	area.name = "FinishZone"
	area.position = pos
	add_child(area)

	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(2.2, 0.3, 2.2)
	collision.shape = shape
	area.add_child(collision)

	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(2.2, 0.12, 2.2)
	mesh_instance.mesh = mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.1, 0.8, 0.35, 0.75)
	mesh_instance.material_override = material
	area.add_child(mesh_instance)

	area.body_entered.connect(_on_finish_body_entered)

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(-9, 0.8, 5)
	add_child(player)
	player.hp_changed.connect(_on_player_hp_changed)
	player.died.connect(_on_player_died)
	player.hit_spawn_requested.connect(_spawn_hit_effect)

func _spawn_enemies() -> void:
	var positions: Array[Vector3] = [
		Vector3(-2, 0.8, -3),
		Vector3(3, 0.8, 3),
		Vector3(7.5, 0.8, -3.5)
	]

	for index: int in range(positions.size()):
		var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
		enemy.position = positions[index]
		enemy.patrol_origin = positions[index]
		enemy.patrol_distance = 2.5 + float(index)
		enemy.player = player
		add_child(enemy)
		enemy.died.connect(_on_enemy_died)
		enemy.hit_spawn_requested.connect(_spawn_hit_effect)
		enemies_alive += 1

func _setup_ui() -> void:
	var ui: CanvasLayer = CanvasLayer.new()
	add_child(ui)

	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(root)

	hp_label = Label.new()
	hp_label.position = Vector2(20, 16)
	hp_label.text = "HP: 100"
	root.add_child(hp_label)

	kills_label = Label.new()
	kills_label.position = Vector2(20, 42)
	kills_label.text = "Kills: 0 / 3"
	root.add_child(kills_label)

	info_label = Label.new()
	info_label.position = Vector2(20, 68)
	info_label.text = "WASD move | J attack | K dash | R restart"
	root.add_child(info_label)

	game_over_label = Label.new()
	game_over_label.visible = false
	game_over_label.position = Vector2(430, 310)
	game_over_label.text = "GAME OVER\\nPress R to restart"
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(game_over_label)

func _on_player_hp_changed(value: int) -> void:
	hp_label.text = "HP: %d" % value

func _on_player_died() -> void:
	game_over_label.visible = true
	await get_tree().create_timer(1.2).timeout
	get_tree().reload_current_scene()

func _on_enemy_died(_enemy: Enemy) -> void:
	enemies_alive -= 1
	killed_enemies += 1
	kills_label.text = "Kills: %d / 3" % killed_enemies

func _on_finish_body_entered(body: Node3D) -> void:
	if body == player:
		info_label.text = "Finish reached! Press R to replay."

func _spawn_hit_effect(pos: Vector3) -> void:
	var effect: HitEffect = HIT_EFFECT_SCENE.instantiate() as HitEffect
	effect.position = pos
	add_child(effect)
	effect.play()
