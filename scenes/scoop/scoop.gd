class_name Scoop
extends Control

enum Type {
	NORMAL,
	SPECIAL
}

var type
var player_id

var decor := []

func _ready() -> void:
	if type == Type.NORMAL:
		for d in decor:
			d.hide()

	# texture_rect.modulate = PlayerManager.instance.player_colors[player_id]
	# texture_rect.modulate = PlayerManager.instance.player_colors[player_id]

func register_decor(node):
	decor.append(node)
