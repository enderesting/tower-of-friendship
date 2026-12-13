class_name Scoop
extends Control

enum Type {
	NORMAL,
	SPECIAL
}

var type = Type.SPECIAL
var player_id

var decor := []

func _ready() -> void:
	set_type(type)

	# texture_rect.modulate = PlayerManager.instance.player_colors[player_id]
	# texture_rect.modulate = PlayerManager.instance.player_colors[player_id]

func set_type(value):
	type = value
	var show_decor = type == Type.SPECIAL
	for d in decor:
		if not d.visible and show_decor:
			d.randomize_decor()
		d.visible = show_decor

func register_decor(node):
	decor.append(node)
