class_name Scoop
extends Control

enum Type {
	NORMAL,
	SPECIAL
}

@export var scoop_normal_texture: Texture2D
@export var scoop_special_texture: Texture2D

var type
var player_id

@onready var texture_rect := $TextureRect

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if type == Type.NORMAL:
		texture_rect.texture = scoop_normal_texture
		texture_rect.modulate = PlayerManager.instance.player_colors[player_id]
	else:
		pass #TODO
