extends TextureRect

@export var var_position = Vector2(10, 10)
@export var var_rotation_degrees = 30


func _ready() -> void:
	get_parent().decor.append(self)
	pivot_offset = size / 2
	position += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * var_position
	rotation_degrees += randf_range(-1, 1) * var_rotation_degrees
