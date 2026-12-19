extends CharacterBody3D # Ворог успадковує фізику й рух CharacterBody3D

enum State { IDLE, CHASE, ATTACK } # Можливі стани ШІ собаки: спокій, переслідування, атака

@export var speed := 20.0 # Швидкість бігу/переслідування (доступна в Інспекторі)
@export var detect_radius := 40.0 # Радіус, у межах якого собака помічає гравця
@export var attack_radius := 12 # Дистанція, з якої собака переходить до атаки
@export var turn_speed := 10.0 # Швидкість плавного повороту моделі
@export var angle_offset_deg := -90 # Поправка кута повороту моделі (0, 90, -90, 180)
@export var damage := 15 # Кількість шкоди за один удар

@export var idle_anim := "idle" # Назва анімації очікування
@export var chase_anim := "walk stealthy" # Назва анімації ходьби/бігу
@export var attack_anim := "jump vertical" # Назва анімації атаки

@onready var model: Node3D = $DogModel # Посилання на візуальну модель собаки після входу в дерево
@onready var anim_player: AnimationPlayer = $DogModel/AnimationPlayer # Плеєр анімацій усередині моделі
@onready var attack_cooldown: Timer = $AttackCooldown # Таймер перезарядки атаки

var state: State = State.IDLE # Поточний стан ворога (починає зі спокою)
var player: Node3D = null # Посилання на вузол гравця (поки не знайдений)


func _ready() -> void: # Викликається один раз при появі собаки на сцені
	player = get_tree().current_scene.get_node_or_null("CharacterBody3D") as Node3D # Шукаємо гравця за шляхом у поточній сцені

func _physics_process(delta: float) -> void: # Фізичний цикл кожного кадру (delta — час між кадрами)
	if not is_on_floor(): # Якщо собака не стоїть на землі
		velocity += get_gravity() * 9.0 * delta # Додаємо прискорення вільного падіння (посилене в 9 разів)

	if player == null: # Запасний пошук, якщо на старті гравця ще не було
		player = get_tree().get_first_node_in_group("player") as Node3D # Пробуємо знайти гравця через групу "player"

	var dist := INF # За замовчуванням відстань нескінченна (гравця не видно)
	if player != null: # Якщо посилання на гравця існує
		dist = global_position.distance_to(player.global_position) # Рахуємо 3D-відстань від собаки до гравця

	# Перемикання станів
	if player == null or dist > detect_radius: # Якщо гравця немає або він занадто далеко
		state = State.IDLE # Переходимо в режим очікування
	elif dist <= attack_radius: # Інакше, якщо гравець уже в зоні удару
		state = State.ATTACK # Переходимо в режим атаки
	else: # В іншому випадку (у радіусі виявлення, але далі за атаку)
		state = State.CHASE # Переходимо в режим переслідування

	match state: # Обираємо поведінку залежно від поточного стану
		State.IDLE: # Логіка стояння на місці
			velocity.x = move_toward(velocity.x, 0.0, speed) # Плавно гасимо швидкість по осі X
			velocity.z = move_toward(velocity.z, 0.0, speed) # Плавно гасимо швидкість по осі Z
			_play_anim(idle_anim) # Вмикаємо анімацію спокою

		State.CHASE: # Логіка бігу за гравцем
			var to_player := player.global_position - global_position # Вектор від собаки до гравця
			to_player.y = 0.0 # Обнуляємо висоту, щоб не нахиляти рух угору/вниз
			var dir := to_player.normalized() # Нормалізуємо вектор до одиничного напрямку
			velocity.x = dir.x * speed # Задаємо швидкість руху по X
			velocity.z = dir.z * speed # Задаємо швидкість руху по Z
			_face_direction(dir, delta) # Повертаємо модель собаки в бік руху
			_play_anim(chase_anim) # Вмикаємо анімацію ходьби/бігу

		State.ATTACK: # Логіка атаки
			velocity.x = move_toward(velocity.x, 0.0, speed) # Зупиняємо рух по X перед ударом
			velocity.z = move_toward(velocity.z, 0.0, speed) # Зупиняємо рух по Z перед ударом
			var to_player := player.global_position - global_position # Вектор до гравця для розвороту
			to_player.y = 0.0 # Ігноруємо різницю висот
			if to_player.length() > 0.01: # Захист від ділення на нуль, якщо точки збіглися
				_face_direction(to_player.normalized(), delta) # Повертаємося обличчям до гравця
			_play_anim(attack_anim) # Вмикаємо анімацію атаки
			_try_attack() # Пробуємо завдати шкоди з урахуванням кулдауну

	move_and_slide() # Застосовуємо velocity і обробляємо зіткнення зі сценою


func _face_direction(dir: Vector3, delta: float) -> void: # Плавний поворот моделі у заданому напрямку
	var target_angle := atan2(dir.x, dir.z) + deg_to_rad(angle_offset_deg) # Цільовий кут Y + поправка моделі в радіанах
	model.rotation.y = lerp_angle(model.rotation.y, target_angle, turn_speed * delta) # Інтерполюємо поточний кут до цільового


func _try_attack() -> void: # Перевірка й виконання удару
	if not attack_cooldown.is_stopped(): # Якщо таймер перезарядки ще крутиться
		return # Нічого не робимо, чекаємо
	attack_cooldown.start() # Запускаємо відлік паузи до наступної атаки
	if player != null and player.has_method("take_damage"): # Перевіряємо, чи гравець уміє отримувати шкоду
		player.take_damage(damage) # Викликаємо метод нанесення шкоди на гравці


func _play_anim(anim_name: String) -> void: # Безпечний запуск потрібної анімації
	if anim_player == null or anim_name.is_empty(): # Якщо плеєра немає або назва порожня
		return # Виходимо, щоб не зловити помилку
	if anim_player.has_animation(anim_name): # Перевіряємо, чи існує така анімація в кліпах
		if anim_player.current_animation != anim_name or not anim_player.is_playing(): # Якщо ще не грає потрібна анімація
			anim_player.play(anim_name) # Запускаємо її
