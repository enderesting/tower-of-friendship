extends Node2D

@export var scoop_normal_texture: Texture2D
@export var scoop_special_texture: Texture2D

var lives = 3

var player_keys = {
	1: KEY_A,
	2: KEY_B,
	3: KEY_C,
	4: KEY_D,
	5: KEY_E,
	6: KEY_F,
	7: KEY_G,
	8: KEY_H,
	9: KEY_J,
	10: KEY_K,
}
var player_colors = {
	1: Color("#FF6B6B"),
	2: Color("#FFA94D"),
	3: Color("#FFD43B"),
	4: Color("#A9E34B"),
	5: Color("#38D9A9"),
	6: Color("#22B8CF"),
	7: Color("#4DABF7"),
	8: Color("#748FFC"),
	9: Color("#B197FC"),
	10: Color("#FF8FAB"),
}

const NORMAL = 0
const SPECIAL = 1

var scoop_position
var scoop_scale
var next_keys
var next_scoop_spr

func _ready() -> void:
	scoop_position = %Scoop1.position
	scoop_scale = %Scoop1.scale
	
	## next scoop logic
	next_keys = [player_keys.values().pick_random(), player_keys.values().pick_random(), player_keys.values().pick_random()]
	next_scoop_spr = [%Next_0, %Next_1, %Next_2]

	for i in range(3):
		var scoop_player_id = player_keys.find_key(next_keys[i])
		next_scoop_spr[i].modulate = player_colors[scoop_player_id]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		
		if event.keycode == next_keys[0]:
			
			var player_id = player_keys.find_key(event.keycode)
			if player_id:
				spawn_scoop(NORMAL, player_colors[player_id])
				next_keys.pop_front()
				next_keys.append(player_keys.values().pick_random())
			#TODO implement SPECIAL scoop (holding down key)
		else:
			lives -=1
			%Lives.text="Lives: "+ str(lives)
			if lives == 0:
				game_over()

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
	
