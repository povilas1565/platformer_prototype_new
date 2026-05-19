class_name Player
extends CharacterBody3D

signal hp_changed(value: int)
signal died
signal hit_spawn_requested(position: Vector3)

@export var max_hp: int = 100
@export var move_speed: float = 5.5
@export var dash_speed: float = 13.0
@export var dash_time: float = 0.14
@export var attack_damage: int = 30
@export var attack_cooldown: float = 0.35

@onready var attack_area: Area3D = $AttackArea
@onready var body_mesh: MeshInstance3D = $BodyMesh

var hp: int = 100
var is_attacking: bool = false
var can_attack: bool = true
var is_dashing: bool = false
var dash_timer: float = 0.0
var facing_direction: Vector3 = Vector3.FORWARD

func _ready() -> void:
	hp = max_hp
	hp_changed.emit(hp)
	attack_area.monitoring = false
	attack_area.body_entered.connect(_on_attack_area_body_entered)

func _physics_process(delta: float) -> void:
	if hp <= 0:
		velocity = Vector3.ZERO
		return

	var input_vector: Vector3 = _get_input_vector()

	if input_vector.length() > 0.01:
		facing_direction = input_vector.normalized()
		look_at(global_position + facing_direction, Vector3.UP)

	if Input.is_action_just_pressed("dash") and not is_dashing and input_vector.length() > 0.01:
		is_dashing = true
		dash_timer = dash_time

	if is_dashing:
		dash_timer -= delta
		velocity.x = facing_direction.x * dash_speed
		velocity.z = facing_direction.z * dash_speed
		if dash_timer <= 0.0:
			is_dashing = false
	else:
		velocity.x = input_vector.x * move_speed
		velocity.z = input_vector.z * move_speed

	if Input.is_action_just_pressed("attack"):
		attack()

	move_and_slide()

func _get_input_vector() -> Vector3:
	var x: float = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var z: float = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	var raw: Vector3 = Vector3(x, 0.0, z)

	if raw.length() <= 0.01:
		return Vector3.ZERO

	return raw.normalized()

func attack() -> void:
	if not can_attack or is_attacking:
		return

	is_attacking = true
	can_attack = false
	attack_area.monitoring = true
	_flash_color(Color(0.75, 0.9, 1.0))

	await get_tree().create_timer(0.12).timeout
	attack_area.monitoring = false
	is_attacking = false

	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true

func take_damage(amount: int) -> void:
	if hp <= 0:
		return

	hp = max(hp - amount, 0)
	hp_changed.emit(hp)
	_flash_color(Color(1.0, 0.25, 0.25))

	if hp <= 0:
		died.emit()

func _on_attack_area_body_entered(body: Node3D) -> void:
	if body.is_in_group("enemy") and body.has_method("take_damage"):
		body.take_damage(attack_damage, global_position)
		hit_spawn_requested.emit(body.global_position + Vector3.UP * 0.8)

func _flash_color(color: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	body_mesh.material_override = material
	await get_tree().create_timer(0.1).timeout
	var normal: StandardMaterial3D = StandardMaterial3D.new()
	normal.albedo_color = Color(0.2, 0.55, 1, 1)
	body_mesh.material_override = normal
