class_name Enemy
extends CharacterBody3D

signal died(enemy: Enemy)
signal hit_spawn_requested(position: Vector3)

enum State {
	PATROL,
	CHASE,
	ATTACK,
	HURT,
	DEAD
}

@export var max_hp: int = 90
@export var patrol_speed: float = 2.0
@export var chase_speed: float = 3.6
@export var patrol_distance: float = 3.0
@export var attack_range: float = 1.35
@export var attack_damage: int = 12
@export var attack_cooldown: float = 0.8

@onready var body_mesh: MeshInstance3D = $BodyMesh
@onready var attack_area: Area3D = $AttackArea

var player: Player
var patrol_origin: Vector3 = Vector3.ZERO
var hp: int = 90
var state: State = State.PATROL
var patrol_direction: float = 1.0
var can_attack: bool = true

func _ready() -> void:
	hp = max_hp
	attack_area.body_entered.connect(_on_attack_area_body_entered)

func _physics_process(_delta: float) -> void:
	if state == State.DEAD:
		return

	if player == null:
		_patrol()
		move_and_slide()
		return

	var distance_to_player: float = global_position.distance_to(player.global_position)

	if hp <= 0:
		_die()
		return

	if distance_to_player <= attack_range:
		_change_state(State.ATTACK)
	elif distance_to_player <= 6.5:
		_change_state(State.CHASE)
	else:
		_change_state(State.PATROL)

	match state:
		State.PATROL:
			_patrol()
		State.CHASE:
			_chase_player()
		State.ATTACK:
			_attack_player()
		State.HURT:
			velocity = Vector3.ZERO
		State.DEAD:
			velocity = Vector3.ZERO

	move_and_slide()

func _patrol() -> void:
	var offset: float = global_position.x - patrol_origin.x

	if abs(offset) >= patrol_distance:
		patrol_direction *= -1.0

	velocity.x = patrol_direction * patrol_speed
	velocity.z = 0.0

	var look_target: Vector3 = global_position + Vector3(patrol_direction, 0, 0)
	look_at(look_target, Vector3.UP)

func _chase_player() -> void:
	var direction: Vector3 = player.global_position - global_position
	direction.y = 0.0

	if direction.length() <= 0.01:
		return

	direction = direction.normalized()
	velocity.x = direction.x * chase_speed
	velocity.z = direction.z * chase_speed
	look_at(global_position + direction, Vector3.UP)

func _attack_player() -> void:
	velocity = Vector3.ZERO

	if player != null:
		var direction: Vector3 = player.global_position - global_position
		direction.y = 0.0
		if direction.length() > 0.01:
			look_at(global_position + direction.normalized(), Vector3.UP)

	if not can_attack:
		return

	can_attack = false
	if player != null and global_position.distance_to(player.global_position) <= attack_range + 0.25:
		player.take_damage(attack_damage)
		hit_spawn_requested.emit(player.global_position + Vector3.UP * 0.8)

	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true

func take_damage(amount: int, source_position: Vector3) -> void:
	if state == State.DEAD:
		return

	hp -= amount
	_change_state(State.HURT)
	hit_spawn_requested.emit(global_position + Vector3.UP * 0.8)
	_flash_damage()

	var knock_direction: Vector3 = global_position - source_position
	knock_direction.y = 0.0
	if knock_direction.length() > 0.01:
		knock_direction = knock_direction.normalized()
		velocity.x = knock_direction.x * 4.0
		velocity.z = knock_direction.z * 4.0
		move_and_slide()

	if hp <= 0:
		_die()
		return

	await get_tree().create_timer(0.18).timeout
	_change_state(State.CHASE)

func _on_attack_area_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		if can_attack:
			body.take_damage(attack_damage)

func _die() -> void:
	if state == State.DEAD:
		return

	_change_state(State.DEAD)
	died.emit(self)
	queue_free()

func _change_state(next_state: State) -> void:
	if state == next_state:
		return
	state = next_state

func _flash_damage() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.9, 0.25, 1)
	body_mesh.material_override = material

	await get_tree().create_timer(0.12).timeout

	var normal: StandardMaterial3D = StandardMaterial3D.new()
	normal.albedo_color = Color(1, 0.2, 0.15, 1)
	body_mesh.material_override = normal
