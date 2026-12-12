extends Node

@export var scoop_normal_texture: Texture2D
@export var scoop_special_texture: Texture2D

var lives = 3

const NORMAL = 0
const SPECIAL = 1

const NEXT_SCOOPS = 3

var scoop_position
var scoop_scale
var next_player_ids
var next_scoop_spr

@onready var player_manager = PlayerManager.instance

func _ready() -> void:
	scoop_position = %Scoop1.position
	scoop_scale = %Scoop1.scale
	
	player_manager.game_started.connect(_on_started)

func sample_next_player():
	return randi_range(0, player_manager.player_count() - 1)

func _on_started():
	## next scoop logic
	next_player_ids = [sample_next_player(), sample_next_player(), sample_next_player()]
	next_scoop_spr = [%Next_0, %Next_1, %Next_2]

	refresh_next_scoop_colors()

func _unhandled_input(event: InputEvent) -> void:
	if not player_manager.started:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == player_manager.player_keys[next_player_ids[0]]:
			var player_id = next_player_ids[0]
			
			spawn_scoop(NORMAL, player_manager.player_colors[player_id])
			next_player_ids.pop_front()
			next_player_ids.append(sample_next_player())
			#TODO implement SPECIAL scoop (holding down key)
			refresh_next_scoop_colors()
		else:
			lives -=1
			%Lives.text="Lives: "+ str(lives)
			if lives == 0:
				game_over()

func refresh_next_scoop_colors():
	for i in range(NEXT_SCOOPS):
		var scoop_player_id = next_player_ids[i]
		next_scoop_spr[i].modulate = player_manager.player_colors[scoop_player_id]

func spawn_scoop(scoop_type, scoop_color: Color) -> void:
	var scoop = Sprite2D.new()
	if scoop_type == NORMAL:
		scoop.texture = scoop_normal_texture
		scoop.modulate = scoop_color
	else:
		pass #TODO
	scoop.scale = scoop_scale
	scoop.position = scoop_position
	add_child(scoop)
	scoop_position.y -= 50
	
func game_over() -> void:
	%Gameover.visible = true
	get_tree().paused = true
	
