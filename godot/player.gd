extends CharacterBody3D

# Основні параметри руху, стрибка та керування
const SPEED := 50.0 # Швидкість пересування по горизонталі
const JUMP_VELOCITY := 100.0 # Початкова вертикальна швидкість при стрибку
const GRAVITY_MULT := 9.0 # Базовий множник гравітації для динамічнішого польоту та падіння
const MOUSE_SENSITIVITY := 0.003 # Чутливість миші при обертанні камери
const TURN_SPEED := 20.0 # Швидкість плавного розвороту моделі персонажа

# Назви анімацій, які можна змінювати прямо в Інспекторі Godot
@export var idle_anim: String = "idle" # Анімація спокою на місці
@export var walk_anim: String = "walk" # Анімація ходьби/бігу
@export var jump_anim: String = "jumping" # Анімація стрибка/перебування в повітрі

# Посилання на дочірні вузли сцени персонажа
@onready var camera_pivot: Node3D = $CameraPivot # Точка опори для горизонтального обертання камери
@onready var camera: Camera3D = $CameraPivot/Camera3D # Сама камера для вертикального нахилу
@onready var model: Node3D = $hero # Візуальна 3D-модель персонажа
@onready var anim_player: AnimationPlayer = $hero/AnimationPlayer # Програвач анімацій моделі


func _ready() -> void:
	# Захоплюємо курсор миші у вікні гри, щоб він не виходив за межі екрана
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	# Обробляємо рух миші лише коли курсор захоплений грою
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Горизонтальний огляд навколо персонажа — на CameraPivot
		camera_pivot.rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		# Вертикальний нахил вгору/вниз — на самій Camera3D з обмеженням кута
		camera.rotation.x = clamp(
			camera.rotation.x - event.relative.y * MOUSE_SENSITIVITY,
			deg_to_rad(-65),
			deg_to_rad(45)
		)

	# Натискання Esc (ui_cancel) звільняє курсор миші
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Клік мишею знову захоплює курсор, якщо він був видимим
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	# Якщо персонаж не на землі — застосовуємо прискорену гравітацію
	if not is_on_floor():
		# Додаткове множення на 3 підсилює гравітацію під час стрибка та падіння
		velocity += get_gravity() * GRAVITY_MULT * delta * 3

	# Стрибок спрацьовує лише при натисканні клавіші дії та якщо персонаж стоїть на поверхні
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Зчитуємо вектор натиснутих клавіш руху (вліво/вправо, вперед/назад)
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	# Беремо орієнтацію CameraPivot і прибираємо вертикальну складову (Y), щоб рух йшов по площині
	var cam_basis := camera_pivot.global_transform.basis
	var forward := -cam_basis.z
	var right := -cam_basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()

	# Формуємо підсумковий напрямок руху відносно камери
	var direction := (right * input_dir.x + forward * input_dir.y).normalized()

	if direction != Vector3.ZERO:
		# Задаємо швидкість руху по осях X та Z
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED

		# Обчислюємо цільовий кут повороту моделі з урахуванням зсуву на 90°
		var target_angle := atan2(direction.x, direction.z) #+ deg_to_rad(90.0) # поворот персонажа вліво
		# Плавно повертаємо модель у потрібний бік
		model.rotation.y = lerp_angle(model.rotation.y, target_angle, TURN_SPEED * delta)
	else:
		# Плавно зупиняємо горизонтальний рух, коли клавіші руху відпущені
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	# Застосовуємо швидкість, враховуємо колізії та ковзання по поверхнях
	move_and_slide()

	# Вибираємо відповідну анімацію залежно від стану персонажа
	if not is_on_floor():
		_play_anim(jump_anim)
	elif direction != Vector3.ZERO:
		_play_anim(walk_anim)
	else:
		_play_anim(idle_anim)


func _play_anim(anim_name: String) -> void:
	# Безпечна перевірка наявності плеєра та імені анімації
	if anim_player == null or anim_name.is_empty():
		return
	if anim_player.has_animation(anim_name):
		# Запускаємо анімацію лише якщо вона ще не грає або змінилася на іншу
		if anim_player.current_animation != anim_name or not anim_player.is_playing():
			anim_player.play(anim_name)
