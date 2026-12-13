extends Control

var player_id: int
var keycode: int
var color: Color

@onready var scoop
@onready var label := $Key

var start_position
var armed = false

var armed_tween

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var scoop_scene = PlayerManager.instance.scoop_scenes[player_id]
	scoop = scoop_scene.instantiate()
	add_child(scoop)

	label.text = str(char(keycode))

	scale = Vector2.ONE * 0.001
	pivot_offset = size / 2

	start_position = position

	grow()


func grow():
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func shake():
	var tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for _i in 3:
		tween.tween_property(self, "position:x", start_position.x - 6, 0.04)
		tween.tween_property(self, "position:x", start_position.x + 6, 0.04)

func flash():
	var tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate", Color.WHITE, 0.25).from(Color.WHITE * 4)
	%FlashParticles.restart()

# func spin():
# 	var rotation_amount = 30 * (-1 if rotation_degrees > 0 else 1)
# 	var rotation_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
# 	rotation_tween.tween_property(self, "rotation_degrees", rotation_amount, 0.1)
# 	rotation_tween.tween_property(self, "rotation_degrees", -rotation_amount, 0.2)
# 	rotation_tween.tween_property(self, "rotation_degrees", 0, 0.1)


func set_decorated(value):
	scoop.set_type(Scoop.Type.SPECIAL if value else Scoop.Type.NORMAL)


func set_armed(value):
	if armed_tween: armed_tween.kill()

	armed = value
	if armed:
		var rotation_amount = 10
		armed_tween = create_tween().set_loops().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		armed_tween.tween_property(self, "rotation_degrees", rotation_amount, 0.1)
		armed_tween.tween_property(self, "rotation_degrees", -rotation_amount, 0.1)
	else:
		armed_tween = create_tween()
		armed_tween.tween_property(self, "rotation_degrees", 0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		
