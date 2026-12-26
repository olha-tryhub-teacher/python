extends Node3D

@export var enemy_scene: PackedScene
@export var spawn_points: Array[Marker3D] = []
@export var target_kills := 5
@export var respawn_delay := 0.6
@export var status_label: Label

var kills := 0
var last_spawn_index := -1
var current_enemy: Node = null
var game_finished := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_update_hud()
	_spawn_enemy()


func _pick_spawn_index() -> int:
	if spawn_points.is_empty():
		return -1
	if spawn_points.size() == 1:
		return 0

	var idx := _rng.randi_range(0, spawn_points.size() - 1)
	if idx == last_spawn_index:
		idx = (idx + 1) % spawn_points.size()
	return idx


func _spawn_enemy() -> void:
	if game_finished or enemy_scene == null or spawn_points.is_empty():
		return

	var idx := _pick_spawn_index()
	var marker := spawn_points[idx]
	if marker == null:
		return

	last_spawn_index = idx

	var enemy := enemy_scene.instantiate()
	if enemy is Node3D:
		(enemy as Node3D).global_position = marker.global_position

	add_child(enemy)
	current_enemy = enemy

	if enemy.has_signal("died"):
		enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)


func _on_enemy_died(_enemy: Node) -> void:
	if game_finished:
		return

	kills += 1
	current_enemy = null
	_update_hud()

	if kills >= target_kills:
		game_finished = true
		_on_victory()
		return

	var timer := get_tree().create_timer(respawn_delay)
	await timer.timeout
	if is_inside_tree() and not game_finished:
		_spawn_enemy()


func _on_victory() -> void:
	var msg := "Перемога! Переможено ворогів: %d / %d" % [kills, target_kills]
	_set_status(msg)
	print("VICTORY! ", msg)


func _update_hud() -> void:
	_set_status("Ворогів переможено: %d / %d" % [kills, target_kills])


func _set_status(text: String) -> void:
	if status_label != null:
		status_label.text = text
