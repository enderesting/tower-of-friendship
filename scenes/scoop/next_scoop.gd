extends Control

@onready var scoop: Node

var player_id: int = -1

func _ready() -> void:
	if player_id >= 0:
		spawn_scoop()

	resized.connect(_on_resized)


func spawn_scoop():
	var scoop_scene = PlayerManager.instance.scoop_scenes[player_id]
	scoop = scoop_scene.instantiate()
	add_child(scoop)
	_on_resized()


func _on_resized():
	scoop.scale = size / scoop.size


func spin():
	pivot_offset = size / 2
	var rotation_amount = 30 * (-1 if rotation_degrees > 0 else 1)
	var rotation_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	rotation_tween.tween_property(self, "rotation_degrees", rotation_amount, 0.1)
	rotation_tween.tween_property(self, "rotation_degrees", -rotation_amount, 0.2)
	rotation_tween.tween_property(self, "rotation_degrees", 0, 0.1)


func shake():
	var tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for _i in 3:
		tween.tween_property(scoop, "position:x", -12, 0.04)
		tween.tween_property(scoop, "position:x", 12, 0.04)

