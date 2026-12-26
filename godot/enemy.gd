extends CharacterBody3D

signal died(enemy: Node)

enum State { IDLE, CHASE, ATTACK }

const GRAVITY_MULT := 9.0

# Параметри руху та ШІ
@export var speed := 20.0
@export var detect_radius := 40.0
@export var attack_radius := 12.0
@export var turn_speed := 10.0
@export var angle_offset_deg := -90.0

# Параметри бою та здоров'я
@export var damage := 15
@export var max_hp := 60
@export var attack_interval := 3.0

# Назви анімацій
@export var idle_anim := "idle"
@export var chase_anim := "walk stealthy"
@export var attack_anim := "jump vertical"

# Посилання на дочірні вузли
@onready var model: Node3D = $EnemyModel
@onready var anim_player: AnimationPlayer = $EnemyModel/AnimationPlayer
@onready var attack_cooldown: Timer = $AttackCooldown

var state: State = State.IDLE
var player: Node3D = null
var hp := 60
var _is_dead := false


func _ready() -> void:
	hp = max_hp
	if not is_in_group("enemy"):
		add_to_group("enemy")

	_resolve_player()
	_configure_cooldown()


func _configure_cooldown() -> void:
	if attack_cooldown == null:
		return
	attack_cooldown.wait_time = attack_interval
	attack_cooldown.one_shot = true


func _resolve_player() -> void:
	if player != null and is_instance_valid(player):
		return

	var tree := get_tree()
	if tree == null:
		return

	if tree.current_scene != null:
		player = tree.current_scene.get_node_or_null("CharacterBody3D") as Node3D

	if player == null:
		player = tree.get_first_node_in_group("player") as Node3D


func take_damage(amount: int) -> void:
	if _is_dead or hp <= 0:
		return

	hp = max(hp - amount, 0)
	if hp <= 0:
		_die()


func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	died.emit(self)
	queue_free()


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	if not is_on_floor():
		velocity += get_gravity() * GRAVITY_MULT * delta

	_resolve_player()
	var dist := INF if player == null else global_position.distance_to(player.global_position)
	state = _next_state(dist)

	match state:
		State.IDLE:
			_stop_horizontal(delta)
			_play_anim(idle_anim)

		State.CHASE:
			var dir := _horizontal_dir_to_player()
			velocity.x = dir.x * speed
			velocity.z = dir.z * speed
			_face_direction(dir, delta)
			_play_anim(chase_anim)

		State.ATTACK:
			_stop_horizontal(delta)
			var dir := _horizontal_dir_to_player()
			if dir.length_squared() > 0.0001:
				_face_direction(dir, delta)
			_play_anim(attack_anim)
			_try_attack()

	move_and_slide()


func _next_state(dist: float) -> State:
	if player == null or dist > detect_radius:
		return State.IDLE
	if dist <= attack_radius:
		return State.ATTACK
	return State.CHASE


func _horizontal_dir_to_player() -> Vector3:
	if player == null:
		return Vector3.ZERO
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	return to_player.normalized() if to_player.length_squared() > 0.0001 else Vector3.ZERO


func _stop_horizontal(delta: float) -> void:
	var step := speed * delta
	velocity.x = move_toward(velocity.x, 0.0, step)
	velocity.z = move_toward(velocity.z, 0.0, step)


func _face_direction(dir: Vector3, delta: float) -> void:
	if model == null:
		return
	var target_angle := atan2(dir.x, dir.z) + deg_to_rad(angle_offset_deg)
	model.rotation.y = lerp_angle(model.rotation.y, target_angle, turn_speed * delta)


func _try_attack() -> void:
	if attack_cooldown != null and not attack_cooldown.is_stopped():
		return

	if player != null and player.has_method("take_damage"):
		player.take_damage(damage)

	if attack_cooldown != null:
		attack_cooldown.wait_time = attack_interval
		attack_cooldown.start()


func _has_anim(anim_name: String) -> bool:
	return anim_player != null and not anim_name.is_empty() and anim_player.has_animation(anim_name)


func _play_anim(anim_name: String) -> void:
	if not _has_anim(anim_name):
		return
	if anim_player.current_animation != anim_name or not anim_player.is_playing():
		anim_player.play(anim_name)
