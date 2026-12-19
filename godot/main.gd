extends Node3D
@export var dog_scene: PackedScene = preload("res://dog_enemy.tscn")
@onready var spawn_points: Array[Node] = $SpawnPoints.get_children()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if dog_scene == null:
		return
	for marker in spawn_points:
		if marker is Marker3D:
			var dog := dog_scene.instantiate() as Node3D
			dog.global_position = marker.global_position
			add_child(dog)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
