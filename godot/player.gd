extends CharacterBody3D

# Основні параметри руху, стрибка та керування
const SPEED := 50.0
const JUMP_VELOCITY := 100.0
const GRAVITY_MULT := 9.0
const MOUSE_SENSITIVITY := 0.003
const TURN_SPEED := 20.0

# Назви анімацій, які можна змінювати прямо в Інспекторі Godot
@export var idle_anim: String = "idle"
@export var walk_anim: String = "walk"
@export var jump_anim: String = "jump"
@export var attack_anim: String = "jump"

# Параметри здоров'я та атаки
@export var max_hp := 100
@export var attack_damage := 20
@export var attack_cooldown_sec := 0.45

# Посилання на дочірні вузли сцени персонажа
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var model: Node3D = $hero
@onready var anim_player: AnimationPlayer = $hero/AnimationPlayer
@onready var attack_area: Area3D = get_node_or_null("AttackArea") as Area3D

var hp := 100
var _can_attack := true
var _is_attacking := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hp = max_hp
	if not is_in_group("player"):
		add_to_group("player")


func _on_player_died() -> void:
	print("Player defeated")
	# Тут можна додати екран програшу та респавн


func take_damage(amount: int) -> void:
	if hp <= 0:
		return
	hp = max(hp - amount, 0)
	print("Player HP: ", hp)
	if hp <= 0:
		_on_player_died()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return

	if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		if event is InputEventMouseButton and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	if event is InputEventMouseMotion:
		camera_pivot.rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotation.x = clamp(
			camera.rotation.x - event.relative.y * MOUSE_SENSITIVITY,
			deg_to_rad(-65),
			deg_to_rad(45)
		)

	if event.is_action_pressed("attack") and _can_attack and hp > 0:
		_perform_attack()


func _perform_attack() -> void:
	_can_attack = false
	_is_attacking = true

	_restart_anim(attack_anim)
	_apply_attack_damage()

	await get_tree().create_timer(attack_cooldown_sec).timeout
	_is_attacking = false
	if is_inside_tree():
		_can_attack = true


func _apply_attack_damage() -> void:
	if attack_area == null:
		return

	var hit_enemies := {}
	var targets: Array = []
	targets.append_array(attack_area.get_overlapping_bodies())
	targets.append_array(attack_area.get_overlapping_areas())

	for node in targets:
		var enemy := _resolve_enemy(node)
		if enemy != null and not hit_enemies.has(enemy):
			hit_enemies[enemy] = true
			enemy.take_damage(attack_damage)


func _resolve_enemy(node: Node) -> Node:
	var cur := node
	while cur != null:
		if cur.is_in_group("enemy") and cur.has_method("take_damage"):
			return cur
		cur = cur.get_parent()
	return null


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * GRAVITY_MULT * delta * 3.0

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	var cam_basis := camera_pivot.global_transform.basis
	var forward := -cam_basis.z
	var right := -cam_basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()

	var direction := (right * input_dir.x + forward * input_dir.y).normalized()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED

		var target_angle := atan2(direction.x, direction.z)
		if model != null:
			model.rotation.y = lerp_angle(model.rotation.y, target_angle, TURN_SPEED * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		velocity.z = move_toward(velocity.z, 0.0, SPEED)

	move_and_slide()

	if _is_attacking and _has_anim(attack_anim):
		_play_anim(attack_anim)
	elif not is_on_floor():
		_play_anim(jump_anim)
	elif direction != Vector3.ZERO:
		_play_anim(walk_anim)
	else:
		_play_anim(idle_anim)


func _has_anim(anim_name: String) -> bool:
	return anim_player != null and not anim_name.is_empty() and anim_player.has_animation(anim_name)


func _restart_anim(anim_name: String) -> void:
	if not _has_anim(anim_name):
		return
	anim_player.stop()
	anim_player.play(anim_name)
	anim_player.seek(0.0, true)


func _play_anim(anim_name: String) -> void:
	if not _has_anim(anim_name):
		return
	if anim_player.current_animation != anim_name or not anim_player.is_playing():
		anim_player.play(anim_name)
